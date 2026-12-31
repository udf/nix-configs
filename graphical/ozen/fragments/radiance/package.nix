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
  patchBase = "https://raw.githubusercontent.com/bernardolsp/rx-9070-xt-local-ai/main/patches";
  glimmerTurbo = fetchurl {
    url = "${patchBase}/radiance-2.13.0-glimmer-turbo.patch";
    hash = "sha256-YVBgTz3XiRB5gJ37K6m2nusPb3UpElJottsVXicX3A0=";
  };
  glimmerRotkv = fetchurl {
    url = "${patchBase}/radiance-2.13.0-glimmer-rotkv.patch";
    hash = "sha256-HV9T4AXV3MAkjoujZgsIysC/39AFnjEZ7hkM4TZRsoQ=";
  };
  pr1561 = fetchurl {
    url = "${patchBase}/radiance-wave3/00a-pr-1561-autochunk-checkpoint-inside.patch";
    hash = "sha256-o30SYQuA0NheXNmTeUjurHjtLKK07EKsSLePELRM9j4=";
  };
  pr1685 = fetchurl {
    url = "${patchBase}/radiance-wave3/00b-pr-1685-dsa-score8-prefill.patch";
    hash = "sha256-oQbsHgxgYLIC+A58fWsNnEw+95+8CkGQyTLo/P9xG5U=";
  };
  wave3Full = fetchurl {
    url = "${patchBase}/radiance-wave3/radiance-2.13.0-wave3-full.patch";
    hash = "sha256-u8AZUI/ytd9rQAZ+lrb88gvueHn7hHI2/FUioy0ZXmc=";
  };
  pixtralResize = fetchurl {
    url = "${patchBase}/radiance-wave3/07-pr-1790-pixtral-resize.patch";
    hash = "sha256-x07Xd6vksD9TtqC1JYWmf3ekgavtRY7KahO+yZ0jIAw=";
  };
  wave4Delta = fetchurl {
    url = "${patchBase}/radiance-wave4/radiance-2.13.0-wave4-delta.patch";
    hash = "sha256-8TgsYWRvO0fltlWEcVoesVlB2A3wsjjrAlPc993M2cA=";
  };
  wave5Delta = fetchurl {
    url = "${patchBase}/radiance-wave5/radiance-2.13.0-wave5-delta.patch";
    hash = "sha256-we+yfG3yWpHR7ZYDwleuFI4l3B3Zcfm2IB8MxJnM8gA=";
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
      pr1685
      wave3Full
      pixtralResize
      wave4Delta
      wave5Delta
    ];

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
