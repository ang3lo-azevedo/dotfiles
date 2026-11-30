{
  lib,
  pkgs,
  ...
}: let
  lactSettings = {
    version = 5;
    daemon = {
      log_level = "info";
      admin_group = "wheel";
      disable_clocks_cleanup = false;
    };
    apply_settings_timer = 5;
    profiles = {
      "VR gaming" = {
        gpus."1002:7590-1DA2:E493-0000:2f:00.0" = {
          fan_control_enabled = false;
          performance_level = "manual";
          # VR Ready Premium (disables power-saving clock gating)
          power_profile_mode_index = 4;
        };
        rule = {
          type = "or";
          filter = [
            {
              type = "process";
              filter = {
                name = ".wivrn-dashboard-wrapped";
              };
            }
          ];
        };
      };
    };
    current_profile = "VR gaming";
    auto_switch_profiles = true;
  };

  settingsJson = builtins.toJSON lactSettings;
  settingsFile = pkgs.writeText "lact-config.json" settingsJson;
in {
  services.lact = {
    enable = true;
    settings = lib.mkForce {};
  };

  # Deploy writable config file for lact
  system.activationScripts.lactSettings = ''
    configDir="/etc/lact"
    configPath="$configDir/config.yaml"

    mkdir -p "$configDir"
    cp -f "${settingsFile}" "$configPath"
    chmod u+w "$configPath"
  '';
}
