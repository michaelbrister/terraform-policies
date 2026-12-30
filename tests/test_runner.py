import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class PolicyTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.repo = Path(temp.name) / "terraform-azurerm-demo"
        self.repo.mkdir()
        self.main = self.repo / "main.tf"
        self.main.write_text('module "x" { source = "./child" }')
        self.workflow = self.repo / ".github/workflows/ci.yml"
        self.workflow.parent.mkdir(parents=True)
        self.workflow.write_text("jobs: {check: {steps: [{run: 'true'}]}}")

    def invoke(self, *args):
        return subprocess.run([sys.executable, "check.py", str(self.repo), *args],
                              capture_output=True, text=True)

    def test_clean(self):
        self.assertEqual(self.invoke("--enforcement", "deny").returncode, 0)

    def test_violations(self):
        self.main.write_text('module "x" { source = "../sibling" }')
        self.workflow.write_text("jobs: {check: {steps: [{uses: 'actions/checkout@v4'}]}}")
        result = self.invoke()
        self.assertEqual(result.returncode, 0)
        self.assertEqual(result.stdout.count("::warning::"), 2)
        self.assertEqual(self.invoke("--enforcement", "deny").returncode, 1)

    def test_invalid(self):
        self.main.write_text('module "broken" {')
        self.assertNotEqual(self.invoke().returncode, 0)

    def test_paths(self):
        self.assertNotEqual(self.invoke("--working-directory", "..").returncode, 0)
        (self.repo / "link.tf").symlink_to(self.main)
        self.assertNotEqual(self.invoke().returncode, 0)

    def test_subdirectory(self):
        child = self.repo / "child"
        child.mkdir()
        self.assertNotEqual(self.invoke("--working-directory", "child").returncode, 0)
        self.main.rename(child / "main.tf")
        self.assertEqual(self.invoke("--working-directory", "child").returncode, 0)

    def test_cloud_selection(self):
        for key in ("aws", "google", "azurerm"):
            self.main.write_text('terraform {\n required_providers {\n p = { source = "hashicorp/%s" }\n }\n}\n' % key)
            for target in ("aws", "google", "azurerm", "other"):
                run = self.invoke("--repository-name", "terraform-"+target+"-network", "--enforcement", "deny")
                self.assertEqual(run.returncode == 0, target == key, run.stderr + run.stdout)
