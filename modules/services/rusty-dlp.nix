{...}: {
  flake.nixosModules.rusty-dlp = {
    pkgs,
    lib,
    config,
    ...
  }: {
    options = with lib.types; {
      settings.rusty-dlp = {
        bot-token = lib.mkOption {
          type = str;
          description = "Telegram Bot API token (set in secrets.nix)";
        };
        log = lib.mkOption {
          type = str;
          default = "warn,rusty_dlp_bot=info";
          description = "RUSTY_DLP_LOG value";
        };
        musiclink-api-key = lib.mkOption {
          type = str;
          description = "MusicLink API key for spotify/deezer/apple/tidal audio resolution (set in secrets.nix)";
        };
        update-command = lib.mkOption {
          type = str;
          default = "pip install --upgrade yt-dlp";
          description = "Command used to update yt-dlp (startup and /update)";
        };
      };
    };

    config = {
      systemd.tmpfiles.rules = [
        "d /srv/shared/rusty-dlp 0770 root users -"
        "z /srv/shared/rusty-dlp/config.toml 0660 pencelheimer users -"
        "z /srv/shared/rusty-dlp/cookies.txt 0660 pencelheimer users -"
      ];

      virtualisation.oci-containers.containers.rusty-dlp-bot = {
        image = "ghcr.io/pencelheimer/rusty-dlp-bot:latest";
        autoStart = true;
        environment = {
          RUSTY_DLP_BOT_TOKEN = config.settings.rusty-dlp.bot-token;
          RUSTY_DLP_LOG = config.settings.rusty-dlp.log;
          RUSTY_DLP_MUSICLINK_API_KEY = config.settings.rusty-dlp.musiclink-api-key;
          RUSTY_DLP_UPDATE_COMMAND = config.settings.rusty-dlp.update-command;
        };
        volumes = [
          "/srv/shared/rusty-dlp/cookies.txt:/app/cookies.txt"
          "/srv/shared/rusty-dlp/config.toml:/app/config.toml"
        ];
      };
    };
  };
}
