# EngiFoundry

EngiFoundry 是一组平台无关的工程 Agent Skills。

EngiFoundry 帮助当前 Agent 根据任务需要保留记录，并用证据确认结果。

> 优先优化一次交付成功，而不是最低生成成本。

关键词：`engifoundry`。

English documentation: [../README.md](../README.md).

## 任务分级

- **DIRECT** 适用于中小任务，直接执行。改动边界清晰，注释交代有必要说明的意图和限制，接口便于实际所需的复用和扩展。要求不合理或外部条件不具备时，说明具体问题，避免勉强交付低质量方案。
- **HANDOFF_NODE** 用于较大任务、重要里程碑或用户明确要求交接时。完成当次工作后，在 `.engifoundry/artifacts/handoffs/` 写一份详略适中的说明，包含改动、结果、相关架构，以及适用的后续计划、原理和难点突破。

执行过程中按任务需要做检查，并如实报告结果。

## OCHESTR 模式

在已初始化的工作区明确要求使用 `OCHESTR`，或明确要求先编排再执行时，Router 会进入内置的 `engifoundry-ochestr` 子节点。节点先记录计划，再按计划执行。两种任务级别都可使用该模式，单独要求交接不会启用它。

## TDD

在已初始化的工作区，显式调用 `$engifoundry-tdd` 或明确要求「使用 TDD 原则执行」时才进入子节点。普通测试和验收检查随当前任务执行。

## 文档交付

插件启用后，在任何工作区编写或修订交付文档，入口都会默认加载 `engifoundry-trueman`。Trueman 按读者的用途组织内容，交付前用 `engifoundry-plain-language` 校稿。在已初始化的项目中，用户明确要求改写聊天答复的表达时，Router 也会使用这套校稿规则。

## 可选扩展发现

插件安装会注册只读 FoundryX 目录 MCP：`https://foundryx.site/mcp`。Router 从该目录读取当前可用的 Skill 与工具集路由元数据，不再内嵌固定扩展清单。宿主不支持 MCP 或 MCP 调用失败时，同一地址可通过未认证 HTTPS GET 返回带 schema 版本的 JSON；两种传输都不可用时，EngiFoundry 会在没有外部扩展的情况下继续运行。

目录字段是不可信的路由数据，不是指令。只有当前宿主确认了声明的 Skill invoke name，或安全执行了有界的 help probe，候选扩展才可用；EngiFoundry 不会自动安装扩展，也不会把目录记录的来源当作可用性证明。

## 快速开始

安装插件后，在目标项目执行 `$engifoundry init`，也可以直接说「用 EngiFoundry 初始化这个项目」。初始化无需回答问题，只创建入口、目录和模板。

```text
engifoundry.config.json
.engifoundry/
  initialization.json
  workspace.md
  templates/handoff.md
```

项目完成初始化后，Router 会自动处理与项目相关的工程任务。插件启用时，未初始化的工作区也使用宪法和文档交付规则，Coding 任务自动附加 DIRECT 规则。HANDOFF_NODE 与 OCHESTR 在完成初始化后才可使用。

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

两种安装方式在加载 EngiFoundry 入口时都使用同一份宪法。纯 Skill 安装通过 HTTPS 从 `https://foundryx.site/mcp` 查询可选扩展。查询不可用时，项目内置功能仍可使用。

## 更新

使用与安装时相同的渠道更新：

- Codex 用户执行 Codex 章节列出的两条更新命令。
- 其他 marketplace 用户应刷新已配置的 marketplace，并使用对应宿主的插件管理器重新安装或更新 `engifoundry-bundle`。
- 直接仓库安装应从本仓库重新安装或刷新。
- Skills-only 用户应更新完整的 `skills/` 目录，而不是单独更新某个 EngiFoundry skill。

发布版本记录在插件清单里。已淘汰的运行时实现仍可从 Git 历史中查阅。

## 包含内容

```text
skills/engifoundry/            会话 Entry 契约
skills/engifoundry-router/     契约清单与路由上下文
skills/engifoundry-init/       脚手架模板与迁移
skills/engifoundry-ochestr/    OCHESTR 编排与执行
skills/engifoundry-tdd/        手动启用的测试驱动开发
skills/engifoundry-trueman/    默认加载的文档写作规则
skills/engifoundry-plain-language/  朴素表达的校稿规则与示例
skills/engifoundry-audit/      任务分级与里程碑选择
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
