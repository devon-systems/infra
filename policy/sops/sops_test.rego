package main

base_data := {
	"recipients": ["age1alice", "age1bob"],
	"key_files": ["aly_lavaridge.pub", "aly_mauville.pub"],
	"secret_files": ["secrets/b2.yaml"],
}

base_input := [
	{
		"path": ".sops.yaml",
		"contents": {
			"creation_rules": [
				{
					"path_regex": "^secrets/.*\\.ya?ml$",
					"key_groups": [{"age": ["age1alice", "age1bob"]}],
				},
			],
		},
	},
	{
		"path": "secrets/b2.yaml",
		"contents": {"sops": {"age": [{"recipient": "age1alice"}, {"recipient": "age1bob"}]}},
	},
]

test_valid_sops_setup_passes if {
	count(deny) == 0 with input as base_input with data.sops as base_data
}

test_unexpected_key_file_denied if {
	bad_data := object.union(base_data, {
		"key_files": ["aly_lavaridge.pub", "root_mauville.pub", "flux_k8s.pub", "aly_Upper.pub", "id_ed25519"],
	})
	msgs := deny with input as base_input with data.sops as bad_data
	msgs == {
		"keys/root_mauville.pub: unexpected key file",
		"keys/flux_k8s.pub: unexpected key file",
		"keys/aly_Upper.pub: unexpected key file",
		"keys/id_ed25519: unexpected key file",
	}
}

test_empty_recipients_denied if {
	bad_data := object.union(base_data, {
		"recipients": [],
		"key_files": [],
	})
	msgs := deny with input as base_input with data.sops as bad_data
	"keys/: at least one aly_<host>.pub recipient key is required" in msgs
}

test_non_yaml_secret_file_denied if {
	bad_data := object.union(base_data, {
		"secret_files": ["secrets/b2.yaml", "secrets/token.txt"],
	})
	msgs := deny with input as base_input with data.sops as bad_data
	msgs == {"secrets/token.txt: non-YAML file in secrets directory is not checked by SOPS policy"}
}

test_creation_rule_recipient_mismatch_denied if {
	bad_input := [
		{
			"path": ".sops.yaml",
			"contents": {
				"creation_rules": [
					{
						"path_regex": "^secrets/.*\\.ya?ml$",
						"key_groups": [{"age": ["age1alice"]}],
					},
				],
			},
		},
		base_input[1],
	]
	msgs := deny with input as bad_input with data.sops as base_data
	count(msgs) == 1
}

test_encrypted_file_missing_recipient_denied if {
	bad_input := [
		base_input[0],
		{
			"path": "secrets/b2.yaml",
			"contents": {"sops": {"age": [{"recipient": "age1alice"}]}},
		},
	]
	msgs := deny with input as bad_input with data.sops as base_data
	count(msgs) == 1
}
