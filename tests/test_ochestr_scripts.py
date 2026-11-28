import json
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "skills" / "engifoundry-ochestr" / "scripts"
INIT = ROOT / "skills/engifoundry-init/scripts/init.sh"


class OchestrScriptsTests(unittest.TestCase):
    def run_script(self, project, action, options=None, expected=0, *, powershell=False):
        options = options or {}
        if powershell:
            args = ["pwsh", "-NoProfile", "-NonInteractive", "-File", str(SCRIPTS / "orch.ps1")]
            args += ["-Action", action, "-ProjectRoot", str(project)]
            for option, value in options.items():
                args += ["-" + "".join(part.capitalize() for part in option.split("-")), value]
        else:
            args = ["sh", str(SCRIPTS / "orch.sh"), action, "--project-root", str(project)]
            for option, value in options.items():
                args += [f"--{option}", value]
        result = subprocess.run(args, text=True, capture_output=True, stdin=subprocess.DEVNULL, timeout=15)
        self.assertEqual(result.returncode, expected, result.stderr or result.stdout)
        return json.loads(result.stdout) if result.stdout.strip() else None

    def exercise_plan(self, project, *, powershell=False):
        self.assertFalse((project / ".engifoundry/packages").exists())
        phase = self.run_script(project, "create-phase", powershell=powershell)
        self.assertEqual(phase["phaseId"], "PHASE-001")
        ignore_file = project / ".engifoundry/packages/.gitignore"
        self.assertEqual(ignore_file.read_text(), "*\n")
        self.assertFalse((project / ".engifoundry/.gitignore").exists())
        second = self.run_script(project, "create-phase", powershell=powershell)
        self.assertEqual(second["phaseId"], "PHASE-002")
        extension = self.run_script(
            project, "create-phase",
            {"kind": "extension", "base-phase-id": "PHASE-001"},
            powershell=powershell,
        )
        self.assertEqual(extension["phaseId"], "PHASE-001-EX01")
        extension_config = ignore_file.parent / extension["phaseId"] / "phase.config.json"
        self.assertEqual(json.loads(extension_config.read_text())["basePhaseId"], "PHASE-001")
        title = 'Update the "client" adapter\n路径\t\\tests'
        created = self.run_script(
            project, "create-ochestr",
            {"phase-id": "PHASE-001", "job-count": "002", "title": title},
            powershell=powershell,
        )
        self.assertEqual(created["executionMode"], "OCHESTR")
        phase_dir = project / ".engifoundry/packages/PHASE-001"
        plan_dir = phase_dir / "PAK-001"
        plan_path = plan_dir / "package.config.json"
        plan = json.loads(plan_path.read_text())
        subprocess.run(["git", "init", "-q", str(project)], check=True)
        subprocess.run(
            ["git", "-C", str(project), "check-ignore", "--quiet", str(plan_path.relative_to(project))],
            check=True,
        )
        self.assertEqual(plan["title"], title)
        self.assertEqual(plan["planning"], {"status": "draft"})
        self.assertEqual(plan["execution"], {"status": "not-started"})
        self.assertNotIn("jobs", plan)
        self.assertNotIn("packages", json.loads((phase_dir / "phase.config.json").read_text()))
        self.assertFalse((phase_dir.parent / "phase.index.json").exists())
        refs = {"phase-id": "PHASE-001", "package-id": "PAK-001"}
        draft = self.run_script(project, "check", refs, expected=1, powershell=powershell)
        self.assertIn("incomplete-summary", draft["details"])
        self.assertIn("missing-job-acceptance", draft["details"])

        (plan_dir / "summary.md").write_text("# Upgrade adapter\nImplement then exercise both clients.\n")
        plan["acceptanceCriteria"] = ["The upgrade works for both clients."]
        plan_path.write_text(json.dumps(plan, indent=2))
        for number, path in enumerate(sorted((plan_dir / "jobs").iterdir())):
            (path / "job.md").write_text("# Job\nCheck the adapter outcome.\n")
            job_file = path / "job.config.json"
            job = json.loads(job_file.read_text())
            job["dependsOn"] = ["JOB-001"] if number else []
            job["allowedAreas"] = ["src/adapter"]
            job["acceptanceCriteria"] = ["The relevant cases pass."]
            job_file.write_text(json.dumps(job, indent=2))

        check = self.run_script(project, "check", refs, powershell=powershell)
        self.assertEqual(check["status"], "ok")
        self.assertEqual(check["jobCount"], 2)
        self.assertEqual(check["executionMode"], "OCHESTR")
        plan["executionMode"] = "package"
        plan_path.write_text(json.dumps(plan))
        rejected = self.run_script(project, "check", refs, expected=1, powershell=powershell)
        self.assertIn("invalid-execution-mode", rejected["details"])

    def initialize(self, project):
        subprocess.run(
            ["sh", str(INIT), "init", "--project-root", str(project)],
            check=True, capture_output=True,
        )

    def exercise_init_boundary(self, project, *, powershell=False):
        def assert_init_required():
            rejected = self.run_script(project, "create-phase", expected=2, powershell=powershell)
            self.assertEqual(rejected["reason"], "init-required")
            self.assertFalse((project / ".engifoundry/packages").exists())

        assert_init_required()
        self.initialize(project)
        entry = project / "engifoundry.config.json"
        config = json.loads(entry.read_text())
        self.assertNotIn("packageRoot", config)
        record = project / config["initializationConfig"]
        complete = record.read_text()
        record.unlink()
        assert_init_required()
        record.write_text(json.dumps({"status": "in-progress"}))
        assert_init_required()
        record.write_text(complete)
        self.exercise_plan(project, powershell=powershell)

    def test_shell_requires_init_then_allocates_and_checks_ochestr_plans(self):
        with tempfile.TemporaryDirectory(prefix="engi foundry ") as tmp:
            self.exercise_init_boundary(Path(tmp))

    @unittest.skipUnless(shutil.which("pwsh"), "PowerShell Core is not installed")
    def test_powershell_requires_init_then_allocates_and_checks_ochestr_plans(self):
        with tempfile.TemporaryDirectory(prefix="engi foundry ") as tmp:
            self.exercise_init_boundary(Path(tmp), powershell=True)

    def test_shell_ignores_old_package_root(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            self.initialize(project)
            entry = project / "engifoundry.config.json"
            config = json.loads(entry.read_text())
            config["packageRoot"] = ".engifoundry/custom plans"
            entry.write_text(json.dumps(config))
            self.run_script(project, "create-phase")
            second = self.run_script(project, "create-phase")
            self.assertEqual(second["phaseId"], "PHASE-002")
            self.assertTrue((project / ".engifoundry/packages/PHASE-002/phase.config.json").is_file())
            self.assertFalse((project / ".engifoundry/custom plans").exists())


if __name__ == "__main__":
    unittest.main()
