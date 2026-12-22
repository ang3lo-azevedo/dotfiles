{
  lib,
  pkgs,
  ...
}: let
  # generated on first boot so the key never lands in the world-readable store
  secretFile = "/var/lib/searx-secret/env";

  searx-secret = pkgs.writeShellApplication {
    name = "searx-secret";
    runtimeInputs = [pkgs.coreutils];
    runtimeEnv.SECRET_FILE = secretFile;
    text = builtins.readFile ./searxng/scripts/searx-secret.sh;
  };
in {
  # Loopback-only search backend for open-webui (llama-cpp.nix reads the port). The
  # public searxng.pi instance keeps its JSON API closed, and this one also works
  # away from home.
  services.searx = {
    enable = true;
    environmentFile = secretFile;
    settings = {
      server = {
        bind_address = "127.0.0.1";
        port = 29483;
        secret_key = "$SEARX_SECRET_KEY";
        # unreachable from outside the machine, so no bot protection needed
        limiter = false;
        public_instance = false;
        image_proxy = false;
      };
      search = {
        safe_search = 0;
        formats = ["html" "json"];
      };
      # same engine choices as the searxng.pi instance, minus its Tor engines
      engines = [
        {
          name = "google";
          disabled = false;
        }
        {
          name = "yandex";
          disabled = false;
        }
      ];
    };
  };

  # searx-init reads the environment file, so it has to exist before it starts.
  # The letter prefix keeps YAML from ever reading the key as a number.
  systemd.services.searx-secret = {
    description = "Generate the local SearXNG secret key once";
    wantedBy = ["searx-init.service"];
    before = ["searx-init.service" "searx.service"];
    unitConfig.ConditionPathExists = "!${secretFile}";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe searx-secret;
    };
  };
}
