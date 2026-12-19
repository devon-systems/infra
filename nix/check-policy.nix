{inputs, ...}: {
  perSystem = {
    inputs',
    lib,
    pkgs,
    system,
    ...
  }: let
    isLinux = lib.hasSuffix "-linux" system;
    sopsSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../.sops.yaml
        ../keys
        ../policy/sops
        ../secrets
      ];
    };
    ciPolicySource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../.github/workflows
        ../policy/ci
      ];
    };
    astGrepSource = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../flake.nix
        (lib.fileset.fileFilter (file: file.hasExt "nix") ./.)
      ];
    };
    scriptsSource = lib.fileset.toSource {
      root = ../.;
      fileset = ../scripts;
    };
  in {
    checks.sops-recipients =
      pkgs.runCommand "sops-recipients" {
        nativeBuildInputs = [inputs'.dvnpkgs.packages.dvn-sops pkgs.conftest];
      } ''
        cd ${sopsSource}
        conftest verify --policy policy/sops
        dvn-sops recipients-data --no-flux --output "$TMPDIR/keys.json"

        shopt -s globstar nullglob
        conftest test --combine --policy policy/sops --data "$TMPDIR/keys.json" \
          .sops.yaml secrets/**/*.{yaml,yml}
        touch "$out"
      '';

    checks.ci-policy =
      pkgs.runCommand "ci-policy" {
        nativeBuildInputs =
          [pkgs.conftest]
          ++ lib.optional isLinux pkgs.zizmor;
      } ''
        cd ${ciPolicySource}
        shopt -s nullglob
        conftest verify --policy policy/ci
        conftest test --combine --policy policy/ci .github/workflows/*.{yml,yaml}
        ${lib.optionalString isLinux "zizmor --offline .github/workflows"}
        touch "$out"
      '';

    checks.ast-grep = inputs.dvnpkgs.lib.hygiene.mkAstGrepCheck {
      inherit lib pkgs;
      src = astGrepSource;
      profiles = ["core" "secrets"];
    };

    checks.scripts-typecheck = inputs.dvnpkgs.lib.hygiene.mkScriptsTypecheck {
      inherit lib pkgs;
      src = scriptsSource;
    };
  };
}
