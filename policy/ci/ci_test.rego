package main

valid_nix_config := "connect-timeout = 5\ndownload-buffer-size = 268435456\nfallback = true\n"

valid_step(uses) := {"uses": uses}

path_check_step := {"run": "git diff --name-only HEAD~1 HEAD"}

nix_install_step(cond) := {
	"if": cond,
	"uses": "DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa",
}

eval_cache_step := {
	"uses": "actions/cache@55cc8345863c7cc4c66a329aec7e433d2d1c52a9",
	"with": {"path": "~/.cache/nix/eval-cache-v*"},
}

cachix_step(continue_on_error) := {
	"uses": "cachix/cachix-action@982fc1dcbd6f7b2fc2fffb14df5755bd482f4a1d",
	"continue-on-error": continue_on_error,
}

base_workflows := [{
	"path": ".github/workflows/check-nix.yml",
	"contents": {
		"on": {"pull_request": null},
		"env": {"NIX_CONFIG": valid_nix_config},
		"jobs": {"check-flake": {"steps": [
			valid_step("actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"),
			valid_step("./.github/actions/local"),
			path_check_step,
			nix_install_step("steps.paths.outputs.run == 'true'"),
			eval_cache_step,
			cachix_step(true),
		]}},
	},
}]

test_valid_workflows_pass if {
	count(deny) == 0 with input as base_workflows
}

test_cachix_without_continue_on_error_denied if {
	bad := [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"jobs": {"check-flake": {"steps": [
				cachix_step(false),
				valid_step("cachix/cachix-action@982fc1dcbd6f7b2fc2fffb14df5755bd482f4a1d"),
			]}},
		},
	}]
	msgs := deny with input as bad
	msgs == {".github/workflows/check-nix.yml: job check-flake cachix-action step must set continue-on-error: true"}
}

test_unpinned_action_denied if {
	bad := [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"jobs": {"check-flake": {"steps": [valid_step("actions/checkout@v4")]}},
		},
	}]
	msgs := deny with input as bad
	msgs == {".github/workflows/check-nix.yml: job check-flake action actions/checkout@v4 must pin a 40-char commit SHA"}
}

test_short_sha_action_denied if {
	bad := [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"jobs": {"check-flake": {"steps": [valid_step("actions/checkout@3d3c42e")]}},
		},
	}]
	msgs := deny with input as bad
	msgs == {".github/workflows/check-nix.yml: job check-flake action actions/checkout@3d3c42e must pin a 40-char commit SHA"}
}

test_pr_nix_without_path_gate_denied if {
	bad := [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {"check-flake": {"steps": [
				valid_step("DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa"),
				eval_cache_step,
			]}},
		},
	}]
	msgs := deny with input as bad
	msgs == {".github/workflows/check-nix.yml: job check-flake installs Nix on pull_request without a path gate"}
}

test_nix_job_without_eval_cache_denied if {
	bad := [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {"check-flake": {"steps": [
				path_check_step,
				nix_install_step("steps.paths.outputs.run == 'true'"),
			]}},
		},
	}]
	msgs := deny with input as bad
	msgs == {".github/workflows/check-nix.yml: job check-flake installs Nix and must cache ~/.cache/nix/eval-cache-v*"}
}

test_nix_workflow_without_nix_config_tuning_denied if {
	bad := [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": "accept-flake-config = true\n"},
			"jobs": {"check-flake": {"steps": [
				path_check_step,
				nix_install_step("steps.paths.outputs.run == 'true'"),
				eval_cache_step,
			]}},
		},
	}]
	msgs := deny with input as bad
	msgs == {
		".github/workflows/check-nix.yml: workflow env.NIX_CONFIG must set connect-timeout",
		".github/workflows/check-nix.yml: workflow env.NIX_CONFIG must set download-buffer-size",
		".github/workflows/check-nix.yml: workflow env.NIX_CONFIG must set fallback",
	}
}
