# Desktop: Gigabyte X570 UD, Ryzen 5 3600X, AMD RX 5500 (Navi 14). Everything only this machine needs; the rest in
# common.nix. hardware.nix = this machine's nixos-generate-config output, kept verbatim (regenerate, never hand-edit).
{ pkgs, ... }:

{
  imports = [
    ../../common.nix
    ./hardware.nix
  ];

  networking.hostName = "desk-nixos";

  # Sway HDR (bin/hdr) needs the Vulkan renderer; the default GLES2 one never offers `features.hdr`.
  environment.sessionVariables.WLR_RENDERER = "vulkan";

  # Data HDD. Here, not in hardware.nix (generated with it unmounted). nofail: a dying disk never blocks the boot.
  fileSystems."/mnt/dados" = {
    device = "/dev/disk/by-label/dados";
    fsType = "ext4";
    options = [ "nofail" ];
  };

  environment.systemPackages = [ pkgs.amdgpu_top ];

  # WARN: Release of this machine's first install. Never bump on upgrades: pins state formats (databases, paths), not
  # versions.
  system.stateVersion = "26.11";
}
