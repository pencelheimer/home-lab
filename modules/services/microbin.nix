{...}: {
  flake.nixosModules.microbin = {pkgs, lib, config, ...}: {
    options = {
      settings.microbin = with lib.types; {
        domain = lib.mkOption {
          type = str;
          default = "bin.pencel.dev";
          description = "Domain name for MicroBin";
        };

        port = lib.mkOption {
          type = port;
          default = 8080;
          description = "Internal listening port for MicroBin";
        };

        admin-credentials-file = lib.mkOption {
          type = path;
          description = "Path to EnvironmentFile containing MICROBIN_ADMIN_USERNAME and MICROBIN_ADMIN_PASSWORD";
        };
      };
    };

    config = {
      services.microbin = {
        enable = true;
        passwordFile = config.settings.microbin.admin-credentials-file;
        settings = {
          MICROBIN_PORT = config.settings.microbin.port;
          MICROBIN_BIND = "127.0.0.1";
          MICROBIN_PUBLIC_PATH = "https://${config.settings.microbin.domain}/";
        };
      };

      services.caddy.virtualHosts."http://${config.settings.microbin.domain}" = {
        extraConfig = ''
          reverse_proxy 127.0.0.1:${toString config.settings.microbin.port}
        '';
      };
    };
  };
}
