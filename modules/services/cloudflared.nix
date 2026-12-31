{...}: {
  flake.nixosModules.cloudflared = {pkgs, lib, config, ...}: {
    options = {
      settings.cloudflared = {
        tunnel-id = lib.mkOption {
          type = lib.types.str;
          description = "Cloudflare Tunnel ID";
        };
        credentials-file = lib.mkOption {
          type = lib.types.path;
          description = "Path to Cloudflare Tunnel credentials file";
        };
      };
    };

    config = {
      services.cloudflared = {
        enable = true;
        tunnels = {
          "${config.settings.cloudflared.tunnel-id}" = {
            credentialsFile = config.settings.cloudflared.credentials-file;
            ingress = {
              "ssh.pencel.dev" = "ssh://localhost:22";
              "pencel.dev" = "http://localhost:80";
            };
            default = "http://localhost:80";
          };
        };
      };

      # cloudflared exits if DNS is unavailable at startup (e.g. when the router
      # boots slower than we do). Keep retrying forever, backing off roughly
      # 1s, 2s, 4s, 8s, 15s, 30s, then every 60s.
      systemd.services."cloudflared-tunnel-${config.settings.cloudflared.tunnel-id}" = {
        startLimitIntervalSec = 0; # never give up
        serviceConfig = {
          Restart = lib.mkForce "always"; # the nixpkgs module sets on-failure
          RestartSec = "1s";
          RestartSteps = 6;
          RestartMaxDelaySec = "60s";
        };
      };

      # Don't wait out the backoff once a real connection comes up: retry right
      # away and reset the delay. No-op if already running.
      networking.networkmanager.dispatcherScripts = [
        {
          type = "basic";
          source = pkgs.writeShellScript "start-cloudflared" ''
            # Ignore interfaces NetworkManager doesn't manage itself (lo, podman0).
            [ "''${CONNECTION_EXTERNAL:-}" = 1 ] && exit 0

            case "$2" in
              up | dhcp4-change)
                unit="cloudflared-tunnel-${config.settings.cloudflared.tunnel-id}.service"
                systemctl=${config.systemd.package}/bin/systemctl
                # Resets the restart counter, so the backoff begins at 1s again.
                "$systemctl" reset-failed "$unit" 2>/dev/null || true
                "$systemctl" --no-block start "$unit"
                ;;
            esac
          '';
        }
      ];
    };
  };
}
