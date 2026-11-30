{ config, ... }:
let
  network = import ../../network.nix;
  host = network.hosts.${config.networking.hostName};
in
{
  # dhcp is served by the router; we just need a stable address for blocky
  networking = {
    defaultGateway = network.lan.gateway;
    interfaces.${host.interface} = {
      useDHCP = false;
      ipv4.addresses = [
        {
          inherit (host) address;
          inherit (network.lan) prefixLength;
        }
      ];
    };
  };
}
