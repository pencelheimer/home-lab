{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # Pinned for PostgreSQL only, see modules/services/postresql.nix
    nixpkgs-postgresql.url = "github:nixos/nixpkgs/55bfb4d7437bd4e09ab7cba58a43bd68eb310044";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    copyparty.url = "github:9001/copyparty";
    hermes-agent.url = "github:NousResearch/hermes-agent";
    # No nixpkgs follows: upstream asks not to (its builds are tested on its own pin).
    t3code-nix.url = "github:boltflake/t3code-nix";
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; }
    (inputs.import-tree ./modules);
}
