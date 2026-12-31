{inputs, ...}: {
  flake.nixosModules.hermes = {
    pkgs,
    lib,
    config,
    ...
  }: {
    options = {
      settings.hermes = with lib.types; {
        env-files = lib.mkOption {
          type = listOf path;
          description = "List of environemnt files accessed by the agent";
        };
      };
    };

    config = {
      services.hermes-agent = {
        enable = true;
        addToSystemPackages = true;
        environmentFiles = config.settings.hermes.env-files;
        extraPackages = with pkgs; [playwright-mcp antigravity-cli];
        extraPlugins = [
          (pkgs.applyPatches {
            # Plain name (no version-like suffix) so lib.getName() stays
            # "antigravity-oauth" and the plugin keeps its install path.
            name = "antigravity-oauth";
            src = pkgs.fetchFromGitHub {
              owner = "neerazz";
              repo = "hermes-antigravity-oauth";
              rev = "97b4b7d4dff3d5e4797693534c356d1142833e84";
              hash = "sha256-osM+wgzvidoS4xqhlWuG+aEULj5c2Wr4rKdHtC591/A=";
            };
            # Its 429 watchdog compared a monotonic start time with log mtimes,
            # so it never ignored stale agy logs and one 429 kept failing later
            # turns. Still unfixed upstream as of 2026-12-07 (e4d0752); drop
            # when it is.
            patches = [./hermes-antigravity-oauth-quota.patch];
          })
        ];
        settings.plugins.enabled = ["antigravity-oauth"];

        # Gemini on the Google Antigravity plan, through the antigravity-oauth
        # plugin (every call is the official `agy` CLI, using agy's own login in
        # /var/lib/hermes/.gemini/antigravity-cli). Sign in once as the hermes
        # user: `hermes-as auth add antigravity-oauth`. IDs are exact and
        # account-specific: list them with `sudo -u hermes -H agy models`.
        settings.model = {
          provider = "antigravity-oauth";
          default = "gemini-4-neon-medium";
        };

        # Used when Gemini fails (agy signed out, plan limits, outage).
        settings.fallback_model = {
          provider = "openrouter";
          # -0731 pinned snapshot: $0.08/$0.18 per M vs $0.14/$0.28 on the rolling
          # id (checked 2026-08-13), same 1M context
          model = "deepseek/deepseek-v4-flash-0731";
        };

        settings.auxiliary.vision = {
          provider = "openrouter";
          model = "qwen/qwen3.5-flash-02-23";
        };

        settings.display = {
          show_reasoning = true;
          show_cost = true;
          streaming = true;
          tool_progress = "verbose";
          platforms.telegram = {
            tool_progress = "verbose";
            tool_preview_length = 1000;
          };
        };

        settings.platforms.telegram.enabled = true;

        mcpServers.playwright = {
          command = "playwright-mcp";
          args = ["--headless" "--isolated"];
          timeout = 180;
        };
      };

      systemd.services.hermes-agent.serviceConfig.ReadWritePaths = ["/srv/shared"];
      users.users.hermes.extraGroups = ["users"];
      # Rebuild service runs as root with no $HOME; it must trust the
      # pencelheimer-owned flake repo or git fails the ownership guard.
      # This writes to /etc/gitconfig (system-wide), read by all users.
      programs.git.enable = true;
      programs.git.config = {
        safe.directory = ["${config.settings.flake-path}"];
      };
      environment.shellAliases.hermes-as = "sudo -u hermes -H env HERMES_HOME=/var/lib/hermes/.hermes hermes";
      # agy CLI provides the `agy` command the antigravity-oauth plugin delegates to.
      environment.systemPackages = with pkgs; [
        antigravity-cli
      ];

      systemd.services.hermes-agent.serviceConfig.SupplementaryGroups = ["systemd-journal"];
      systemd.services.hermes-agent.serviceConfig.NoNewPrivileges = lib.mkForce false;
      security.sudo.execWheelOnly = lib.mkForce false;
      security.sudo.extraRules = [
        {
          users = ["hermes"];
          commands = [
            {
              command = "/etc/hermes-rebuild.sh";
              options = ["NOPASSWD"];
            }
          ];
        }
      ];
      environment.etc."hermes-rebuild.sh" = {
        mode = "0555";
        text = ''
          #!/bin/sh
          # Trigger the rebuild as a dedicated, sandbox-unrestricted systemd unit.
          # hermes-agent runs with ProtectSystem=strict, which makes /nix and /boot
          # read-only even for a root child in this namespace - so the actual
          # nixos-rebuild must run OUTSIDE that mount namespace. Block until done.
          set -e
          exec systemctl start --wait hermes-rebuild.service
        '';
      };
      # The rebuild itself runs here: one-shot, root, unrestricted namespace,
      # so it can update /nix/var/nix/profiles, the nix store and the GRUB bootloader.
      # hermes-agent's own ProtectSystem sandbox stays fully intact.
      systemd.services.hermes-rebuild = {
        description = "rebuild+switch the NixOS configuration";
        after = ["network-online.target"];
        wants = ["network-online.target"];
        serviceConfig = {Type = "oneshot";};
        script = ''
          /run/current-system/sw/bin/nixos-rebuild switch --cores 0 --max-jobs auto \
            --flake ${config.settings.flake-path}
        '';
      };

      # Upstream packaging bug: pyproject.toml [tool.setuptools] py-modules
      # omits registration_lifecycle, so it never lands in the sealed venv
      # and hermes_cli/plugins.py:62 `from registration_lifecycle import ...`
      # raises ModuleNotFoundError -> `hermes gateway` dies during startup,
      # every time. Shipping the one missing file on PYTHONPATH is enough;
      # the venv itself is fine. NOTE: this has to be a real systemd
      # Environment= - the module's own `environment` option only merges into
      # $HERMES_HOME/.env, which Hermes loads from inside Python, far too
      # late to affect sys.path. Drop this once upstream py-modules lists the
      # module.
      systemd.services.hermes-agent.environment.PYTHONPATH = pkgs.runCommand "hermes-registration-lifecycle" {} ''
        mkdir -p $out
        cp ${inputs.hermes-agent}/registration_lifecycle.py $out/
      '';
      # antigravity-oauth plugin resolves its `agy` binary via PATH from inside
      # the hermes venv. The gateway unit's PATH doesn't include the agy CLI, so
      # point the plugin at the resolved binary explicitly.
      systemd.services.hermes-agent.environment.ANTIGRAVITY_CLI_PATH = "${pkgs.antigravity-cli}/bin/agy";
    };
  };
}
