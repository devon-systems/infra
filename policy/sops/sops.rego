package main

# Conftest --combine retains the relative path for SOPS rule selection.
rules := item.contents.creation_rules if {
	some item in input
	item.path == ".sops.yaml"
}

secret_files contains file if {
	some file in input
	file.path != ".sops.yaml"
}

expected_recipients := {r | some r in data.sops.recipients}

first_rule(path) := rules[min(indices)] if {
	indices := {i | some i, rule in rules; regex.match(object.get(rule, "path_regex", ""), path)}
	count(indices) > 0
}

deny contains msg if {
	count(expected_recipients) == 0
	msg := "keys/: at least one aly_<host>.pub recipient key is required"
}

deny contains msg if {
	some name in data.sops.key_files
	not regex.match(`^aly_[a-z0-9-]+\.pub$`, name)
	msg := sprintf("keys/%s: unexpected key file", [name])
}

deny contains msg if {
	some path in data.sops.secret_files
	not endswith(path, ".yaml")
	not endswith(path, ".yml")
	msg := sprintf("%s: non-YAML file in secrets directory is not checked by SOPS policy", [path])
}

deny contains msg if {
	some file in secret_files
	actual := {r |
		groups := first_rule(file.path).key_groups
		count(groups) == 1
		some r in groups[0].age
	}
	actual != expected_recipients
	msg := sprintf("%s: creation rule missing %v, extra %v", [file.path, expected_recipients - actual, actual - expected_recipients])
}

deny contains msg if {
	some file in secret_files
	actual := {key.recipient | some key in file.contents.sops.age}
	actual != expected_recipients
	msg := sprintf("%s: encrypted file missing %v, extra %v", [file.path, expected_recipients - actual, actual - expected_recipients])
}
