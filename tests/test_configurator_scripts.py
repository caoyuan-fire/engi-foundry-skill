import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
INIT = ROOT / "skills" / "engifoundry-init"
SCRIPTS = INIT / "scripts"
CONFIGURE_SH = SCRIPTS / "configure.sh"
CONFIGURE_PS1 = SCRIPTS / "configure.ps1"


class ConfiguratorScriptsTests(unittest.TestCase):
    def test_init_skill_exposes_only_script_relay_and_custom_resolution(self):
        content = (INIT / "SKILL.md").read_text()
        self.assertIn("Configurator JSON is the question and state authority", content)
        self.assertIn("Submit the complete reply unchanged", content)
        self.assertIn("resolve-and-probe-cli", content)
        self.assertIn("A modification request always restarts the same complete four-question flow", content)
        self.assertIn("emit no model-authored conversational text", content)
        for narration in ("I should…", "I will…", "I’m…", "正在……", "接下来……", "已完成……"):
            self.assertIn(narration, content)
        for obsolete in ("executor.sh", "executor.ps1", "workflow.sh", "workflow.ps1", "state.sh", "state.ps1"):
            self.assertFalse((SCRIPTS / obsolete).exists())
            self.assertNotIn(obsolete, content)
        for script in (CONFIGURE_SH, CONFIGURE_PS1):
            script_content = script.read_text()
            self.assertIn("仅用于重任务协作执行", script_content)
            self.assertIn("轻任务按需审查", script_content)
            self.assertIn("heavyweight task execution", script_content)
            self.assertIn("optional light-task Review", script_content)
            self.assertIn("强制 Verify", script_content)
            self.assertIn("mandatory Verify", script_content)
            self.assertIn("probe-executor-input-capabilities", script_content)
            self.assertIn("probe-reviewer-input-capabilities", script_content)
            for capability in ("inputMode", "inputTransport", "roleChannel", "schemaEnforced", "outputMode"):
                self.assertIn(capability, script_content)

    def init_project(self, project):
        result = subprocess.run(
            ["sh", str(SCRIPTS / "init.sh"), "init", "--project-root", str(project)],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        self.assertEqual(result.returncode, 0, result.stderr or result.stdout)

    def fake_cli_env(self, bin_dir, *commands):
        for command in commands:
            path = bin_dir / command
            path.write_text(
                "#!/bin/sh\n"
                "if [ \"${1:-}\" = --version ]; then printf '%s 1.2.3\\n' \"$(basename \"$0\")\"; exit 0; fi\n"
                "printf '{\"message\":\"hello\"}\\n'\n"
            )
            path.chmod(0o755)
        env = os.environ.copy()
        env["PATH"] = f"{bin_dir}:/usr/bin:/bin"
        return env

    def run_configure(self, project, action="status", *args, env=None, expected=0):
        result = subprocess.run(
            [
                "sh",
                str(CONFIGURE_SH),
                action,
                "--project-root",
                str(project),
                "--current-cli",
                "codex",
                "--locale",
                "zh-CN",
                *args,
            ],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            env=env,
        )
        self.assertEqual(result.returncode, expected, result.stderr or result.stdout)
        return json.loads(result.stdout)

    def resolve_executor_capabilities(self, project, env, structured=False):
        state = self.run_configure(project, env=env)
        self.assertEqual(state["status"], "agent-action-required")
        self.assertEqual(state["action"]["type"], "probe-executor-input-capabilities")
        args = [
            "--resolution-status", "confirmed",
            "--input-mode", "structured-json" if structured else "text-envelope",
            "--input-transport", "stdin" if structured else "argument",
            "--role-channel", "system" if structured else "prompt",
            "--schema-enforced", "true" if structured else "false",
            "--output-mode", "json",
        ]
        if structured:
            args += ["--usage", "agent --system worker --json-input {task}"]
        return self.run_configure(project, "resolve", *args, env=env)

    def resolve_reviewer_capabilities(self, project, env, structured=False):
        state = self.run_configure(project, env=env)
        self.assertEqual(state["status"], "agent-action-required")
        self.assertEqual(state["action"]["type"], "probe-reviewer-input-capabilities")
        self.assertEqual(state["action"]["subject"], "reviewer")
        args = [
            "--resolution-status", "confirmed",
            "--input-mode", "structured-json" if structured else "text-envelope",
            "--input-transport", "stdin" if structured else "argument",
            "--role-channel", "system" if structured else "prompt",
            "--schema-enforced", "true" if structured else "false",
            "--output-mode", "json",
        ]
        if structured:
            args += ["--usage", "agent --system reviewer --json-input {task}"]
        return self.run_configure(project, "resolve", *args, env=env)

    def test_four_question_flow_is_script_owned_and_single_choice(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as bin_tmp:
            project = Path(tmp)
            self.init_project(project)
            env = self.fake_cli_env(Path(bin_tmp), "codex", "kimi", "cursor-agent")

            state = self.run_configure(project, env=env)
            self.assertEqual(state["question"]["id"], "executor.choice")
            self.assertEqual(state["question"]["kind"], "single-choice")
            self.assertEqual(state["question"]["prompt"], "请选择仅用于重任务协作执行的 Agent CLI：")
            self.assertEqual(
                [option["label"] for option in state["question"]["options"]],
                ["Codex", "Kimi", "Cursor", "自定义"],
            )
            self.assertFalse(any("默认" in option["label"] for option in state["question"]["options"]))

            invalid = self.run_configure(
                project, "answer", "--user-input", "1,2", env=env, expected=1
            )
            self.assertEqual(invalid["reason"], "multiple-not-allowed")
            self.assertEqual(invalid["message"], "每次只能选择一个选项。")
            self.assertEqual(self.run_configure(project, env=env)["question"]["id"], "executor.choice")

            state = self.run_configure(project, "answer", "--user-input", "4", env=env)
            self.assertEqual(state["question"]["id"], "executor.custom-description")
            self.assertEqual(state["question"]["kind"], "free-text")
            self.assertTrue(any("Codex 的 5.3 Spark 模型" in hint for hint in state["question"]["hints"]))

            state = self.run_configure(
                project,
                "answer",
                "--user-input",
                "用你自己的5.3 Spark",
                env=env,
            )
            self.assertEqual(state["status"], "agent-action-required")
            self.assertEqual(state["action"]["type"], "resolve-and-probe-cli")

            state = self.run_configure(
                project,
                "resolve",
                "--resolution-status",
                "confirmed",
                "--executor-id",
                "codex-cli",
                "--label",
                "GPT-5.3-Codex-Spark",
                "--command",
                "codex",
                "--model",
                "gpt-5.3-codex-spark",
                "--usage",
                "codex exec -C {workspace} --model gpt-5.3-codex-spark {prompt}",
                env=env,
            )
            self.assertEqual(state["status"], "agent-action-required")
            self.assertEqual(state["action"]["type"], "probe-executor-input-capabilities")
            state = self.resolve_executor_capabilities(project, env, structured=True)
            self.assertEqual(state["question"]["id"], "reviewer.choice")
            self.assertIn("轻任务按需审查", state["question"]["prompt"])
            labels = [option["label"] for option in state["question"]["options"]]
            self.assertIn("用你自己的5.3 Spark", labels)
            inherited = next(option for option in state["question"]["options"] if option["label"] == "用你自己的5.3 Spark")

            state = self.run_configure(
                project, "answer", "--user-input", str(inherited["displayNumber"]), env=env
            )
            self.assertEqual(state["status"], "agent-action-required")
            self.assertEqual(state["action"]["type"], "probe-reviewer-input-capabilities")
            state = self.resolve_reviewer_capabilities(project, env, structured=True)
            self.assertEqual(state["question"]["id"], "workflow.automation")
            automation_labels = [option["label"] for option in state["question"]["options"]]
            self.assertTrue(all("（" in label and "）" in label for label in automation_labels))
            self.assertIn("Job 执行结论", automation_labels[0])
            self.assertIn("实际 Review", automation_labels[0])
            self.assertTrue(all("重任务" in label for label in automation_labels))
            self.assertIn("推荐", automation_labels[1])
            self.assertIn("Deliver", automation_labels[2])
            state = self.run_configure(project, "answer", "--user-input", "2", env=env)
            self.assertEqual(state["question"]["id"], "workflow.action-preference")
            action_labels = [option["label"] for option in state["question"]["options"]]
            self.assertTrue(all("（" in label and "）" in label for label in action_labels))
            self.assertIn("轻任务仍由主控直接执行", action_labels[0])
            self.assertIn("轻任务极简执行并强制 Verify", action_labels[1])
            self.assertIn("不用 Executor、按需 Review", action_labels[2])
            self.assertTrue(all("Verify" in label for label in action_labels))
            state = self.run_configure(project, "answer", "--user-input", "2", env=env)
            self.assertEqual(state["status"], "complete")
            self.assertEqual(state["mode"], "initialize")
            self.assertEqual(state["completion"]["message"], "🎉 EngiFoundry 初始化完成。")
            self.assertEqual(len(state["completion"]["lines"]), 4)
            self.assertIn("重任务执行 Agent CLI", state["completion"]["lines"][0])
            self.assertIn("轻任务按需", state["completion"]["lines"][1])
            resumed = self.run_configure(project, env=env)
            self.assertEqual(resumed["completion"], state["completion"])

            value = json.loads((project / ".engifoundry" / "executors.json").read_text())
            self.assertEqual(value["executor"]["model"], "gpt-5.3-codex-spark")
            self.assertEqual(value["executor"]["capabilities"]["inputMode"], "structured-json")
            self.assertEqual(value["executor"]["capabilities"]["roleChannel"], "system")
            self.assertEqual(value["reviewer"]["originalDescription"], "用你自己的5.3 Spark")
            self.assertEqual(value["reviewer"]["capabilities"]["inputMode"], "structured-json")
            self.assertEqual(value["reviewer"]["capabilities"]["roleChannel"], "system")
            self.assertEqual(value["gate"]["executorUnavailable"]["action"], "ask-user")
            self.assertTrue((project / ".engifoundry" / "contracts" / "executors.schema.json").is_file())
            initialization = json.loads((project / ".engifoundry" / "initialization.json").read_text())
            self.assertEqual(initialization["status"], "complete")
            self.assertEqual(initialization["completedSteps"], [
                "executor", "reviewer", "automation", "action-preference"
            ])

    def test_unconfirmed_custom_cli_returns_to_parent_question(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as bin_tmp:
            project = Path(tmp)
            self.init_project(project)
            env = self.fake_cli_env(Path(bin_tmp), "codex")
            state = self.run_configure(project, env=env)
            custom = state["question"]["options"][-1]["displayNumber"]
            self.run_configure(project, "answer", "--user-input", str(custom), env=env)
            self.run_configure(project, "answer", "--user-input", "不存在的 CLI", env=env)
            state = self.run_configure(
                project,
                "resolve",
                "--resolution-status",
                "unconfirmed",
                "--reason",
                "command-unavailable",
                env=env,
            )
            self.assertEqual(state["question"]["id"], "executor.choice")
            self.assertEqual(state["notice"]["level"], "warning")
            self.assertIn("无法确认可用", state["notice"]["message"])

    def test_unconfirmed_input_capabilities_use_text_fallback_without_user_question(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as bin_tmp:
            project = Path(tmp)
            self.init_project(project)
            env = self.fake_cli_env(Path(bin_tmp), "codex")
            self.run_configure(project, env=env)
            state = self.run_configure(project, "answer", "--user-input", "1", env=env)
            self.assertEqual(state["action"]["type"], "probe-executor-input-capabilities")
            state = self.run_configure(
                project,
                "resolve",
                "--resolution-status",
                "unconfirmed",
                "--reason",
                "native-structured-input-not-confirmed",
                env=env,
            )
            self.assertEqual(state["question"]["id"], "reviewer.choice")
            state = self.run_configure(project, "answer", "--user-input", "1", env=env)
            self.assertEqual(state["action"]["type"], "probe-reviewer-input-capabilities")
            state = self.run_configure(
                project,
                "resolve",
                "--resolution-status",
                "unconfirmed",
                "--reason",
                "native-structured-input-not-confirmed",
                env=env,
            )
            self.assertEqual(state["question"]["id"], "workflow.automation")

    def test_inherited_reviewer_unconfirmed_probe_restores_verified_text_usage(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as bin_tmp:
            project = Path(tmp)
            self.init_project(project)
            env = self.fake_cli_env(Path(bin_tmp), "codex")
            state = self.run_configure(project, env=env)
            custom = state["question"]["options"][-1]["displayNumber"]
            self.run_configure(project, "answer", "--user-input", str(custom), env=env)
            self.run_configure(project, "answer", "--user-input", "自定义 Codex", env=env)
            self.run_configure(
                project, "resolve",
                "--resolution-status", "confirmed",
                "--executor-id", "codex-cli",
                "--label", "Custom Codex",
                "--command", "codex",
                "--usage", "codex exec -C {workspace} {prompt}",
                env=env,
            )
            self.resolve_executor_capabilities(project, env, structured=True)
            state = self.run_configure(project, env=env)
            inherited = next(
                option for option in state["question"]["options"]
                if option["label"] == "自定义 Codex"
            )
            self.run_configure(
                project, "answer", "--user-input", str(inherited["displayNumber"]), env=env
            )
            self.run_configure(
                project, "resolve", "--resolution-status", "unconfirmed",
                "--reason", "native-structured-input-not-confirmed", env=env,
            )
            self.run_configure(project, "answer", "--user-input", "2", env=env)
            self.run_configure(project, "answer", "--user-input", "2", env=env)
            value = json.loads((project / ".engifoundry" / "executors.json").read_text())
            self.assertEqual(value["reviewer"]["capabilities"]["inputMode"], "text-envelope")
            self.assertIn("{prompt}", value["reviewer"]["usage"])
            self.assertNotIn("{task}", value["reviewer"]["usage"])

    def test_modify_restarts_same_flow_and_overwrites_only_after_completion(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as bin_tmp:
            project = Path(tmp)
            self.init_project(project)
            env = self.fake_cli_env(Path(bin_tmp), "codex", "kimi")

            # Complete an initial configuration with Codex for both roles.
            self.run_configure(project, env=env)
            self.run_configure(project, "answer", "--user-input", "1", env=env)
            self.resolve_executor_capabilities(project, env)
            self.run_configure(project, "answer", "--user-input", "1", env=env)
            self.resolve_reviewer_capabilities(project, env)
            self.run_configure(project, "answer", "--user-input", "2", env=env)
            self.run_configure(project, "answer", "--user-input", "2", env=env)
            original = (project / ".engifoundry" / "executors.json").read_text()
            initialization_before = (project / ".engifoundry" / "initialization.json").read_text()

            state = self.run_configure(project, "status", "--init-modify", env=env)
            self.assertEqual(state["mode"], "modify")
            self.assertEqual(state["question"]["id"], "executor.choice")
            self.assertIn("当前配置", state["question"]["context"])
            self.assertEqual((project / ".engifoundry" / "executors.json").read_text(), original)

            self.run_configure(project, "answer", "--user-input", "2", env=env)
            self.resolve_executor_capabilities(project, env)
            self.run_configure(project, "answer", "--user-input", "1", env=env)
            self.resolve_reviewer_capabilities(project, env)
            self.run_configure(project, "answer", "--user-input", "3", env=env)
            state = self.run_configure(project, "answer", "--user-input", "1", env=env)
            self.assertEqual(state["status"], "complete")
            self.assertEqual(state["mode"], "modify")
            self.assertEqual(state["completion"]["message"], "EngiFoundry 配置修改完成。")
            value = json.loads((project / ".engifoundry" / "executors.json").read_text())
            self.assertEqual(value["executor"]["executorId"], "kimi-cli")
            self.assertEqual((project / ".engifoundry" / "initialization.json").read_text(), initialization_before)

    def test_custom_text_has_structural_validation(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as bin_tmp:
            project = Path(tmp)
            self.init_project(project)
            env = self.fake_cli_env(Path(bin_tmp), "codex")
            state = self.run_configure(project, env=env)
            custom = state["question"]["options"][-1]["displayNumber"]
            self.run_configure(project, "answer", "--user-input", str(custom), env=env)
            invalid = self.run_configure(
                project, "answer", "--user-input", "   ", env=env, expected=1
            )
            self.assertEqual(invalid["reason"], "empty-custom-description")
            self.assertEqual(invalid["message"], "请描述你希望使用的 CLI 或模型。")

    def test_hidden_probe_still_supports_pinned_models(self):
        with tempfile.TemporaryDirectory() as bin_tmp:
            bin_dir = Path(bin_tmp)
            env = self.fake_cli_env(bin_dir, "codex")
            arguments = bin_dir / "arguments"
            codex = bin_dir / "codex"
            codex.write_text(
                '#!/bin/sh\nif [ "${1:-}" = --version ]; then echo codex 1; exit 0; fi\n'
                'printf "%s\\n" "$*" > "$PROBE_ARGUMENTS"\nprintf \'{"message":"hello"}\\n\'\n'
            )
            codex.chmod(0o755)
            env["PROBE_ARGUMENTS"] = str(arguments)
            result = subprocess.run(
                [
                    "sh", str(SCRIPTS / "executor-probe.sh"),
                    "--executor", "codex-cli", "--command", "codex",
                    "--model", "gpt-5.3-codex-spark",
                ],
                text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env,
            )
            self.assertEqual(result.returncode, 0, result.stderr or result.stdout)
            self.assertEqual(json.loads(result.stdout)["modelMode"], "pinned")
            self.assertIn("--model gpt-5.3-codex-spark", arguments.read_text())

    @unittest.skipUnless(shutil.which("pwsh"), "PowerShell Core is not installed")
    def test_powershell_configurator_exists_and_returns_same_protocol(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            self.init_project(project)
            result = subprocess.run(
                [
                    "pwsh", "-NoProfile", "-File", str(CONFIGURE_PS1),
                    "-Action", "status", "-ProjectRoot", str(project),
                    "-CurrentCli", "codex", "-Locale", "zh-CN",
                ],
                text=True, encoding="utf-8",
                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            )
            self.assertEqual(result.returncode, 0, result.stderr or result.stdout)
            value = json.loads(result.stdout)
            self.assertEqual(value["question"]["kind"], "single-choice")

    def test_windows_configurator_is_windows_powershell_compatible(self):
        raw = CONFIGURE_PS1.read_bytes()
        content = raw.decode("utf-8-sig")
        self.assertTrue(raw.startswith(b"\xef\xbb\xbf"))
        self.assertIn("[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)", content)
        self.assertNotIn("ConvertFrom-Json -AsHashtable", content)
        self.assertIn("function ConvertTo-OrderedMap", content)
        self.assertIn("(Get-Process -Id $PID).Path", content)


if __name__ == "__main__":
    unittest.main()
