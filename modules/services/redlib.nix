{...}: {
  flake.nixosModules.redlib = {pkgs, lib, config, ...}: {
    options = with lib.types; {
      settings.redlib = {
        domain = lib.mkOption {
          type = str;
          default = "redlib.pencel.dev";
          description = "Domain name for Redlib";
        };

        port = lib.mkOption {
          type = port;
          default = 8082;
          description = "Internal HTTP listening port for Redlib";
        };

        reddit-cookie = lib.mkOption {
          type = str;
          description = "Logged-in Reddit cookies (reddit_session=...; token_v2=...) so redlib can fetch post pages (set in secrets.nix)";
        };
      };
    };

    config = {
      virtualisation.oci-containers.containers.redlib = {
        # image = "quay.io/redlib/redlib:latest";
        # image = "ghcr.io/polak14/redlib:latest";
        image = "ghcr.io/nachtalb/redlib:latest";
        environment = {
          REDLIB_ENABLE_RSS = "on";
          # Absolute base for RSS feed article links → they point at the public
          # URL even when the feed is fetched locally (e.g. Miniflux via 127.0.0.1).
          REDLIB_FULL_URL = "https://${config.settings.redlib.domain}";
          REDLIB_REDDIT_COOKIE = "${config.settings.redlib.reddit-cookie}";
          REDLIB_ENABLE_SCRAPE_FALLBACK = "on";
          REDLIB_DEFAULT_THEME = "dark";
          REDLIB_DEFAULT_FRONT_PAGE = "default";
          REDLIB_DEFAULT_LAYOUT = "card";
          REDLIB_DEFAULT_POST_SORT = "hot";
          REDLIB_DEFAULT_COMMENT_SORT = "confidence";
          REDLIB_DEFAULT_SHOW_NSFW = "on";
          REDLIB_DEFAULT_BLUR_NSFW = "off";
          REDLIB_DEFAULT_HIDE_AWARDS = "on";
          REDLIB_DEFAULT_CLEAN_URLS = "on";
          REDLIB_DEFAULT_POSTS_PER_PAGE = "25";
        };
        ports = [
          "127.0.0.1:${toString config.settings.redlib.port}:8080"
        ];
      };

      # Theme override served by caddy: gruber-darker palette inlined as plain
      # text, baked into the store at build time (writeText) so the caddy
      # sandbox (uid 239, not in users) can serve it without /srv/shared access.
      environment.etc."redlib-theme/gruber-darker.css".source = pkgs.writeText "gruber-darker.css" ''
        /* Gruber Darker theme for Redlib (injected via Caddy override of /static/themes/dark.css) */
        /* Palette: github.com/regebro/highlight.js-gruber (gruber-darker) */
        .dark {
            --accent: #ffdd33;      /* yellow — gruber's emphasis */
            --green: #73d936;
            --text: #e4e4ef;        /* foreground */
            --foreground: #282828;  /* elevated surface */
            --background: #181818;  /* base bg */
            --outside: #242424;     /* page outside posts */
            --post: #1e1e1e;        /* card bg */
            --panel-border: 1px solid #3a3a3a;
            --highlighted: #333333;
            --visited: #96a6c8;     /* blue, muted */
            --shadow: 0 1px 3px rgba(0, 0, 0, 0.6);
            --red: #f43841;
            --blue: #96a6c8;
            --cyan: #95a99f;
            --magenta: #9e95c7;
            --orange: #ffdd33;
        }
      '';

      services.caddy.virtualHosts."http://${config.settings.redlib.domain}" = {
        extraConfig = ''
          # Serve the custom gruber-darker theme instead of redlib's stock dark.css.
          handle /static/themes/dark.css {
            rewrite * /gruber-darker.css
            root * /etc/redlib-theme
            file_server
          }
          handle {
            reverse_proxy 127.0.0.1:${toString config.settings.redlib.port}
          }
        '';
      };
    };
  };
}
