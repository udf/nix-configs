{
  lib,
  stdenv,
  fetchgit,
  fetchurl,
  cmake,
  ninja,
  pkg-config,
  rocmPackages,
  ffmpeg,
  openssl,
  bash,
  coreutils,
  curl,
  jq,
  caCertificates,
  dockerTools,
  buildEnv,
  pkgs,
}:
let
  version = "2.13.0";

  src = fetchgit {
    url = "https://git.stilldeadco.de/radiance/radiance-ro.git";
    rev = "fdf733d9307ee462d1ac270973b7b7c18fde8609"; # tag v2.13.0
    hash = "sha256-+DkdqbSM3W1IE6OpLheOSNMEgH/OHmC/tN8PuxfT7ZQ=";
  };

  # RX 9070 XT (gfx1201) patches from bernardolsp/rx-9070-xt-local-ai
  patchBase = "https://raw.githubusercontent.com/bernardolsp/rx-9070-xt-local-ai/d77f125a375b48761188fbaae6eb2e7724c93b55/patches";
  glimmerTurbo = fetchurl {
    url = "${patchBase}/radiance-2.13.0-glimmer-turbo.patch";
    hash = "sha256-YVBgTz3XiRB5gJ37K6m2nusPb3UpElJottsVXicX3A0=";
  };
  glimmerRotkv = fetchurl {
    url = "${patchBase}/radiance-2.13.0-glimmer-rotkv.patch";
    hash = "sha256-HV9T4AXV3MAkjoujZgsIysC/39AFnjEZ7hkM4TZRsoQ=";
  };
  wave3Full = fetchurl {
    url = "${patchBase}/radiance-wave3/radiance-2.13.0-wave3-full.patch";
    hash = "sha256-Ex7Kx8LR756f49pNnGpAHXDCfqjPKMLpep7aPpzngmc=";
  };
  pr1561 = ./radiance-pr1561.patch;
  pr1561V213Compat = ./radiance-pr1561-v213-compat.patch;
  wave4Delta = fetchurl {
    url = "${patchBase}/radiance-wave4/radiance-2.13.0-wave4-delta.patch";
    hash = "sha256-3dr2VKb9qZsVqzaecZ6UPpIL627ApV63UfJYhs2jzQI=";
  };

  clr = rocmPackages.clr;
  rocm-runtime = rocmPackages.rocm-runtime;
  rocm-comgr = rocmPackages.rocm-comgr;
  rocm-device-libs = rocmPackages.rocm-device-libs;
  hipClang = clr.passthru.hipClangPath;

  ccache = pkgs.ccache;

  radiance = stdenv.mkDerivation {
    pname = "radiance";
    inherit version;
    inherit src;

    patches = [
      glimmerTurbo
      glimmerRotkv
      pr1561
      pr1561V213Compat
      wave3Full
      wave4Delta
    ];

    # wave3-full has one known reject in tests/mistrallarge5_moe_test.cpp (a test-only hunk
    # against an upstream test that has since moved on). Tests are off, so tolerate exactly
    # that reject and nothing else.
    patchPhase = ''
      runHook prePatch
      for patchFile in $patches; do
        if ! patch -p1 --no-backup-if-mismatch < "$patchFile"; then
          if [ "$patchFile" = "${wave3Full}" ] && [ -s tests/mistrallarge5_moe_test.cpp.rej ]; then
            rm tests/mistrallarge5_moe_test.cpp.rej
          else
            exit 1
          fi
        fi
      done
      runHook postPatch
    '';

    nativeBuildInputs = [
      ccache
      cmake
      ninja
      pkg-config
      clr
      rocm-device-libs
    ];

    buildInputs = [
      clr
      rocm-runtime
      rocm-comgr
      ffmpeg
      openssl
    ];

    cmakeFlags = [
      "-DCMAKE_BUILD_TYPE=RelWithDebInfo"
      "-DRAD_WITH_HIP=ON"
      "-DRAD_GPU_TARGETS=gfx1201"
      "-DRAD_WITH_FFMPEG=ON"
      "-DRAD_BUILD_TESTS=OFF"
      "-DRAD_HIP_RPATH=OFF"
      "-DCMAKE_C_COMPILER_LAUNCHER=${ccache}/bin/ccache"
      "-DCMAKE_CXX_COMPILER_LAUNCHER=${ccache}/bin/ccache"
      "-DCMAKE_HIP_COMPILER_LAUNCHER=${ccache}/bin/ccache"
      # hipcc in nix's clr cannot find the device libs; drive hipClang's clang++ directly.
      "-DCMAKE_HIP_COMPILER=${hipClang}/clang++"
      "-DCMAKE_HIP_FLAGS=--rocm-device-lib-path=${rocm-device-libs}/amdgcn/bitcode"
      # Pin the runtime libs: hsa-runtime64 lives in rocm-runtime, not clr, and /opt/rocm
      # does not exist in the sandbox.
      "-DRAD_HIP_RUNTIME=${clr}/lib/libamdhip64.so"
      "-DRAD_HSA_RUNTIME=${rocm-runtime}/lib/libhsa-runtime64.so"
    ];

    # nix's gcc hardening adds -Werror=format-security, which turns inkling2's
    # nm.f(names[s]) (a printf-style helper called with a non-literal) into a hard error.
    env.NIX_HARDENING_ENABLE = "fortify fortify3 pic relro stackprotector stackclashprotection";
    env.CCACHE_DIR = "/var/cache/ccache";
    env.CCACHE_COMPRESS = "1";
    env.CCACHE_UMASK = "007";
  };

  # Mirrors the upstream Dockerfile runtime contract.
  image = dockerTools.buildImage {
    name = "radiance-gfx1201";
    tag = "v${version}";

    copyToRoot = buildEnv {
      name = "radiance-root";
      paths = [
        radiance
        bash
        coreutils
        curl
        jq
        caCertificates
      ];
      pathsToLink = [
        "/bin"
        "/lib"
        "/libexec"
        "/share"
      ];
    };

    config = {
      Env = [
        "PATH=${radiance}/bin:/bin:/usr/bin"
        "XDG_CACHE_HOME=/tmp/.cache"
        "GPU_MAX_ALLOC_PERCENT=100"
        "GPU_MAX_HEAP_SIZE=100"
      ];
      WorkingDir = "/data";
      Entrypoint = [ "${radiance}/bin/radiance" ];
    };
  };
in
radiance.overrideAttrs {
  passthru.image = image;
}
