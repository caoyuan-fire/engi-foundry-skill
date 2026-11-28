import json
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "engifoundry-init"
SCRIPT_SH = SKILL / "scripts" / "init.sh"
SCRIPT_PS1 = SKILL / "scripts" / "init.ps1"
TEMPLATES = SKILL / "references" / "templates"
WORKSPACE_TEMPLATE = SKILL / "references" / "workspace.md"


class InitScriptsTests(unittest.TestCase):
    def run_sh(self, command, project, expected=0):
        result = subprocess.run(
            ["sh", str(SCRIPT_SH), command, "--project-root", str(project)],
            text=True,
            stdin=subprocess.DEVNULL,
            timeout=10,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        self.assertEqual(result.returncode, expected, result.stderr or result.stdout)
        return result

    def test_runtime_uses_native_scripts_and_static_templates(self):
        self.assertTrue(SCRIPT_SH.exists())
        self.assertTrue(SCRIPT_PS1.exists())
        self.assertFalse((SKILL / "scripts" / "init.py").exists())
        self.assertIn("param(", SCRIPT_PS1.read_text())
        self.assertEqual(
            {path.name for path in TEMPLATES.iterdir()},
            {"engifoundry.config.json", "initialization.json", "handoff.md"},
        )
        self.assertEqual({path.name for path in SCRIPT_SH.parent.iterdir()}, {"init.sh", "init.ps1"})

    def test_init_creates_and_checks_complete_scaffold(self):
        with tempfile.TemporaryDirectory(prefix="engi foundry ") as tmp:
            project = Path(tmp)

            result = self.run_sh("init", project)
            self.assertIn("status: ok", result.stdout)
            self.assertFalse((project / ".engifoundry.config.json").exists())
            self.assertFalse((project / ".engifoundry-packages").exists())
            self.assertEqual(
                {path.name for path in project.iterdir() if "engifoundry" in path.name},
                {"engifoundry.config.json", ".engifoundry"},
            )
            self.assertFalse((project / ".gitignore").exists())
            self.assertEqual(
                (project / "engifoundry.config.json").read_text(),
                (TEMPLATES / "engifoundry.config.json").read_text(),
            )
            self.assertEqual(
                (project / ".engifoundry" / "workspace.md").read_text(),
                WORKSPACE_TEMPLATE.read_text(),
            )
            root_config = json.loads((project / "engifoundry.config.json").read_text())
            self.assertEqual(
                root_config,
                {
                    "schemaVersion": 1,
                    "initializationConfig": ".engifoundry/initialization.json",
                    "workspaceGuide": ".engifoundry/workspace.md",
                },
            )
            data = project / ".engifoundry"
            self.assertEqual(
                {path.relative_to(data).as_posix() for path in data.rglob("*")},
                {
                    "initialization.json", "workspace.md", "templates", "templates/handoff.md",
                },
            )
            self.assertEqual(json.loads((data / "initialization.json").read_text())["status"], "complete")
            self.assertEqual((data / "templates/handoff.md").read_bytes(), (TEMPLATES / "handoff.md").read_bytes())

            result = self.run_sh("check", project)
            self.assertIn("status: ok", result.stdout)

    def test_init_leaves_workspace_gitignore_alone(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            gitignore = project / ".gitignore"
            gitignore.write_text("node_modules/")

            self.run_sh("init", project)

            self.assertEqual(gitignore.read_text(), "node_modules/")

    def test_init_refuses_to_overwrite_existing_scaffold(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            (project / "engifoundry.config.json").write_text("{}\n")

            result = self.run_sh("init", project, expected=1)
            self.assertIn("status: blocked", result.stdout)
            self.assertIn("path already exists", result.stderr)

    def test_init_keeps_existing_workflow_paths(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            package = project / ".engifoundry" / "packages" / "PHASE-001" / "PAK-001"
            handoff = project / ".engifoundry" / "artifacts" / "handoffs"
            package.mkdir(parents=True)
            handoff.mkdir(parents=True)
            (package / "package.config.json").write_text('{"executionMode":"OCHESTR"}\n')
            (handoff / "existing.md").write_text("# Existing handoff\n")

            result = self.run_sh("init", project)

            self.assertIn("status: ok", result.stdout)
            self.assertEqual((package / "package.config.json").read_text(), '{"executionMode":"OCHESTR"}\n')
            self.assertEqual((handoff / "existing.md").read_text(), "# Existing handoff\n")
            self.assertTrue((project / "engifoundry.config.json").is_file())
            self.assertEqual(json.loads((project / ".engifoundry" / "initialization.json").read_text())["status"], "complete")

    def test_init_reports_collision_with_core_template_directory(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            data = project / ".engifoundry"
            data.mkdir()
            (data / "templates").write_text("User content")

            result = self.run_sh("init", project, expected=1)

            self.assertIn("status: blocked", result.stdout)
            self.assertIn("path already exists", result.stderr)
            self.assertEqual((data / "templates").read_text(), "User content")
            self.assertFalse((project / "engifoundry.config.json").exists())

    def test_check_reports_every_missing_required_path(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            self.run_sh("init", project)
            (project / ".engifoundry" / "workspace.md").unlink()
            (project / ".engifoundry" / "templates" / "handoff.md").unlink()

            result = self.run_sh("check", project, expected=1)
            self.assertIn("status: failed", result.stdout)
            self.assertIn("workspace.md", result.stderr)
            self.assertIn("templates/handoff.md", result.stderr)

    def test_init_is_idempotent_with_existing_task_records(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            self.run_sh("init", project)
            entry = project / "engifoundry.config.json"
            old_fields = {
                **json.loads(entry.read_text()),
                "executorConfig": ".engifoundry/retired-executors.json",
                "workflowConfig": ".engifoundry/retired-workflows.json",
            }
            entry.write_text(json.dumps(old_fields))
            record = project / ".engifoundry" / "packages" / "existing.json"
            record.parent.mkdir()
            record.write_text('{"status":"completed"}\n')

            self.run_sh("init", project)
            self.run_sh("check", project)
            self.assertEqual(json.loads(entry.read_text()), old_fields)
            self.assertEqual(record.read_text(), '{"status":"completed"}\n')
            self.assertFalse((project / ".engifoundry" / ".gitignore").exists())

    @unittest.skipUnless(shutil.which("pwsh"), "PowerShell Core is not installed")
    def test_powershell_init_and_check(self):
        with tempfile.TemporaryDirectory(prefix="engi foundry ") as tmp:
            for command in ("init", "init", "check"):
                result = subprocess.run(
                    [
                        "pwsh",
                        "-NoProfile",
                        "-NonInteractive",
                        "-File",
                        str(SCRIPT_PS1),
                        "-Command",
                        command,
                        "-ProjectRoot",
                        tmp,
                    ],
                    text=True,
                    encoding="utf-8",
                    stdin=subprocess.DEVNULL,
                    timeout=15,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                )
                self.assertEqual(result.returncode, 0, result.stderr or result.stdout)
                self.assertIn("status: ok", result.stdout)
            initialization = Path(tmp) / ".engifoundry" / "initialization.json"
            self.assertEqual(json.loads(initialization.read_text())["status"], "complete")
            self.assertEqual(
                {path.name for path in initialization.parent.iterdir()},
                {"initialization.json", "workspace.md", "templates"},
            )


if __name__ == "__main__":
    unittest.main()
