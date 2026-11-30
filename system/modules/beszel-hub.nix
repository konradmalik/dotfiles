{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  stateDir = "/var/lib/private/beszel-hub";
  network = import ../../network.nix;
  inherit (inputs.self) nixosConfigurations;
  agents = lib.filterAttrs (
    name: _:
    nixosConfigurations ? ${name} && nixosConfigurations.${name}.config.services.beszel.agent.enable
  ) network.hosts;
  systems = (pkgs.formats.yaml { }).generate "beszel-config.yml" {
    systems = lib.mapAttrsToList (name: host: {
      inherit name;
      host = if name == config.networking.hostName then "127.0.0.1" else host.address;
    }) agents;
  };
in
{
  sops.secrets = {
    "beszel/hub-key".restartUnits = [ "beszel-hub.service" ];
    "beszel/hub-env".restartUnits = [ "beszel-hub.service" ];
  };

  services.beszel.hub = {
    enable = true;
    host = "0.0.0.0";
    environmentFile = config.sops.secrets."beszel/hub-env".path;
  };

  systemd.tmpfiles.rules = [ "d /mnt/beszel-hub :0700 :root :root -" ];
  fileSystems.${stateDir} = {
    device = "/mnt/beszel-hub";
    fsType = "none";
    options = [
      "bind"
      "nofail"
    ];
  };

  systemd.services.beszel-hub = {
    unitConfig.RequiresMountsFor = [ stateDir ];
    serviceConfig = {
      LoadCredential = [ "id_ed25519:${config.sops.secrets."beszel/hub-key".path}" ];
      ExecStartPre = [
        (pkgs.writeShellScript "beszel-hub-config" ''
          mkdir -p beszel_data
          ln -sfn ${systems} beszel_data/config.yml
          ln -sfn "$CREDENTIALS_DIRECTORY/id_ed25519" beszel_data/id_ed25519
        '')
      ];
    };
  };

  networking.firewall.allowedTCPPorts = [ config.services.beszel.hub.port ];
}
