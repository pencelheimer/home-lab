{inputs, ...}: {
  flake.nixosModules.postgresql = {pkgs, ...}: {
    services.postgresql = {
      enable = true;
      # Pinned to 19beta4 from the `nixpkgs-postgresql` input (nixpkgs 55bfb4d).
      # The data dir was initialised by 19beta4; pre-release builds change
      # CATALOG_VERSION_NO, so 19rc1 from current nixpkgs refuses to start on it
      # ("database files are incompatible with server"). To unpin: pg_dumpall
      # on beta4, switch to pkgs.postgresql_19 (or a stable major), re-init the
      # data dir, restore the dump, then drop the `nixpkgs-postgresql` input.
      package = inputs.nixpkgs-postgresql.legacyPackages.${pkgs.stdenv.hostPlatform.system}.postgresql_19;
    };
  };
}
