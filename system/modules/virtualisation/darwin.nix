{ pkgs, ... }:
let
  # FIXME: gfxstream (podman -> krunkit -> libkrun-efi -> rutabaga_gfx -> gfxstream)
  # fails to build on darwin on current nixpkgs-unstable. Pinned to the last
  # known-good nixpkgs rev; drop this once fixed upstream.
  pinnedPkgs =
    (builtins.getFlake "github:NixOS/nixpkgs/1e69be93f90631933f1b6cb823bc985c152d2575?narHash=sha256-HMxPvn%2BE8xe2pPmMSAfY5wTMsLiTMo8adcwFCTZ0T9A%3D")
    .legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [
    ./linux-builder.nix
  ];

  home-manager.users.konrad.services.podman = {
    enable = true;
    package = pinnedPkgs.podman;
    useDefaultMachine = false;
    machines.podman-machine-default = {
      cpus = 4;
      memory = 8192;
      diskSize = 100;
      # start and stop on demand: podman machine start/stop
      autoStart = false;
    };
  };
}
