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

    programs.neovim.enable = true;
    programs.neovim.defaultEditor = true;

    programs.tmux = {
      enable = true;
      baseIndex = 1;
      keyMode = "vi";
      clock24 = true;
    };

  };
}
