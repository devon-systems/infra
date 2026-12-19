_: {
  perSystem = {
    lib,
    pkgs,
    ...
  }: let
    rootLock = builtins.fromJSON (builtins.readFile ../flake.lock);
    lockNodes = rootLock.nodes;
    rootInputs = lockNodes.root.inputs;

    scaffoldingInputs = [
      "flake-parts"
      "import-tree"
      "treefmt-nix"
    ];

    scaffoldingFailures = lib.concatLists (lib.mapAttrsToList (
        inputName: nodeId: let
          node = lockNodes.${nodeId};
          subInputs = node.inputs or {};
        in
          lib.concatMap (
            scaffolding:
              lib.optional (
                inputName
                != scaffolding
                && subInputs ? ${scaffolding}
                && subInputs.${scaffolding} != [scaffolding]
              )
              "flake.lock: ${inputName}.inputs.${scaffolding} must follow ${scaffolding}"
          )
          scaffoldingInputs
      )
      rootInputs);

    flakePartsNode = lockNodes.${rootInputs.flake-parts};
    nixpkgsLibFollowsFailures =
      lib.optional ((flakePartsNode.inputs.nixpkgs-lib or null) != ["nixpkgs"])
      "flake.lock: flake-parts.inputs.nixpkgs-lib must follow root nixpkgs";

    flakeLockFailures = scaffoldingFailures ++ nixpkgsLibFollowsFailures;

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

    mkAssertionCheck = name: failures:
      pkgs.runCommand name {} (
        if failures == []
        then ''touch "$out"''
        else ''
          printf '%s\n' ${lib.escapeShellArgs failures} >&2
          exit 1
        ''
      );
  in {
    checks = {
      flake-lock-hygiene = mkAssertionCheck "flake-lock-hygiene" flakeLockFailures;
      substituter-hygiene = mkAssertionCheck "substituter-hygiene" substituterHygieneFailures;
    };
  };
}
