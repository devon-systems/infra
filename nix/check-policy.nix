{inputs, ...}: {
  perSystem = {
    inputs',
    lib,
    pkgs,
    system,
    ...
  }: let
    astGrepSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../flake.nix
        (lib.fileset.fileFilter (file: file.hasExt "nix") ./.)
      ];
    };
  in {
    checks = {
      sops-recipients = inputs.dvnpkgs.lib.hygiene.mkSopsPolicyCheck {
        inherit lib pkgs;
        dvnSops = inputs'.dvnpkgs.packages.dvn-sops;
        root = ../.;
      };

      ci-policy = inputs.dvnpkgs.lib.hygiene.mkCiPolicyCheck {
        inherit lib pkgs system;
        workflowsDir = ../.github/workflows;
      };

      ast-grep = inputs.dvnpkgs.lib.hygiene.mkAstGrepCheck {
        inherit lib pkgs;
        src = astGrepSource;
        profiles = ["core" "secrets"];
      };

      renovate-config = inputs.dvnpkgs.lib.hygiene.mkRenovateCheck {
        inherit pkgs;
        renovateConfig = ../renovate.json;
      };
    };
  };
}
