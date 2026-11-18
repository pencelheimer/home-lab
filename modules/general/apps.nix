{...}: {
  flake.nixosModules.apps = {pkgs, lib, config, ...}: {
    environment.systemPackages = with pkgs; [
      wget
      curl
      yazi
      git-crypt
      cloudflared
      lm_sensors
      claude-code
      pandoc
      libreoffice
      rustc
      cargo
      go
      typst
    ];

    # Shared projects dir, accessible by the users group (like /srv/shared itself).
    systemd.tmpfiles.rules = [
      "d /srv/shared/projects 0770 root users -"
      # Install the NURE template as a user-local typst package for pencelheimer
      # (typst looks in $XDG_DATA_HOME/typst/packages/local/<name>/<version>/).
      # Symlink from the nix store into the user's 700 home — root-only write.
      "d /home/pencelheimer/.local/share 0755 pencelheimer users -"
      "d /home/pencelheimer/.local/share/typst 0755 pencelheimer users -"
      "d /home/pencelheimer/.local/share/typst/packages 0755 pencelheimer users -"
      "d /home/pencelheimer/.local/share/typst/packages/local 0755 pencelheimer users -"
      "L+ /home/pencelheimer/.local/share/typst/packages/local/nure/0.2.0 - - - ${pkgs.fetchFromGitHub {
        owner = "pencelheimer";
        repo = "typst-nure-template";
        rev = "54edb26d6b7a34c8df2e8ee30e65f1c2756be279";
        hash = "sha256-ALQ3AVyhucTIem2XT5QTi+LbQMxfSMV9d8qJ0wmA2Po=";
      }}"
    ];

    # `sudo nixos-rebuild` runs as root on the pencelheimer-owned flake repo;
    # trust it system-wide (/etc/gitconfig) or git fails the ownership guard.
    programs.git.enable = true;
    programs.git.config.safe.directory = [config.settings.flake-path];

    programs.neovim.enable = true;
    programs.neovim.defaultEditor = true;

    programs.tmux = {
      enable = true;
      baseIndex = 1;
      keyMode = "vi";
      clock24 = true;
    };

    # Claude Code Remote Control (headless server mode) — runs as pencelheimer
    # in the shared projects dir so its ~/.claude auth + project context apply.
    # `claude remote-control` = server subcommand (no TTY needed). Requires a
    # claude.ai subscription login (Remote Control does not work with API keys).
    systemd.services.claude-remote-control = {
      description = "Claude Code Remote Control (headless server)";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      serviceConfig = {
        User = "pencelheimer";
        Group = "users";
        # Run via a login bash so claude picks up pencelheimer's real shell
        # environment (PATH, aliases, tooling) from their profile.
        Shell = "${pkgs.bash}/bin/bash";
        WorkingDirectory = "/srv/shared/projects";
        ExecStart = "${pkgs.bash}/bin/bash -lc 'exec claude remote-control --name projects'";
        Restart = "on-failure";
        RestartSec = "5";
      };
    };
  };
}
