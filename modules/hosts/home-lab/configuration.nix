{self, inputs, ...}: {
  flake.nixosConfigurations.home-lab = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";

    modules = [
      self.nixosModules.home-lab

      inputs.copyparty.nixosModules.default
      inputs.hermes-agent.nixosModules.default
      inputs.t3code-nix.nixosModules.default
    ];
  };

  flake.nixosModules.home-lab = {pkgs, ...}: {
    imports = [
      self.nixosModules.nix
      self.nixosModules.user
      self.nixosModules.locale
      self.nixosModules.networkmanager
      self.nixosModules.avahi

      self.nixosModules.ssh
      self.nixosModules.kmscon
      self.nixosModules.podman
      self.nixosModules.healthcheck-heartbeat

      self.nixosModules.apps
      self.nixosModules.fish

      self.nixosModules.cloudflared
      self.nixosModules.caddy
      self.nixosModules.postgresql
      self.nixosModules.vaultwarden
      self.nixosModules.miniflux
      self.nixosModules.rssbridge
      self.nixosModules.ntfy
      self.nixosModules.radicale
      self.nixosModules.navidrome
      self.nixosModules.qbittorrent
      self.nixosModules.copyparty
      self.nixosModules.microbin
      self.nixosModules.cist-schedule
      self.nixosModules.home-assistant
      self.nixosModules.esphome
      self.nixosModules.redlib
      self.nixosModules.rusty-dlp
      self.nixosModules.hermes
      self.nixosModules.t3code
    ];

    settings.flake-path = "/srv/shared/flake";
    settings.user.name = "pencelheimer";
    settings.user.initial-password = "12345";

    system.stateVersion = "26.05";

    networking.hostName = "home-lab";

    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;

    boot.kernelPackages = pkgs.linuxPackages_latest;
  };
}
