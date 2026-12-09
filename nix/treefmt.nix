_: {
  perSystem = {
    treefmt.config = {
      programs = {
        alejandra.enable = true;
        deadnix.enable = true;
        prettier.enable = true;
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
      };

      settings.excludes = ["secrets/**"];
    };
  };
}
