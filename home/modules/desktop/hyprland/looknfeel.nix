{
  wayland.windowManager.hyprland.extraLuaFiles.animations = builtins.readFile ./animations.lua;

  wayland.windowManager.hyprland.settings.config = {
    general = {
      gaps_in = 5;
      gaps_out = 10;
      border_size = 2;

      resize_on_border = false;
      allow_tearing = false;

      layout = "dwindle";
    };

    decoration = {
      rounding = 4;
      shadow.enabled = true;
      blur.enabled = true;
    };

    animations.enabled = true;

    dwindle = {
      preserve_split = true;
      force_split = 0;
    };

    misc = {
      allow_session_lock_restore = true;
      animate_mouse_windowdragging = false;
      disable_autoreload = true;
      disable_hyprland_logo = true;
      disable_splash_rendering = true;
    };
  };
}
