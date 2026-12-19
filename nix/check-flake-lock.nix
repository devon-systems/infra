{inputs, ...}: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: {
    checks = {
      flake-lock-hygiene = inputs.dvnpkgs.lib.hygiene.mkFlakeLockCheck {
        inherit inputs lib pkgs;
        flakeLockPath = ../flake.lock;
        standaloneCachedInputs = ["dvnpkgs"];
      };
      substituter-hygiene = inputs.dvnpkgs.lib.hygiene.mkSubstituterCheck {
        inherit lib pkgs;
        flakeNixPath = ../flake.nix;
      };
    };
  };
}
