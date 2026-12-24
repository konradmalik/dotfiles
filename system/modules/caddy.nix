{ config, lib, ... }:
let
  network = import ../../network.nix;
  inherit (network.hosts.${config.networking.hostName}) services;
in
lib.mkIf (services != { }) {
  services.caddy = {
    enable = true;
    virtualHosts = lib.mapAttrs' (
      name: port:
      lib.nameValuePair "http://${name}.${network.domain}" {
        serverAliases = [ "http://${name}.${network.tailnetDomain}" ];
        logFormat = "output discard";
        extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
      }
    ) services;
  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
