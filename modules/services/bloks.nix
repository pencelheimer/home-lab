{...}: {
  flake.nixosModules.bloks = {pkgs, lib, config, ...}: {
    options = with lib.types; {
      settings.bloks = {
        domain = lib.mkOption {
          type = str;
          default = "bloks.pencel.dev";
          description = "Domain name for Bloks server";
        };

        port = lib.mkOption {
          type = port;
          default = 8799;
          description = "Internal HTTP listening port for Bloks server";
        };

        data-dir = lib.mkOption {
          type = str;
          default = "/srv/shared/bloks";
          description = "Host directory mounted as the container's /home/bloks (workspace, engine logins, backups)";
        };
      };
    };

    config = let
      tools = pkgs.buildEnv {
        name = "bloks-tools";
        paths = with pkgs; [
          claude-code
          antigravity-cli
          git
          git-crypt
          openssh
        ];
      };
    in {
      # The image runs as `bloks` (uid/gid 1000), so the data dir must be owned by 1000.
      systemd.tmpfiles.rules = [
        "d ${config.settings.bloks.data-dir} 0700 1000 1000 -"
      ];

      virtualisation.oci-containers.containers.bloks = {
        image = "ghcr.io/hamedgitty/bloks-server:latest";
        autoStart = true;
        hostname = "bloks";
        environment = {
          BLOKS_CLOUD = "off";
          BLOKS_SERVER_UPDATES = "off";
          BLOKS_PUBLIC_URL = "https://${config.settings.bloks.domain}";
          BLOKS_COMPUTER_NAME = config.networking.hostName;

          PATH = lib.concatStringsSep ":" [
            "/home/bloks/.local/bin"
            "${tools}/bin"
            "/usr/local/sbin"
            "/usr/local/bin"
            "/usr/sbin"
            "/usr/bin"
            "/sbin"
            "/bin"
          ];

          DISABLE_AUTOUPDATER = "1";
        };
        ports = [
          "127.0.0.1:${toString config.settings.bloks.port}:8799"
        ];
        volumes = [
          "${config.settings.bloks.data-dir}:/home/bloks"
          "/nix/store:/nix/store:ro"
          "/srv/shared:/srv/shared"
        ];
        extraOptions = [
          "--add-host=host.docker.internal:host-gateway"
          "--stop-timeout=30"
          "--group-add=${toString config.users.groups.users.gid}"
        ];
      };

      services.caddy.virtualHosts."http://${config.settings.bloks.domain}" = {
        extraConfig = ''
          # Live updates and terminals are server-sent events: disable buffering.
          reverse_proxy 127.0.0.1:${toString config.settings.bloks.port} {
            flush_interval -1
          }
        '';
      };
    };
  };
}
