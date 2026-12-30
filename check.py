"""Run trusted policies on the caller's files without executing caller code."""
import argparse
import re
import json
from pathlib import Path
import subprocess
import sys
import tempfile

POLICIES = Path(__file__).resolve().parent / "policies"


def inside(root, path):
    if path.is_absolute() or ".." in path.parts:
        raise ValueError("Expected a repository-relative path")
    current = root
    for part in path.parts:
        current /= part
        if current.is_symlink():
            raise ValueError("Symlink in policy input")
    return current


def inputs(root, directory):
    module = inside(root, directory)
    if not module.is_dir():
        raise ValueError("Module directory missing")
    files = list(module.glob("*.tf"))
    if list(module.glob("*.tf.json")):
        raise ValueError("Terraform JSON inputs are unsupported")
    if not files:
        raise ValueError("No Terraform files in selected directory")
    workflows = inside(root, Path(".github/workflows"))
    jobs = [*workflows.glob("*.yaml"), *workflows.glob("*.yml")]
    if not jobs:
        raise ValueError("No GitHub workflow files found")
    for namespace, paths in [("modules", files), ("github", jobs)]:
        for path in paths:
            if not inside(root, path.relative_to(root)).is_file():
                raise ValueError("Expected a regular file")
        yield namespace, sorted(paths)


def check(root, directory, enforcement, name):
    match = re.fullmatch(r"terraform-(azurerm|aws|google)-[a-z0-9][a-z0-9-]*", name)
    if not match:
        raise ValueError("Expected terraform-{azurerm,aws,google}-NAME")
    provider = match[1]
    print(f"Checking {provider} policies")
    count = 0
    # Avoid loading a caller's conftest.toml or policy directory.
    with tempfile.TemporaryDirectory() as cwd:
        context = Path(cwd) / "context.json"
        context.write_text(json.dumps({"context": {"provider": provider}}))
        for namespace, paths in inputs(root, directory):
            run = subprocess.run(["conftest", "test", "-p", str(POLICIES), "-n", namespace,
                                  "-d", str(context), "-o", "json", *map(str, paths)], cwd=cwd,
                                 capture_output=True, text=True)
            if run.returncode not in (0, 1) or not run.stdout.strip():
                raise ValueError(f"Conftest failed to evaluate {namespace}. Check input syntax and policies")
            results = json.loads(run.stdout)
            if sorted(row["filename"] for row in results) != list(map(str, paths)):
                raise ValueError("Incomplete policy evaluation")
            before = count
            for row in results:
                if row.get("exceptions") or row.get("errors") or row["namespace"] != namespace:
                    raise ValueError("Unexpected policy result")
                for failure in row.get("failures", []):
                    path = Path(row["filename"]).relative_to(root)
                    level = "warning" if enforcement == "warn" else "error"
                    text = f"{path}: {failure['msg']}"
                    print(f"::{level}::" + text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A"))
                    count += 1
            if run.returncode and before == count:
                raise ValueError("Conftest exited unsuccessfully")
            print(f"{namespace} checked {len(paths)} files")
    print(f"{count} policy violations ({enforcement})")
    return int(count > 0 and enforcement == "deny")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("repository", type=Path)
    parser.add_argument("--working-directory", type=Path, default=Path("."))
    parser.add_argument("--enforcement", choices=["warn", "deny"], default="warn")
    parser.add_argument("--repository-name")
    args = parser.parse_args()
    try:
        sys.exit(check(args.repository.resolve(), args.working_directory, args.enforcement,
                       args.repository_name or args.repository.resolve().name))
    except (OSError, ValueError, KeyError) as error:
        sys.exit(f"Policy check failed: {error}")
