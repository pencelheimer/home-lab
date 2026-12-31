{...}: {
  # T3 Code from boltflake/t3code-nix: upstream's release archives (pinned
  # hashes, patched for NixOS, so no nix-ld), tracking T3's frequent releases.
  # Update with `nix flake update t3code-nix`. Remote access is through
  # T3 Connect (outbound relay), so nothing is exposed here.
  #
  # One-time setup, as the user:
  #   t3 connect link && systemctl --user restart t3code-server
  # Logs: journalctl --user -u t3code-server
  flake.nixosModules.t3code = {config, ...}: let
    user = config.settings.user.name;
  in {
    programs.t3code = {
      # The free packages it caches only save seconds here: T3 itself comes
      # from upstream's releases and the unfree providers from their vendors.
      # Not worth trusting a third-party substituter system-wide.
      binaryCache = false;
      providers = ["claude" "antigravity"];
      telemetry.enable = false;

      # `t3 serve` as a systemd user service (t3code-server) on 127.0.0.1:3773.
      server = {
        enable = true;
        users = [user];
      };
    };

    # The unit's own PATH is only coreutils/grep/sed/systemd; give agents the
    # normal NixOS profiles (git, nix, sudo wrapper, ...). Profile symlinks,
    # so they follow rebuilds without a restart.
    systemd.user.services.t3code-server.path = [
      "/run/wrappers"
      "/etc/profiles/per-user/${user}"
      "/run/current-system/sw"
    ];

    # Start the user service at boot and keep it running without a login.
    users.users.${user}.linger = true;
  };
}
