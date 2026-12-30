# Terraform policies

Conftest 0.71.1 evaluates reusable AzureRM module source files and GitHub Actions workflows. Run from this repository with Python 3.9+ and Conftest on PATH.

```sh
make check
python3 check.py ../terraform-azurerm-nat-gateway
python3 check.py ../terraform-azurerm-nat-gateway --enforcement deny
```

Use `--working-directory path/to/module` for a module below the caller root. Each invocation checks direct *.tf files there and all .yml and .yaml workflows in the repository's .github/workflows directory. Run separately for each additional module. Examples, nested child contents, Terraform plans and cloud resources are outside this check. Terraform JSON configuration is unsupported.

## Rules

- Local module sources must be relative child paths starting with ./ and containing simple directory names. Sibling paths break standalone consumers.
- Public Registry sources must use `michaelbrister/NAME/azurerm` with an exact version such as `0.1.0`. The explicit registry.terraform.io prefix is also accepted.
- External Git sources must match `git::https://github.com/michaelbrister/terraform-azurerm-NAME.git?ref=VERSION`. Use a stable vMAJOR.MINOR.PATCH protected tag or a full lowercase commit SHA. The policy checks reference syntax only. Repository tag protection and release smoke tests remain necessary.
- Explicit required_providers entries must specify hashicorp/azurerm or azure/azapi. Extend the reviewed allowlist in policies/modules.rego when onboarding providers.
- Pin external job and action uses references to a full lowercase commit SHA. Local actions are allowed. Docker actions require a SHA-256 image digest.

The default warn mode reports findings as GitHub annotations. Deny returns failure for any violation. Missing files, unsupported inputs, path traversal, symlinked inputs and evaluation failures block both modes. The runner uses an isolated working directory and never invokes Terraform or executes code from the scanned repository.

## Release process

Publish this repository as michaelbrister/terraform-policies on GitHub. Review policy changes with `make check`, then update the policy checkout SHA in terraform-module-workflows/.github/workflows/conftest.yml. Each workflow revision fixes one policy version. Roll it out with reviewed caller SHA updates. Keep the runner and installer under the same review as the policies.
