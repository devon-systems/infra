_: {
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
        ../policy/ast-grep
        (lib.fileset.fileFilter (file: file.hasExt "nix") ./.)
      ];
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

    checks.ast-grep =
      pkgs.runCommand "ast-grep" {
        nativeBuildInputs = [pkgs.ast-grep];
      } ''
        cd ${astGrepSource}
        ast-grep test --config policy/ast-grep/sgconfig.yml --skip-snapshot-tests
        ast-grep scan --config policy/ast-grep/sgconfig.yml flake.nix nix
        touch "$out"
      '';
  };
}
