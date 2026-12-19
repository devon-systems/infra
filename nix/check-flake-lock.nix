{inputs, ...}: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: let
    stripCacheUrl = url: lib.removeSuffix "/" (builtins.head (lib.splitString "?" url));
    extractCachePriority = url: let
      match = builtins.match ".*[?&]priority=([0-9]+).*" url;
    in
      if match == null
      then null
      else lib.toInt (builtins.head match);

    slowCaches = [
      "https://cache.numtide.com"
      "https://install.determinate.systems"
    ];

    flakeExtraSubstituters = ((import ../flake.nix).nixConfig or {}).extra-substituters or [];

    substituterHygieneFailures =
      lib.concatMap (url: let
        base = stripCacheUrl url;
        prio = extractCachePriority url;
      in
        lib.optional (builtins.elem base slowCaches && (prio == null || prio < 45))
        "flake.nix nixConfig.extra-substituters: slow cache ${url} must set ?priority=45 or higher")
      flakeExtraSubstituters;
  in {
    checks = {
      flake-lock-hygiene = inputs.dvnpkgs.lib.hygiene.mkFlakeLockCheck {
        inherit inputs lib pkgs;
        flakeLockPath = ../flake.lock;
        standaloneCachedInputs = ["dvnpkgs"];
      };
      substituter-hygiene = pkgs.runCommand "substituter-hygiene" {} (
        if substituterHygieneFailures == []
        then ''touch "$out"''
        else ''
          printf '%s\n' ${lib.escapeShellArgs substituterHygieneFailures} >&2
          exit 1
        ''
      );
    };
  };
}
