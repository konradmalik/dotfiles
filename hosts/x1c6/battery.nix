{ config, ... }:
{
  services.tlp.settings = {
    START_CHARGE_THRESH_BAT0 = 70;
    STOP_CHARGE_THRESH_BAT0 = 80;
  };

  # Charge to 100% and drain back to 80% monthly. Staying between the thresholds
  # never shows the battery's gauge a full charge, so its capacity estimate can drift.
  systemd.services.battery-cycle = {
    startAt = "monthly";
    path = [ config.services.tlp.package ];
    script = ''
      bat=/sys/class/power_supply/BAT0
      report() {
        echo "$1 (charge $(cat $bat/capacity)%, full capacity $(($(cat $bat/energy_full) / 1000)) mWh)"
      }

      report "charging to 100%, waits for AC if unplugged"
      # repeated, as it fails on battery and unplugging resets the thresholds
      until [ "$(cat $bat/capacity)" -ge 100 ]; do
        tlp fullcharge BAT0 >/dev/null 2>&1 || true
        sleep 60
      done

      report "full, discharging to 80%"
      # its output is a live status screen
      if tlp discharge BAT0 80 >/dev/null 2>&1; then
        report "done"
      else
        report "discharge ended early, unplugged or refused"
      fi
    '';
    # also when stopped halfway: a forced discharge would otherwise go on
    postStop = ''
      echo auto >/sys/class/power_supply/BAT0/charge_behaviour
      echo "restoring charge thresholds"
      tlp setcharge BAT0
    '';
  };
  # catch up if the laptop was off
  systemd.timers.battery-cycle.timerConfig.Persistent = true;
}
