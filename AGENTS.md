# Infra

Validate changes with `nix fmt`, `nix flake check`, and `tofu -chdir=terraform plan`.
The B2 backend does not lock OpenTofu state; review every plan before applying and never run concurrent applies.
Edit secrets with `just sops-edit` and rekey after `keys/` changes with `just sops-rekey`.
