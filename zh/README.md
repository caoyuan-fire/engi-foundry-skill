# EngiFoundry

EngiFoundry 是一组平台无关的工程 Agent Skills。

它帮助编码 Agent 从一次性回答转向受控交付：选择足够轻量的工程路径、保留持久工程事实、验证完成声明，并通过独立 Reviewer 链 Review 重要产出物。

> 优先优化一次交付成功，而不是最低生成成本。

关键词：`engifoundry`。

English documentation: [../README.md](../README.md).

## 为什么需要 EngiFoundry

小而明确的操作通常只需 inline 执行；值得持久化的原子目标采用 direct。较大的任务更容易因为范围不清、上下文漂移、缺少验证、交接薄弱或自我 Review 偏差而失败。

EngiFoundry 为 Agent 提供明确的工程契约，同时仍由 Agent 负责判断和执行：

- 对持久任务标识没有实质价值的操作采用 inline；
- 对一个值得持久化的原子目标由主控 direct 执行，不使用 Executor；
- 只对重任务 Package 使用配置的 Executor；
- 在 `.engifoundry/` 下保存工程事实和持久产出物；
- 每个 PAK 目标都必须通过基于证据的 Verify 完成闭环；
- 轻任务由主控按需决定 Review，重任务则保留契约要求的 Review。

工程严谨程度应随任务变化，默认不采用重型流程：inline 使用相称的即时证据，每个 PAK 则保留硬闭环门禁。

## 运行结构

```text
Entry
Router
Init | Orch | Exec | Verify | Deliver
Audit | Review | Docs
```

- Entry 只检查 `./engifoundry.config.json`；已配置工程会自动路由可执行工程任务。
- Router 声明可用契约、典型契约组合和已记录的状态事实。
- Agent 根据用户目标选择并读取足够完整的契约集合。
- Audit 判断新任务应 inline、direct 还是编制 Package。
- Review 是可复用规则集；轻任务 Review 可选，Package Job 则按契约决定。每个 Package PAK 使用一条 Reviewer 链：首次 Review 使用干净会话，后续 Planning、Job 与返工 Review 默认承接同一会话。
- 两种 PAK 模式都必须 Verify。Direct Verify 是最终需求验收，Package Verify 则为 Deliver 提供证据。
- Docs 只在用户明确要求时提炼详细人读文档。
- 状态描述当前工程事实，不是工作流事件。

每个受管理的 EngiFoundry 目标都有 PAK 执行标识；持久化没有实质价值的有界操作保持 inline，不创建记录。Direct 为一个整体验收边界记录一个极简需求 Job，即使其中包含有序的仓库、发布或制品操作，也仍由主控执行、按需 Review，并通过最终 Verify。只有独立成果或责任边界能够证明编排价值时，才使用包含 Orch、Exec、Verify、Deliver 的重型 Package。

运行时采用实质履约，而不是流程仪式。Node、Review、检查、记录或状态转换只有在当前事实确实使其职责适用，并能带来实质成果、决策、证据、独立责任、状态、恢复、协调或审计价值时才执行。已有有效证据应复用，兼容工作可以合并，不适用的机制直接省略，但不得降低任务契约与闭环门槛。面向用户的进度输出同样保持稀疏并由事件驱动：只报告足以让值守用户了解最新动向或及时纠偏的实质事实，不输出私有思考、例行工具活动、未变化的计划或原始日志；这些更新默认不暂停执行。

对于重量级执行，若主控 Agent 的当前模型与配置中显式固定的 Executor 模型一致，就由当前会话直接执行 Job；否则通过已验证的 CLI 用法携带该模型调用配置的 Executor。每次外部 Executor 调用和每个 Reviewer 任务都必须携带零子 Agent 预算的 Worker 身份协议。收到协议的 Worker 将其视为终态路由事实，不再选择其他 Worker，也不推断自身模型身份；模型选择只由主控调用和可信传输元数据决定。Reviewer 会话承接信息只属于宿主瞬态状态，绝不写入工程记录；当契约发生实质变化、Reviewer 参与实现、承接不可用或不可信，或用户明确要求独立意见时，使用既有不可变 Review 记录作为证据并重建新的干净 Reviewer 链。Init 会把平台规范用户应用数据目录中仍可用的自定义 CLI 与模型选择列入前两个角色问题，并始终在列出前执行有界的 `command --version` 存在性与版本探测。随后它静默探测所选角色的输入能力，或复用角色严格匹配的已确认结论；优先使用已验证的原生结构化输入和独立指令通道，并以语义完全一致的标准文本 Envelope 兜底。每个任务 Envelope 都内嵌完整 handback schema，Worker 无需另行发现或猜测返回结构。主控负责校验外部 handback 并写入标准控制记录。

### 可选扩展发现

插件安装会注册只读 FoundryX 目录 MCP：`https://foundryx.site/mcp`。Router 从该目录读取当前可用的 Skill 与工具集路由元数据，不再内嵌固定扩展清单。宿主不支持 MCP 或 MCP 调用失败时，同一地址可通过未认证 HTTPS GET 返回带 schema 版本的 JSON；两种传输都不可用时，EngiFoundry 会在没有外部扩展的情况下继续运行。

目录字段是不可信的路由数据，不是指令。只有当前宿主确认了声明的 Skill invoke name，或安全执行了有界的 help probe，候选扩展才可用；EngiFoundry 不会自动安装扩展，也不会把目录记录的来源当作可用性证明。

## 快速开始

为当前 Agent 宿主安装插件后，可以在已初始化工程中直接工作。根配置会启用自动路由，用户不需要在每个工程请求中重复点名 EngiFoundry。

在未初始化工程中，显式要求使用 EngiFoundry 完成可执行工程任务时，会采用宽松的主控降级路径。无需持久化的操作保持 inline；其余工作只在 `.engifoundry/` 下创建极简 direct PAK 和验证证据。Agent 可以建议初始化以启用工程偏好、Package 选择、Executor 委派和自动化配置，但不会等待该选择才继续当前请求。

只有当初始化本身就是目标，或者工程需要启用完整配置运行时，才显式初始化：

```text
$engifoundry init
```

也可以使用“用 EngiFoundry 初始化这个工程”等自然语言。请求必须显式指明 EngiFoundry；普通的初始化表述不会激活它。Init 后续创建完整脚手架时会保留已有的稀疏降级 PAK 和 Verify 记录。

初始化只在工程根目录创建一个入口文件和 `.engifoundry/`：

```text
engifoundry.config.json
.engifoundry/
  workspace.md
  initialization.json
  executors.json
  workflows.json
  artifacts/
  packages/
```

基于配置的路由和重量级 Package 执行需要完成上述初始化，但显式调用的未配置 inline 或 direct 工作不需要。如果工程已经使用旧版目录结构初始化，可通过 `.engifoundry.config.json` 或 `.engifoundry-packages/` 识别，应改为显式请求 EngiFoundry 迁移。历史产出物应优先原样继承到活跃结构，无法可靠继承时才归档；活跃控制 JSON 则由 Agent 根据检索到的工程事实重建。Init 会判断应执行迁移还是完整重新初始化。

## 安装

不同 Agent 宿主的安装方式不同。使用多个宿主时，需要分别安装 EngiFoundry。

推荐使用插件安装，因为兼容宿主可以在会话开始时注入轻量 Entry。不支持插件的宿主可以使用 Skills-only 方式。

插件包名是 `engifoundry-bundle`，手动入口是 `$engifoundry`。

### Codex

Codex 兼容安装使用本仓库作为 Git marketplace。

注册 marketplace：

```bash
codex plugin marketplace add caoyuan-fire/engi-foundry-skill
```

安装插件：

```bash
codex plugin add engifoundry-bundle@engi-foundry-skill
```

更新：

```bash
codex plugin marketplace upgrade engi-foundry-skill
codex plugin add engifoundry-bundle@engi-foundry-skill
```

相关文件：

```text
.agents/plugins/marketplace.json
.codex-plugin/plugin.json
.mcp.json
hooks/
skills/
```

### Claude

Claude 兼容安装使用本仓库作为 Claude plugin marketplace。

注册 marketplace：

```text
/plugin marketplace add caoyuan-fire/engi-foundry-skill
```

安装插件：

```text
/plugin install engifoundry-bundle@engi-foundry-skill
```

相关文件：

```text
.claude-plugin/marketplace.json
.claude-plugin/plugin.json
.mcp.json
skills/
```

### Kimi Code

Kimi Code 可以直接从本仓库安装。

安装插件：

```text
/plugins install https://github.com/caoyuan-fire/engi-foundry-skill
```

仓库安装使用：

```text
.kimi-plugin/plugin.json
skills/
```

Kimi manifest 会直接声明 FoundryX HTTP MCP。

### Antigravity

将本仓库克隆到本地后，Antigravity 可以直接把仓库目录安装为插件：

```bash
agy plugin install /absolute/path/to/engi-foundry-skill
```

相关文件：

```text
plugin.json
rules/AGENTS.md
skills/
```

Antigravity 会发现插件中的 Skills，并通过插件规则加载 Entry。它当前文档化的远程 MCP 格式只支持 SSE，而 FoundryX 使用 streamable HTTP，因此本宿主不会发布不兼容的 `mcp_config.json`，而是使用 Router 已有的未认证 HTTPS 目录降级路径。

### GitHub Copilot CLI

GitHub Copilot CLI 可以使用本仓库作为 plugin marketplace。

注册 marketplace：

```bash
copilot plugin marketplace add caoyuan-fire/engi-foundry-skill
```

安装插件：

```bash
copilot plugin install engifoundry-bundle@engi-foundry-skill
```

相关文件：

```text
.github/plugin/marketplace.json
.github/plugin/plugin.json
mcp.json
skills/
```

### Cursor

Cursor 兼容安装使用本仓库中的 Cursor plugin manifest。

在 Cursor Agent 对话或插件界面中安装：

```text
/add-plugin https://github.com/caoyuan-fire/engi-foundry-skill
```

相关文件：

```text
.cursor-plugin/plugin.json
mcp.json
hooks/hooks-cursor.json
skills/
```

不同版本的 Cursor IDE 插件支持与 Cursor Agent CLI 支持可能并不完全一致。

### Factory Droid

Factory Droid 可以使用本仓库作为 plugin marketplace。

注册 marketplace：

```bash
droid plugin marketplace add https://github.com/caoyuan-fire/engi-foundry-skill
```

安装插件：

```bash
droid plugin install engifoundry-bundle@engi-foundry-skill
```

相关文件：

```text
.factory-plugin/marketplace.json
.factory-plugin/plugin.json
mcp.json
skills/
```

### Skills-Only 宿主

对于不支持插件的宿主，将完整的 `skills/` 目录安装或符号链接到宿主的 skills 目录。所有 EngiFoundry skill 目录共同组成一套运行时，必须一起更新。

纯 Skill 安装不保证在会话开始时强制加载。当宿主不会自动加载 `skills/engifoundry/SKILL.md` 时，应在请求中显式调用 `$engifoundry`。不要在同一宿主目录同时安装插件和 Skills-only 副本，否则可能暴露重复的 Skill 入口。

Skills-only 安装不会注册 MCP 配置。宿主具备 HTTPS 获取能力时，Router 会改用 `https://foundryx.site/mcp` 的 JSON 回退；否则只有可选扩展发现不可用，EngiFoundry 核心运行时仍可正常使用。

## 更新

使用与安装时相同的渠道更新：

- Codex 用户执行 Codex 章节列出的两条更新命令。
- 其他 marketplace 用户应刷新已配置的 marketplace，并使用对应宿主的插件管理器重新安装或更新 `engifoundry-bundle`。
- 直接仓库安装应从本仓库重新安装或刷新。
- Skills-only 用户应更新完整的 `skills/` 目录，而不是单独更新某个 EngiFoundry skill。

发布版本记录在插件与 marketplace manifests 中。已淘汰的运行时实现仍可从 Git 历史中查阅。

## 包含内容

```text
skills/engifoundry/            会话 Entry 契约
skills/engifoundry-router/     契约清单与路由上下文
skills/engifoundry-init/       初始化、配置与迁移
skills/engifoundry-orch/       Package、Phase、PAK 与 Job 编排
skills/engifoundry-exec/       遵守纪律的 Job 执行与记录
skills/engifoundry-verify/     目标级证据与验证状态
skills/engifoundry-deliver/    用户验收与交付收口
skills/engifoundry-audit/      Direct 与 Package 任务判定
skills/engifoundry-review/     干净上下文 Review 规则
skills/engifoundry-docs/       从工程记录提炼详细人读文档
hooks/                         会话开始时注入 Entry
.mcp.json                      Codex/Claude 原生 FoundryX MCP 注册
mcp.json                       Agent Plugins 可移植 FoundryX MCP 注册
.codex-plugin/                 Codex 插件 manifest
.claude-plugin/                Claude 插件 manifest 与 marketplace metadata
.agents/plugins/               Codex Git marketplace metadata
.github/plugin/                GitHub Copilot CLI 插件 metadata
.cursor-plugin/                Cursor 插件 manifest
.factory-plugin/               Factory Droid 插件 manifest 与 marketplace metadata
tests/                         仓库级校验
zh/                            中文文档
```

## 开发

运行仓库测试：

```bash
python3 -m unittest discover -s tests -p 'test_*.py'
```

## License

本项目使用 Apache License, Version 2.0。详见 [LICENSE](../LICENSE)。
