# Terraform policies

Conftest 0.71.1 evaluates reusable Azure, AWS and GCP module source files and GitHub Actions workflows. Run from this repository with Python 3.9+ and Conftest on PATH.

```sh
make check
python3 check.py ../terraform-azurerm-nat-gateway
python3 check.py ../terraform-azurerm-nat-gateway --enforcement deny
```

Use `--working-directory path/to/module` for a module below the caller root. Each invocation checks direct *.tf files there and all .yml and .yaml workflows in the repository's .github/workflows directory. Run separately for each additional module. Examples, nested child contents, Terraform plans and cloud resources are outside this check. Terraform JSON configuration is unsupported.

## Rules

- Local module sources must be relative child paths starting with ./ and containing simple directory names. Sibling paths break standalone consumers.
- External GitHub modules must match the caller cloud and use `git::https://github.com/michaelbrister/terraform-PROVIDER-NAME.git?ref=VERSION`. Use a protected vMAJOR.MINOR.PATCH tag or a full lowercase SHA. Distribution is GitHub-only.
- The workflow derives the cloud from the repository name. For a local checkout under a different name, pass `--repository-name terraform-aws-demo` or the corresponding canonical name. Unsupported names fail before evaluation.

| Repository prefix | Approved required provider sources |
| --- | --- |
| terraform-azurerm- | hashicorp/azurerm, azure/azapi |
| terraform-aws- | hashicorp/aws, hashicorp/awscc |
| terraform-google- | hashicorp/google, hashicorp/google-beta |

Update the source sets in policies/providers. Shared dependency rules are in policies/modules.rego.

- Pin external job and action uses references to a full lowercase commit SHA. Local actions are allowed. Docker actions require a SHA-256 image digest.

The default warn mode reports findings as GitHub annotations. Deny returns failure for any violation. Missing files, unsupported inputs, path traversal, symlinked inputs and evaluation failures block both modes. The runner uses an isolated working directory and never invokes Terraform or executes code from the scanned repository.

## Release process

Publish this repository as michaelbrister/terraform-policies on GitHub. Review policy changes with `make check`, then update the policy checkout SHA in terraform-module-workflows/.github/workflows/conftest.yml. Each workflow revision fixes one policy version. Roll it out with reviewed caller SHA updates. Keep the runner and installer under the same review as the policies.
