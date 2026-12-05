{ ... }: {
  boot.loader.grub = {
    extraEntries = ''
      menuentry "Arch Linux (GRUB)" --class arch --class gnu-linux --class os {
        insmod part_gpt
        insmod fat
        search --no-floppy --fs-uuid --set=root B2C0-D1F0
        chainloader /EFI/GRUB/grubx64.efi
      }
    '';
  };
}
