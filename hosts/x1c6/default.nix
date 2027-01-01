{ inputs, ... }:
{
  imports = [
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x1-6th-gen

    ./hardware.nix
    ./disko.nix

    ../../system/profiles/laptop.nix
  ];

  home-manager.users.konrad.imports = [ ./home.nix ];

  networking.hostName = "x1c6";

  konrad.localBackup.label = "shiru";

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  services.tlp.settings = {
    CPU_HWP_DYN_BOOST_ON_AC = 1;
    CPU_HWP_DYN_BOOST_ON_BAT = 0;
    CPU_HWP_DYN_BOOST_ON_SAV = 0;

    START_CHARGE_THRESH_BAT0 = 70;
    STOP_CHARGE_THRESH_BAT0 = 80;
  };
}
