_default:
    @just --list

[group('opentofu')]
fmt:
    tofu -chdir=terraform fmt

[group('opentofu')]
validate:
    tofu -chdir=terraform init -backend=false -input=false
    tofu -chdir=terraform validate

[group('opentofu')]
plan:
    tofu -chdir=terraform init
    tofu -chdir=terraform plan

[group('opentofu')]
apply:
    tofu -chdir=terraform init
    tofu -chdir=terraform apply

[group('secrets')]
[positional-arguments]
sops-edit FILE:
    #!/usr/bin/env bash
    set -euo pipefail
    case "$1" in
        secrets/*) sops "$1" ;;
        *) sops "secrets/$1" ;;
    esac

[group('secrets')]
sops-bootstrap:
    dvn-sops bootstrap

[group('secrets')]
sops-rekey:
    dvn-sops rekey --no-flux
