{
  imports = [
    ../../system/profiles/rpi4.nix
    ../../system/modules/beszel-agent.nix
    ../../system/modules/beszel-hub.nix
  ];

  networking.hostName = "rpi4-1";

  services.blocky.enable = true;

  services.beszel.agent.smartmon.enable = true;

  # odd/even days so both DNS resolvers never reboot together
  konrad.services.autoupgrade.dates = "*-*-1/2 02:00";
}
