{ pkgs, inputs }:

let
  mkNerdFont = pkgs.callPackage ./mkNerdFont.nix { };
  # FIXME: iosevka fails to build on current nixpkgs-unstable (npm from nodejs 27
  # rejects the `--targets` cli flag). Pinned to the last known-good nixpkgs rev;
  # drop this once fixed upstream.
  pinnedPkgs =
    (builtins.getFlake "github:NixOS/nixpkgs/1e69be93f90631933f1b6cb823bc985c152d2575?narHash=sha256-HMxPvn%2BE8xe2pPmMSAfY5wTMsLiTMo8adcwFCTZ0T9A%3D")
    .legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  iorkeley = mkNerdFont (pkgs.callPackage ./iorkeley.nix { inherit (pinnedPkgs) iosevka; });
  nordwand = mkNerdFont (pkgs.callPackage ./nordwand.nix { src = inputs.nordwand-mono; });
}
