package main

workflow_path(path) := trim_prefix(path, "./")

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
