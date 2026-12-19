package main

required_nix_config_keys := [
	"connect-timeout",
	"download-buffer-size",
	"fallback",
]

workflow_path(path) := trim_prefix(path, "./")

installs_nix(job) if {
	some step in object.get(job, "steps", [])
	startswith(object.get(step, "uses", ""), "DeterminateSystems/nix-installer-action@")
}

workflow_installs_nix(contents) if {
	some _, job in object.get(contents, "jobs", {})
	installs_nix(job)
}

has_pull_request_trigger(contents) if {
	triggers := object.get(contents, "on", {})
	is_object(triggers)
	some trigger, _ in triggers
	trigger == "pull_request"
}

has_pull_request_trigger(contents) if {
	triggers := object.get(contents, "on", [])
	is_array(triggers)
	"pull_request" in triggers
}

step_checks_paths(step) if {
	contains(object.get(step, "run", ""), "scripts/ci-paths.py")
}

step_checks_paths(step) if {
	contains(object.get(step, "run", ""), "git diff --name-only")
}

job_has_path_check(job) if {
	some step in object.get(job, "steps", [])
	step_checks_paths(step)
}

job_needs_set(job) := {need | some need in job.needs} if {
	is_array(object.get(job, "needs", null))
}

job_needs_set(job) := {job.needs} if {
	is_string(object.get(job, "needs", null))
}

nix_install_gated_in_job(job) if {
	steps := object.get(job, "steps", [])
	some check_idx, check_step in steps
	step_checks_paths(check_step)
	some install_idx, install_step in steps
	startswith(object.get(install_step, "uses", ""), "DeterminateSystems/nix-installer-action@")
	check_idx < install_idx
	object.get(install_step, "if", "") != ""
}

nix_install_gated_by_needs(jobs, job) if {
	object.get(job, "if", "") != ""
	some dep in job_needs_set(job)
	job_has_path_check(object.get(jobs, dep, {}))
}

caches_eval_cache(job) if {
	some step in object.get(job, "steps", [])
	startswith(object.get(step, "uses", ""), "actions/cache@")
	contains(object.get(object.get(step, "with", {}), "path", ""), "eval-cache-v*")
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	has_pull_request_trigger(item.contents)
	jobs := object.get(item.contents, "jobs", {})
	some job_name, job in jobs
	installs_nix(job)
	not nix_install_gated_in_job(job)
	not nix_install_gated_by_needs(jobs, job)
	msg := sprintf("%s: job %s installs Nix on pull_request without a path gate", [path, job_name])
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	some job_name, job in object.get(item.contents, "jobs", {})
	installs_nix(job)
	not caches_eval_cache(job)
	msg := sprintf("%s: job %s installs Nix and must cache ~/.cache/nix/eval-cache-v*", [path, job_name])
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	workflow_installs_nix(item.contents)
	nix_config := object.get(object.get(item.contents, "env", {}), "NIX_CONFIG", "")
	some key in required_nix_config_keys
	not regex.match(sprintf(`(?m)^[ \t]*%s[ \t]*=`, [key]), nix_config)
	msg := sprintf("%s: workflow env.NIX_CONFIG must set %s", [path, key])
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	some job_name, job in object.get(item.contents, "jobs", {})
	some step in object.get(job, "steps", [])
	uses := object.get(step, "uses", "")
	startswith(uses, "cachix/cachix-action@")
	object.get(step, "continue-on-error", false) != true
	msg := sprintf("%s: job %s cachix-action step must set continue-on-error: true", [path, job_name])
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	some job_name, job in object.get(item.contents, "jobs", {})
	some step in object.get(job, "steps", [])
	uses := object.get(step, "uses", "")
	uses != ""
	not startswith(uses, "./")
	not regex.match(`^[^@]+@[0-9a-f]{40}$`, uses)
	msg := sprintf("%s: job %s action %s must pin a 40-char commit SHA", [path, job_name, uses])
}
