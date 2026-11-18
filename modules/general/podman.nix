{...}: {
  flake.nixosModules.podman = {pkgs, lib, ...}: {
    imports = [];

    # Default every oci-container to `pull = "newer"` (upstream default is
    # "missing", which never refreshes a cached :latest/:stable tag). Pulls on
    # each service start when the registry digest differs; falls back to the
    # local image if the registry is unreachable. Override per container with
    # its own `pull = ...`.
    options.virtualisation.oci-containers.containers = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        config.pull = lib.mkDefault "newer";
      });
    };

    config = {
      virtualisation.podman = {
        enable = true;
        autoPrune.enable = true;
        dockerCompat = true;
      };

      virtualisation.oci-containers.backend = "podman";

      environment.systemPackages = with pkgs; [
        docker-compose
      ];
    };
  };
}
