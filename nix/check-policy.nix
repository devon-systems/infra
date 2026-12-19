_: {
  perSystem = {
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
        nativeBuildInputs = [pkgs.conftest pkgs.jq pkgs.ssh-to-age];
      } ''
        cd ${sopsSource}
        conftest verify --policy policy/sops

        shopt -s globstar nullglob
        for key in keys/*.pub; do
          name=$(basename "$key")
          if [[ $name =~ ^aly_[a-z0-9-]+\.pub$ ]]; then
            ssh-to-age -i "$key"
          fi
        done > "$TMPDIR/recipients"
        ls -1 keys > "$TMPDIR/key-files"
        find secrets -type f | sort > "$TMPDIR/secret-files"

        jq -n \
          --rawfile recipients "$TMPDIR/recipients" \
          --rawfile keyFiles "$TMPDIR/key-files" \
          --rawfile secretFiles "$TMPDIR/secret-files" \
          '{
            sops: {
              recipients: ($recipients | split("\n") | map(select(length > 0))),
              key_files: ($keyFiles | split("\n") | map(select(length > 0))),
              secret_files: ($secretFiles | split("\n") | map(select(length > 0)))
            }
          }' > "$TMPDIR/keys.json"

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
