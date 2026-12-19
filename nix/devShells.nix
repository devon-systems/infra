_: {
  perSystem = {
    inputs',
    pkgs,
    ...
  }: {
    devShells.default = pkgs.mkShell {
      packages = [
        inputs'.dvnpkgs.packages.dvn-sops
        pkgs.age
        pkgs.git
        pkgs.jq
        pkgs.just
        pkgs.nixd
        pkgs.opentofu
        pkgs.sops
        pkgs.ssh-to-age
        pkgs.yq-go
      ];

      shellHook = ''
        export FLAKE="." NH_FLAKE="."
        echo "Welcome to the infra devShell."
      '';
    };
  };
}
