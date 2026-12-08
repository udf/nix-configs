{ pkgs, ... }:

{
  console.keyMap = pkgs.writeText "custom-tty.map" ''
    include "${pkgs.kbd}/share/keymaps/i386/qwerty/us.map.gz"

    control keycode 105 = F100
    control keycode 106 = F101
    control keycode 14  = F102

    string F100 = "\033[1;5D"
    string F101 = "\033[1;5C"
    string F102 = "\027"
  '';
}
