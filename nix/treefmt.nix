{inputs, ...}: {
  perSystem = {
    lib,
    system,
    ...
  }: let
    isLinux = lib.hasSuffix "-linux" system;
  in {
    treefmt.config = {
      settings.formatter = {
        ruff-check.options = ["--config" "${inputs.dvnpkgs.lib.hygiene.ruffConfig}"];
        ruff-format.options = ["--config" "${inputs.dvnpkgs.lib.hygiene.ruffConfig}"];
      };
      programs = {
        actionlint.enable = true;
        alejandra.enable = true;
        deadnix.enable = true;
        opa.enable = isLinux;
        prettier.enable = true;
        ruff-check.enable = true;
        ruff-format.enable = true;
        shellcheck.enable = true;
        shfmt = {
          enable = true;
          # treefmt-nix used to pass these by default. Newer releases leave
          # indent unset, and shfmt then rewrites two-space bodies as tabs.
          indent_size = 2;
          simplify = true;
        };
        statix.enable = true;
        terraform.enable = true;
        yamllint = {
          enable = true;
          settings.rules = {
            anchors = {forbid-undeclared-aliases = true;};
            key-duplicates = "enable";
          };
        };
      };

      settings.excludes = ["secrets/**"];
    };
  };
}
