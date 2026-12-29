{
  audio = import ./audio.nix;
  autoupgrade = import ./autoupgrade.nix;
  bluetooth = import ./bluetooth.nix;
  healthcheck = import ./healthcheck.nix;
  hd-idle = import ./hd-idle.nix;
  syncthing = import ./syncthing;
  wireless = import ./wireless.nix;
}
