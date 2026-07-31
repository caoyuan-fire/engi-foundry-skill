#!/bin/sh

set -eu

usage() {
  echo "Usage: configure.sh status|answer|resolve|cancel --project-root PATH --current-cli ID [--locale LOCALE] [--init-modify] [--user-input TEXT] [resolution fields]" >&2
}

action="${1:-}"
if [ "$#" -gt 0 ]; then shift; fi
project_root=""
current_cli=""
locale="en"
init_modify=false
user_input=""
resolution_status=""
executor_id=""
resolved_label=""
resolved_command=""
resolved_model=""
resolved_usage=""
resolution_reason=""
input_mode=""
input_transport=""
role_channel=""
schema_enforced=""
output_mode=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --project-root) [ "$#" -ge 2 ] || { usage; exit 2; }; project_root="$2"; shift 2 ;;
    --current-cli) [ "$#" -ge 2 ] || { usage; exit 2; }; current_cli="$2"; shift 2 ;;
    --locale) [ "$#" -ge 2 ] || { usage; exit 2; }; locale="$2"; shift 2 ;;
    --init-modify) init_modify=true; shift ;;
    --user-input) [ "$#" -ge 2 ] || { usage; exit 2; }; user_input="$2"; shift 2 ;;
    --resolution-status) [ "$#" -ge 2 ] || { usage; exit 2; }; resolution_status="$2"; shift 2 ;;
    --executor-id) [ "$#" -ge 2 ] || { usage; exit 2; }; executor_id="$2"; shift 2 ;;
    --label) [ "$#" -ge 2 ] || { usage; exit 2; }; resolved_label="$2"; shift 2 ;;
    --command) [ "$#" -ge 2 ] || { usage; exit 2; }; resolved_command="$2"; shift 2 ;;
    --model) [ "$#" -ge 2 ] || { usage; exit 2; }; resolved_model="$2"; shift 2 ;;
    --usage) [ "$#" -ge 2 ] || { usage; exit 2; }; resolved_usage="$2"; shift 2 ;;
    --reason) [ "$#" -ge 2 ] || { usage; exit 2; }; resolution_reason="$2"; shift 2 ;;
    --input-mode) [ "$#" -ge 2 ] || { usage; exit 2; }; input_mode="$2"; shift 2 ;;
    --input-transport) [ "$#" -ge 2 ] || { usage; exit 2; }; input_transport="$2"; shift 2 ;;
    --role-channel) [ "$#" -ge 2 ] || { usage; exit 2; }; role_channel="$2"; shift 2 ;;
    --schema-enforced) [ "$#" -ge 2 ] || { usage; exit 2; }; schema_enforced="$2"; shift 2 ;;
    --output-mode) [ "$#" -ge 2 ] || { usage; exit 2; }; output_mode="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; exit 2 ;;
  esac
done

case "$action" in status|answer|resolve|cancel) ;; *) usage; exit 2 ;; esac
[ -n "$project_root" ] && [ -d "$project_root" ] || { printf '%s\n' '{"status":"error","reason":"invalid-project-root"}'; exit 2; }
[ -n "$current_cli" ] || { printf '%s\n' '{"status":"error","reason":"missing-current-cli"}'; exit 2; }

project_root="$(cd "$project_root" && pwd -P)"
data_root="$project_root/.engifoundry"
[ -d "$data_root" ] || { printf '%s\n' '{"status":"error","reason":"missing-engifoundry-scaffold"}'; exit 2; }
state_root="$data_root/cache/configurator"
options_root="$state_root/options"
script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
verifier="$script_dir/verify.sh"
probe_cache="$script_dir/probe-cache.sh"
selection_catalog="$script_dir/selection-catalog.sh"

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/	/\\t/g' -e 's//\\r/g'
}

invalid_message() {
  case "$1" in
    empty-input) zh_message="请输入一个选项编号。"; en_message="Enter one option number." ;;
    invalid-format) zh_message="请输入有效的数字选项。"; en_message="Enter a valid numeric option." ;;
    multiple-not-allowed) zh_message="每次只能选择一个选项。"; en_message="Choose only one option at a time." ;;
    duplicate-option) zh_message="不能重复选择同一个选项。"; en_message="Do not repeat an option." ;;
    unknown-option) zh_message="该选项不存在，请重新选择。"; en_message="That option is not available. Choose again." ;;
    empty-custom-description) zh_message="请描述你希望使用的 CLI 或模型。"; en_message="Describe the CLI or model you want to use." ;;
    invalid-custom-description) zh_message="自定义描述格式无效，请使用普通文本重新描述。"; en_message="The custom description is invalid. Describe it again using plain text." ;;
    *) zh_message="当前输入无效，请重新回答。"; en_message="The current input is invalid. Answer again." ;;
  esac
  if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then printf '%s' "$zh_message"; else printf '%s' "$en_message"; fi
}

emit_invalid() {
  invalid_reason="$1"
  printf '{"status":"invalid","reason":"%s","message":"%s"}\n' \
    "$(json_escape "$invalid_reason")" "$(json_escape "$(invalid_message "$invalid_reason")")"
}

write_value() {
  key="$1"
  value="$2"
  temporary="$state_root/$key.tmp.$$"
  printf '%s' "$value" > "$temporary"
  mv "$temporary" "$state_root/$key"
}

read_value() {
  key="$1"
  if [ -f "$state_root/$key" ]; then cat "$state_root/$key"; fi
}

increment_revision() {
  revision="$(read_value revision)"
  revision="${revision:-0}"
  write_value revision "$((revision + 1))"
}

initialize_state() {
  mode="$1"
  mkdir -p "$state_root"
  write_value mode "$mode"
  write_value phase "executor-choice"
  write_value revision "1"
  write_value current-cli "$current_cli"
  if [ "$mode" = modify ]; then
    cp "$data_root/executors.json" "$state_root/baseline-executors.json"
    cp "$data_root/workflows.json" "$state_root/baseline-workflows.json"
  fi
}

if [ "$init_modify" = true ]; then
  [ "$action" = status ] || { printf '%s\n' '{"status":"error","reason":"init-modify-requires-status"}'; exit 2; }
  if [ -e "$state_root" ]; then
    find "$state_root" -depth -mindepth 1 -delete
  fi
  mkdir -p "$state_root"
  initialize_state modify
elif [ ! -s "$state_root/phase" ]; then
  initialize_state initialize
fi

mode="$(read_value mode)"
phase="$(read_value phase)"

known_id() {
  case "$1" in
    codex|codex-cli) printf '%s' codex-cli ;;
    claude|claude-cli) printf '%s' claude-cli ;;
    gemini|gemini-cli) printf '%s' gemini-cli ;;
    kimi|kimi-cli) printf '%s' kimi-cli ;;
    cursor|cursor-agent|cursor-cli) printf '%s' cursor-cli ;;
    *) printf '%s' "" ;;
  esac
}

known_command() {
  case "$1" in
    codex-cli) printf '%s' codex ;;
    claude-cli) printf '%s' claude ;;
    gemini-cli) printf '%s' gemini ;;
    kimi-cli) printf '%s' kimi ;;
    cursor-cli) printf '%s' cursor-agent ;;
  esac
}

known_label() {
  case "$1" in
    codex-cli) printf '%s' Codex ;;
    claude-cli) printf '%s' "Claude Code" ;;
    gemini-cli) printf '%s' "Gemini CLI" ;;
    kimi-cli) printf '%s' Kimi ;;
    cursor-cli) printf '%s' Cursor ;;
  esac
}

known_usage() {
  case "$1" in
    codex-cli) printf '%s' 'codex exec --ephemeral --json --color never -C {workspace} {prompt}' ;;
    claude-cli) printf '%s' 'claude --print --output-format json {prompt}' ;;
    gemini-cli) printf '%s' 'gemini --prompt {prompt} --output-format json' ;;
    kimi-cli) printf '%s' 'kimi --prompt {prompt} --output-format stream-json' ;;
    cursor-cli) printf '%s' 'cursor-agent --print {prompt}' ;;
  esac
}

run_version() {
  command_name="$1"
  output_file="$state_root/version-output.$$"
  : > "$output_file"
  set +e
  if command -v timeout >/dev/null 2>&1; then
    timeout 5 "$command_name" --version </dev/null >"$output_file" 2>&1
  elif command -v gtimeout >/dev/null 2>&1; then
    gtimeout 5 "$command_name" --version </dev/null >"$output_file" 2>&1
  elif command -v perl >/dev/null 2>&1; then
    perl -e 'alarm shift; exec @ARGV' 5 "$command_name" --version </dev/null >"$output_file" 2>&1
  else
    "$command_name" --version </dev/null >"$output_file" 2>&1
  fi
  command_status=$?
  set -e
  if [ "$command_status" -ne 0 ]; then
    unlink "$output_file" 2>/dev/null || true
    return 1
  fi
  version_line="$(sed -n '1p' "$output_file" | tr '\t\r' '  ' | cut -c1-120)"
  unlink "$output_file" 2>/dev/null || true
  [ -n "$version_line" ] || version_line="available"
  printf '%s' "$version_line"
}

resolve_command_path() {
  command_name="$1"
  resolved="$(command -v "$command_name" 2>/dev/null || true)"
  case "$resolved" in /*) ;; *) return 1 ;; esac
  [ -f "$resolved" ] && [ -x "$resolved" ] || return 1
  if command -v realpath >/dev/null 2>&1; then
    realpath "$resolved"
  elif command -v readlink >/dev/null 2>&1 && readlink -f "$resolved" >/dev/null 2>&1; then
    readlink -f "$resolved"
  else
    resolved_directory="$(CDPATH= cd -- "$(dirname -- "$resolved")" && pwd -P)"
    printf '%s/%s' "$resolved_directory" "$(basename -- "$resolved")"
  fi
}

baseline_role_field() {
  role="$1"; key="$2"
  awk -v role="$role" -v key="$key" '
    $0 ~ "^[[:space:]]*\"" role "\"[[:space:]]*:[[:space:]]*\\{" { in_role = 1; next }
    in_role && $0 ~ "^  }[,]?[[:space:]]*$" { exit }
    in_role {
      line = $0
      prefix = "^[[:space:]]*\"" key "\"[[:space:]]*:[[:space:]]*\""
      if (line ~ prefix) {
        sub(prefix, "", line)
        sub("\"[,]?[[:space:]]*$", "", line)
        print line
        exit
      }
    }
  ' "$state_root/baseline-executors.json"
}

seed_baseline_selections() {
  marker="$state_root/baseline-selections-imported"
  [ "$mode" = modify ] && [ ! -e "$marker" ] || return 0
  : > "$marker"
  [ -f "$state_root/baseline-executors.json" ] || return 0
  for baseline_role in executor reviewer; do
    baseline_id="$(baseline_role_field "$baseline_role" executorId)"
    baseline_label="$(baseline_role_field "$baseline_role" label)"
    baseline_command="$(baseline_role_field "$baseline_role" command)"
    baseline_model="$(baseline_role_field "$baseline_role" model)"
    baseline_usage="$(baseline_role_field "$baseline_role" usage)"
    baseline_original="$(baseline_role_field "$baseline_role" originalDescription)"
    [ -n "$baseline_id" ] && [ -n "$baseline_label" ] && [ -n "$baseline_command" ] || continue
    printf '%s' "$baseline_usage" | grep -Fq '{prompt}' || continue
    # The portable reader deliberately refuses JSON escapes instead of guessing
    # how a legacy user-edited value should be reconstructed.
    case "$baseline_id$baseline_label$baseline_command$baseline_model$baseline_usage$baseline_original" in *\\*) continue ;; esac
    baseline_known_id="$(known_id "$baseline_id")"
    if [ -n "$baseline_known_id" ] && [ -z "$baseline_model" ] && [ -z "$baseline_original" ] && \
       [ "$baseline_command" = "$(known_command "$baseline_known_id")" ] && \
       [ "$baseline_usage" = "$(known_usage "$baseline_known_id")" ]; then
      continue
    fi
    if baseline_path="$(resolve_command_path "$baseline_command")" && baseline_version="$(run_version "$baseline_command")"; then
      sh "$selection_catalog" store \
        --executor-id "$baseline_id" --label "$baseline_label" --command "$baseline_command" \
        --command-path "$baseline_path" --command-version "$baseline_version" \
        --model "$baseline_model" --usage "$baseline_usage" \
        --original-description "$baseline_original" >/dev/null 2>&1 || true
    fi
  done
}

clear_options() {
  if [ -e "$options_root" ]; then find "$options_root" -depth -mindepth 1 -delete; fi
  mkdir -p "$options_root"
  write_value option-count "0"
}

add_option() {
  option_id="$1"; option_label="$2"; option_command="$3"; option_version="$4"
  option_source="$5"; option_original="$6"; option_model="$7"; option_usage="$8"; option_command_path="$9"
  count="$(read_value option-count)"; count="${count:-0}"; count=$((count + 1))
  write_value option-count "$count"
  for pair in \
    "id:$option_id" "label:$option_label" "command:$option_command" "version:$option_version" \
    "source:$option_source" "original:$option_original" "model:$option_model" "usage:$option_usage" \
    "command-path:$option_command_path"
  do
    field="${pair%%:*}"; value="${pair#*:}"
    temporary="$options_root/$field.$count.tmp.$$"
    printf '%s' "$value" > "$temporary"
    mv "$temporary" "$options_root/$field.$count"
  done
}

option_exists() {
  target_id="$1"; target_model="$2"; target_usage="$3"
  count="$(read_value option-count)"; count="${count:-0}"
  number=1
  while [ "$number" -le "$count" ]; do
    existing_id="$(cat "$options_root/id.$number")"
    if [ "$existing_id" = inherited-custom ]; then existing_id="$(read_value executor-id)"; fi
    if [ "$existing_id" = "$target_id" ] && \
       [ "$(cat "$options_root/model.$number")" = "$target_model" ] && \
       [ "$(cat "$options_root/usage.$number")" = "$target_usage" ]; then
      return 0
    fi
    number=$((number + 1))
  done
  return 1
}

append_cached_options() {
  catalog_options="$options_root/catalog"
  sh "$selection_catalog" list --output-root "$catalog_options" >/dev/null 2>&1 || return 0
  for candidate in "$catalog_options"/candidate-*; do
    [ -d "$candidate" ] || continue
    candidate_id="$(cat "$candidate/executor-id")"
    candidate_label="$(cat "$candidate/label")"
    candidate_command="$(cat "$candidate/command")"
    candidate_model="$(cat "$candidate/model")"
    candidate_usage="$(cat "$candidate/usage")"
    candidate_original="$(cat "$candidate/original-description")"
    option_exists "$candidate_id" "$candidate_model" "$candidate_usage" && continue
    if candidate_path="$(resolve_command_path "$candidate_command")" && candidate_version="$(run_version "$candidate_command")"; then
      [ -z "$candidate_original" ] || candidate_label="$candidate_original"
      add_option "$candidate_id" "$candidate_label" "$candidate_command" "$candidate_version" \
        cached "$candidate_original" "$candidate_model" "$candidate_usage" "$candidate_path"
    fi
  done
}

discover_options() {
  role="$1"
  seed_baseline_selections
  clear_options
  current_id="$(known_id "$current_cli")"
  ordered_ids=""
  [ -z "$current_id" ] || ordered_ids="$current_id"
  for id in codex-cli claude-cli gemini-cli kimi-cli cursor-cli; do
    case " $ordered_ids " in *" $id "*) ;; *) ordered_ids="$ordered_ids $id" ;; esac
  done
  for id in $ordered_ids; do
    command_name="$(known_command "$id")"
    if command -v "$command_name" >/dev/null 2>&1; then
      if command_path="$(resolve_command_path "$command_name")" && version="$(run_version "$command_name")"; then
        add_option "$id" "$(known_label "$id")" "$command_name" "$version" known "" "" "$(known_usage "$id")" "$command_path"
      fi
    fi
  done
  if [ "$role" = reviewer ] && [ "$(read_value executor-source)" = custom ]; then
    inherited_command="$(read_value executor-command)"
    if inherited_command_path="$(resolve_command_path "$inherited_command")" && inherited_version="$(run_version "$inherited_command")"; then
      inherited_usage="$(read_value executor-text-usage)"; [ -n "$inherited_usage" ] || inherited_usage="$(read_value executor-usage)"
      add_option inherited-custom "$(read_value executor-original)" "$inherited_command" "$inherited_version" \
        custom "$(read_value executor-original)" "$(read_value executor-model)" "$inherited_usage" "$inherited_command_path"
    fi
  fi
  append_cached_options
  if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then custom_label="自定义"; else custom_label="Custom"; fi
  add_option custom "$custom_label" "" "" branch "" "" "" ""
}

options_json() {
  count="$(read_value option-count)"
  separator=""
  printf '['
  number=1
  while [ "$number" -le "$count" ]; do
    id="$(cat "$options_root/id.$number")"; label="$(cat "$options_root/label.$number")"
    command_name="$(cat "$options_root/command.$number")"; version="$(cat "$options_root/version.$number")"
    source="$(cat "$options_root/source.$number")"
    printf '%s{"id":"%s","displayNumber":%s,"label":"%s","behavior":"%s"' \
      "$separator" "$(json_escape "$id")" "$number" "$(json_escape "$label")" \
      "$(if [ "$source" = branch ]; then printf branch; else printf select-known-executor; fi)"
    [ -z "$command_name" ] || printf ',"command":"%s"' "$(json_escape "$command_name")"
    [ -z "$version" ] || printf ',"version":"%s"' "$(json_escape "$version")"
    printf '}'
    separator=,
    number=$((number + 1))
  done
  printf ']'
}

emit_choice() {
  role="$1"
  discover_options "$role"
  revision="$(read_value revision)"
  if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then
    if [ "$role" = executor ]; then prompt="请选择仅用于重任务协作执行的 Agent CLI："; else prompt="请选择用于重任务独立审查，以及轻任务按需审查的 Agent CLI："; fi
    if [ "$mode" = modify ]; then context="这是 EngiFoundry 配置修改流程；提交最后一个答案前，当前配置保持生效。"; else context=""; fi
  else
    if [ "$role" = executor ]; then prompt="Choose the Agent CLI used only for heavyweight task execution:"; else prompt="Choose the Agent CLI for heavyweight independent Review and optional light-task Review:"; fi
    if [ "$mode" = modify ]; then context="This is the EngiFoundry configuration update flow. The current configuration remains active until the final answer is submitted."; else context=""; fi
  fi
  printf '{"schemaVersion":1,"status":"question","mode":"%s","revision":%s,"question":{"id":"%s.choice","kind":"single-choice","prompt":"%s","context":"%s","options":' \
    "$mode" "$revision" "$role" "$(json_escape "$prompt")" "$(json_escape "$context")"
  options_json
  printf '}}\n'
}

emit_custom() {
  role="$1"
  revision="$(read_value revision)"
  if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then
    prompt="请描述你希望使用的 CLI，以及需要固定的模型或调用偏好。"
    hint1="例如：Codex 的 5.3 Spark 模型"
    hint2="例如：使用默认模型的 Kimi CLI"
    hint3="例如：Claude Code 的 Sonnet 模型"
  else
    prompt="Describe the CLI, pinned model, or invocation preference you want to use."
    hint1="For example: Codex with the 5.3 Spark model"
    hint2="For example: Kimi CLI with its default model"
    hint3="For example: Claude Code with a Sonnet model"
  fi
  printf '{"schemaVersion":1,"status":"question","mode":"%s","revision":%s,"question":{"id":"%s.custom-description","kind":"free-text","prompt":"%s","hints":["%s","%s","%s"],"agentHandling":"relay-user-input-unchanged"}}\n' \
    "$mode" "$revision" "$role" "$(json_escape "$prompt")" "$(json_escape "$hint1")" "$(json_escape "$hint2")" "$(json_escape "$hint3")"
}

emit_agent_action() {
  role="$1"
  original="$(read_value "$role-original")"
  printf '{"schemaVersion":1,"status":"agent-action-required","mode":"%s","action":{"type":"resolve-and-probe-cli","subject":"%s","userDescription":"%s","returnQuestionId":"%s.choice"}}\n' \
    "$mode" "$role" "$(json_escape "$original")" "$role"
}

emit_capability_action() {
  role="$1"
  if [ "$role" = executor ]; then
    capability_type="probe-executor-input-capabilities"; return_question_id="reviewer.choice"
  else
    capability_type="probe-reviewer-input-capabilities"; return_question_id="workflow.automation"
  fi
  printf '{"schemaVersion":1,"status":"agent-action-required","mode":"%s","action":{"type":"%s","subject":"%s","executorId":"%s","command":"%s","model":"%s","usage":"%s","requiredFallback":"text-envelope","returnQuestionId":"%s"}}\n' \
    "$mode" "$capability_type" "$role" "$(json_escape "$(read_value "$role-id")")" "$(json_escape "$(read_value "$role-command")")" \
    "$(json_escape "$(read_value "$role-model")")" "$(json_escape "$(read_value "$role-usage")")" "$return_question_id"
}

emit_workflow() {
  workflow_phase="$1"
  revision="$(read_value revision)"
  if [ "$workflow_phase" = automation ]; then
    question_id="workflow.automation"
    if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then
      prompt="请选择重任务流程的自动化程度："; labels='逐项审批（重任务的每个 Job 执行结论、实际 Review 结果及最终 PAK Verify 结果都需要审批）|仅最终审批（自动推进重任务 Job 与所需 Review，只在 Deliver 前审批最终 PAK Verify 结果，推荐）|全自动（自动推进重任务 Job、所需 Review、PAK Verify 和 Deliver）'
    else
      prompt="Choose how automatically heavyweight task workflows should advance:"; labels='Approve each step (approve every heavyweight Job conclusion, actual Review result, and final PAK Verify result)|Final approval only (advance heavyweight Jobs and required Reviews, then approve the final PAK Verify result before Deliver; recommended)|Full auto (advance heavyweight Jobs, required Reviews, PAK Verify, and Deliver automatically)'
    fi
  else
    question_id="workflow.action-preference"
    if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then
      prompt="请选择你偏好的任务处理方式："; labels='优先完整编制（存在独立目标、验收、委派或风险控制价值时优先按重任务编制；轻任务仍由主控直接执行、按需 Review 并强制 Verify）|平衡模式（有独立验收单元、显著依赖风险、委派或交接时按重任务编制；其余轻任务极简执行并强制 Verify，推荐）|优先直接执行（默认由主控极简执行，不用 Executor、按需 Review；仅在确有重任务价值时升级，但始终强制 Verify）'
    else
      prompt="Choose your preferred way to handle tasks:"; labels='Package first (fully plan heavyweight work with independent goals, acceptance, delegation, or risk-control value; light work stays controlling-Agent direct with optional Review and mandatory Verify)|Balanced (package independent acceptance units, material dependency risk, delegation, or handoff; keep other work maximally light with mandatory Verify; recommended)|Direct first (use controlling-Agent minimal execution without Executor and with optional Review; upgrade only for clear heavyweight value, but always require Verify)'
    fi
  fi
  old_ifs=$IFS; IFS='|'; set -- $labels; IFS=$old_ifs
  printf '{"schemaVersion":1,"status":"question","mode":"%s","revision":%s,"question":{"id":"%s","kind":"single-choice","prompt":"%s","options":[' \
    "$mode" "$revision" "$question_id" "$(json_escape "$prompt")"
  number=1
  for label in "$@"; do
    [ "$number" -eq 1 ] || printf ','
    printf '{"id":"%s","displayNumber":%s,"label":"%s","behavior":"select-value"}' "$number" "$number" "$(json_escape "$label")"
    number=$((number + 1))
  done
  printf ']}}\n'
}

emit_notice_choice() {
  role="$1"
  message="$2"
  discover_options "$role"
  revision="$(read_value revision)"
  if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then
    if [ "$role" = executor ]; then prompt="请选择仅用于重任务协作执行的 Agent CLI："; else prompt="请选择用于重任务独立审查，以及轻任务按需审查的 Agent CLI："; fi
  else
    if [ "$role" = executor ]; then prompt="Choose the Agent CLI used only for heavyweight task execution:"; else prompt="Choose the Agent CLI for heavyweight independent Review and optional light-task Review:"; fi
  fi
  printf '{"schemaVersion":1,"status":"question","mode":"%s","revision":%s,"notice":{"level":"warning","message":"%s"},"question":{"id":"%s.choice","kind":"single-choice","prompt":"%s","context":"","options":' \
    "$mode" "$revision" "$(json_escape "$message")" "$role" "$(json_escape "$prompt")"
  options_json
  printf '}}\n'
}

emit_current() {
  phase="$(read_value phase)"
  case "$phase" in
    executor-choice) emit_choice executor ;;
    executor-custom) emit_custom executor ;;
    executor-resolve) emit_agent_action executor ;;
    executor-probe) if try_cached_capabilities executor; then emit_current; else emit_capability_action executor; fi ;;
    reviewer-choice) emit_choice reviewer ;;
    reviewer-custom) emit_custom reviewer ;;
    reviewer-resolve) emit_agent_action reviewer ;;
    reviewer-probe) if try_cached_capabilities reviewer; then emit_current; else emit_capability_action reviewer; fi ;;
    automation) emit_workflow automation ;;
    action-preference) emit_workflow action-preference ;;
    complete)
      printf '{"schemaVersion":1,"status":"complete","mode":"%s","completion":{"lines":["%s","%s","%s","%s"],"message":"%s"}}\n' \
        "$mode" "$(json_escape "$(read_value completion-line1)")" "$(json_escape "$(read_value completion-line2)")" \
        "$(json_escape "$(read_value completion-line3)")" "$(json_escape "$(read_value completion-line4)")" \
        "$(json_escape "$(read_value completion-message)")" ;;
    cancelled) printf '{"schemaVersion":1,"status":"cancelled","mode":"%s"}\n' "$mode" ;;
    *) printf '%s\n' '{"status":"error","reason":"invalid-configurator-state"}'; exit 2 ;;
  esac
}

save_role_from_option() {
  role="$1"; number="$2"
  id="$(cat "$options_root/id.$number")"
  source="$(cat "$options_root/source.$number")"
  if [ "$id" = inherited-custom ]; then id="$(read_value executor-id)"; fi
  write_value "$role-id" "$id"
  write_value "$role-label" "$(cat "$options_root/label.$number")"
  write_value "$role-command" "$(cat "$options_root/command.$number")"
  write_value "$role-source" "$source"
  write_value "$role-original" "$(cat "$options_root/original.$number")"
  write_value "$role-model" "$(cat "$options_root/model.$number")"
  write_value "$role-usage" "$(cat "$options_root/usage.$number")"
  write_value "$role-text-usage" "$(cat "$options_root/usage.$number")"
  write_value "$role-probe-usage" "$(cat "$options_root/usage.$number")"
  write_value "$role-command-path" "$(cat "$options_root/command-path.$number")"
  write_value "$role-command-version" "$(cat "$options_root/version.$number")"
}

try_cached_capabilities() {
  role="$1"
  cache_result="$(sh "$probe_cache" lookup \
    --role "$role" \
    --executor-id "$(read_value "$role-id")" \
    --command-path "$(read_value "$role-command-path")" \
    --command-version "$(read_value "$role-command-version")" \
    --model "$(read_value "$role-model")" \
    --probe-usage "$(read_value "$role-probe-usage")" \
    --state-root "$state_root" 2>/dev/null || printf miss)"
  [ "$cache_result" = hit ] || return 1
  if [ "$role" = executor ]; then write_value phase reviewer-choice; else write_value phase automation; fi
  increment_revision
  return 0
}

store_confirmed_capabilities() {
  role="$1"
  sh "$probe_cache" store \
    --role "$role" \
    --executor-id "$(read_value "$role-id")" \
    --command-path "$(read_value "$role-command-path")" \
    --command-version "$(read_value "$role-command-version")" \
    --model "$(read_value "$role-model")" \
    --probe-usage "$(read_value "$role-probe-usage")" \
    --state-root "$state_root" >/dev/null 2>&1 || true
}

store_selection() {
  role="$1"
  source="$(read_value "$role-source")"
  case "$source" in custom|cached) ;; *) return 0 ;; esac
  sh "$selection_catalog" store \
    --executor-id "$(read_value "$role-id")" \
    --label "$(read_value "$role-label")" \
    --command "$(read_value "$role-command")" \
    --command-path "$(read_value "$role-command-path")" \
    --command-version "$(read_value "$role-command-version")" \
    --model "$(read_value "$role-model")" \
    --usage "$(read_value "$role-probe-usage")" \
    --original-description "$(read_value "$role-original")" >/dev/null 2>&1 || true
}

validate_choice() {
  count="$(read_value option-count)"
  source_ids=""
  number=1
  while [ "$number" -le "$count" ]; do
    [ -z "$source_ids" ] || source_ids="$source_ids,"
    source_ids="$source_ids$number"
    number=$((number + 1))
  done
  set +e
  result="$(sh "$verifier" --source "$source_ids" --selection single --user-input "$user_input")"
  result_status=$?
  set -e
  if [ "$result_status" -ne 0 ]; then
    if [ "$result_status" -eq 1 ]; then
      reason="$(printf '%s' "$result" | sed -n 's/.*"reason":"\([^"]*\)".*/\1/p')"
      emit_invalid "${reason:-invalid-input}"
    else
      printf '%s\n' "$result"
    fi
    exit "$result_status"
  fi
  printf '%s' "$result" | sed -n 's/.*"normalizedInput":"\([0-9]*\)".*/\1/p'
}

commit_configuration() {
  executor_tmp="$state_root/executors.json.new"
  workflows_tmp="$state_root/workflows.json.new"
  initialization_tmp="$state_root/initialization.json.new"
  {
    printf '{\n  "schemaVersion": 2,\n  "schemaRef": ".engifoundry/contracts/executors.schema.json",\n  "configured": true,\n'
    for role in executor reviewer; do
      printf '  "%s": {\n    "executorId": "%s",\n    "kind": "cli",\n    "label": "%s",\n    "command": "%s",\n    "modelMode": "%s"' \
        "$role" "$(json_escape "$(read_value "$role-id")")" "$(json_escape "$(read_value "$role-label")")" \
        "$(json_escape "$(read_value "$role-command")")" "$(if [ -n "$(read_value "$role-model")" ]; then printf pinned; else printf cli-default; fi)"
      if [ -n "$(read_value "$role-model")" ]; then printf ',\n    "model": "%s"' "$(json_escape "$(read_value "$role-model")")"; fi
      if [ -n "$(read_value "$role-original")" ]; then printf ',\n    "originalDescription": "%s"' "$(json_escape "$(read_value "$role-original")")"; fi
      printf ',\n    "usage": "%s"' "$(json_escape "$(read_value "$role-usage")")"
      printf ',\n    "capabilities": {\n      "inputMode": "%s",\n      "inputTransport": "%s",\n      "roleChannel": "%s",\n      "schemaEnforced": %s,\n      "outputMode": "%s"\n    }' \
        "$(read_value "$role-input-mode")" "$(read_value "$role-input-transport")" \
        "$(read_value "$role-role-channel")" "$(read_value "$role-schema-enforced")" \
        "$(read_value "$role-output-mode")"
      printf '\n  },\n'
    done
    printf '  "gate": {\n    "executorUnavailable": {\n      "action": "ask-user",\n      "fallbackTarget": "current-session",\n      "decisionScope": "task"\n    }\n  }\n}\n'
  } > "$executor_tmp"
  automation_mode="$(read_value automation-mode)"; action_preference="$(read_value action-preference)"
  printf '{\n  "schemaVersion": 1,\n  "configured": true,\n  "actionPreference": "%s",\n  "automationMode": "%s"\n}\n' \
    "$action_preference" "$automation_mode" > "$workflows_tmp"
  if [ "$mode" = initialize ]; then
    printf '{\n  "schemaVersion": 1,\n  "status": "complete",\n  "currentStep": null,\n  "completedSteps": ["executor", "reviewer", "automation", "action-preference"]\n}\n' > "$initialization_tmp"
  fi
  mv "$executor_tmp" "$data_root/executors.json"
  mv "$workflows_tmp" "$data_root/workflows.json"
  if [ "$mode" = initialize ]; then mv "$initialization_tmp" "$data_root/initialization.json"; fi
  write_value phase complete
  increment_revision
  executor_label="$(read_value executor-label)"; reviewer_label="$(read_value reviewer-label)"
  if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then
    case "$automation_mode" in
      job-approval) automation_label='逐项审批（重任务的每个 Job 执行结论、实际 Review 结果及最终 PAK Verify 结果都需要审批）' ;;
      package-approval) automation_label='仅最终审批（自动推进重任务 Job 与所需 Review，只在 Deliver 前审批最终 PAK Verify 结果，推荐）' ;;
      full-auto) automation_label='全自动（自动推进重任务 Job、所需 Review、PAK Verify 和 Deliver）' ;;
    esac
    case "$action_preference" in
      package-first) action_label='优先完整编制（存在独立目标、验收、委派或风险控制价值时优先按重任务编制；轻任务仍由主控直接执行、按需 Review 并强制 Verify）' ;;
      balanced) action_label='平衡模式（有独立验收单元、显著依赖风险、委派或交接时按重任务编制；其余轻任务极简执行并强制 Verify，推荐）' ;;
      direct-first) action_label='优先直接执行（默认由主控极简执行，不用 Executor、按需 Review；仅在确有重任务价值时升级，但始终强制 Verify）' ;;
    esac
    line1="重任务执行 Agent CLI：$executor_label"; line2="独立审查 Agent CLI（轻任务按需）：$reviewer_label"
    line3="重任务流程自动化程度：$automation_label"; line4="任务处理方式：$action_label"
    if [ "$mode" = initialize ]; then completion_message='🎉 EngiFoundry 初始化完成。'; else completion_message='EngiFoundry 配置修改完成。'; fi
  else
    case "$automation_mode" in
      job-approval) automation_label='Approve each step (approve every heavyweight Job conclusion, actual Review result, and final PAK Verify result)' ;;
      package-approval) automation_label='Final approval only (advance heavyweight Jobs and required Reviews, then approve the final PAK Verify result before Deliver; recommended)' ;;
      full-auto) automation_label='Full auto (advance heavyweight Jobs, required Reviews, PAK Verify, and Deliver automatically)' ;;
    esac
    case "$action_preference" in
      package-first) action_label='Package first (fully plan heavyweight work with independent goals, acceptance, delegation, or risk-control value; light work stays controlling-Agent direct with optional Review and mandatory Verify)' ;;
      balanced) action_label='Balanced (package independent acceptance units, material dependency risk, delegation, or handoff; keep other work maximally light with mandatory Verify; recommended)' ;;
      direct-first) action_label='Direct first (use controlling-Agent minimal execution without Executor and with optional Review; upgrade only for clear heavyweight value, but always require Verify)' ;;
    esac
    line1="Heavyweight execution Agent CLI: $executor_label"; line2="Independent Review Agent CLI (optional for light work): $reviewer_label"
    line3="Heavyweight workflow automation: $automation_label"; line4="Task handling: $action_label"
    if [ "$mode" = initialize ]; then completion_message='🎉 EngiFoundry initialization is complete.'; else completion_message='EngiFoundry configuration update is complete.'; fi
  fi
  write_value completion-line1 "$line1"; write_value completion-line2 "$line2"
  write_value completion-line3 "$line3"; write_value completion-line4 "$line4"
  write_value completion-message "$completion_message"
  emit_current
}

if [ "$action" = status ]; then emit_current; exit 0; fi

if [ "$action" = cancel ]; then
  write_value phase cancelled
  increment_revision
  emit_current
  exit 0
fi

if [ "$action" = answer ]; then
  case "$phase" in
    executor-choice|reviewer-choice)
      role="${phase%%-*}"
      discover_options "$role"
      set +e
      selected="$(validate_choice)"
      selection_status=$?
      set -e
      if [ "$selection_status" -ne 0 ]; then printf '%s\n' "$selected"; exit "$selection_status"; fi
      selected_id="$(cat "$options_root/id.$selected")"
      if [ "$selected_id" = custom ]; then
        write_value phase "$role-custom"
      else
        save_role_from_option "$role" "$selected"
        if [ "$role" = executor ]; then write_value phase executor-probe; else write_value phase reviewer-probe; fi
      fi
      increment_revision
      emit_current
      ;;
    executor-custom|reviewer-custom)
      role="${phase%%-*}"
      trimmed="$(printf '%s' "$user_input" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
      if [ -z "$trimmed" ]; then emit_invalid empty-custom-description; exit 1; fi
      if [ "${#user_input}" -gt 500 ] || printf '%s' "$user_input" | LC_ALL=C grep -q '[[:cntrl:]]'; then
        emit_invalid invalid-custom-description; exit 1
      fi
      write_value "$role-original" "$user_input"
      write_value phase "$role-resolve"
      increment_revision
      emit_current
      ;;
    automation)
      set +e
      result="$(sh "$verifier" --source 1,2,3 --selection single --user-input "$user_input")"; status=$?
      set -e
      if [ "$status" -ne 0 ]; then reason="$(printf '%s' "$result" | sed -n 's/.*"reason":"\([^"]*\)".*/\1/p')"; emit_invalid "${reason:-invalid-input}"; exit "$status"; fi
      selected="$(printf '%s' "$result" | sed -n 's/.*"normalizedInput":"\([0-9]*\)".*/\1/p')"
      case "$selected" in 1) value=job-approval ;; 2) value=package-approval ;; 3) value=full-auto ;; esac
      write_value automation-mode "$value"; write_value phase action-preference; increment_revision; emit_current
      ;;
    action-preference)
      set +e
      result="$(sh "$verifier" --source 1,2,3 --selection single --user-input "$user_input")"; status=$?
      set -e
      if [ "$status" -ne 0 ]; then reason="$(printf '%s' "$result" | sed -n 's/.*"reason":"\([^"]*\)".*/\1/p')"; emit_invalid "${reason:-invalid-input}"; exit "$status"; fi
      selected="$(printf '%s' "$result" | sed -n 's/.*"normalizedInput":"\([0-9]*\)".*/\1/p')"
      case "$selected" in 1) value=package-first ;; 2) value=balanced ;; 3) value=direct-first ;; esac
      write_value action-preference "$value"; commit_configuration
      ;;
    *) emit_invalid answer-not-expected; exit 1 ;;
  esac
  exit 0
fi

if [ "$action" = resolve ]; then
  case "$phase" in executor-probe|reviewer-probe) probe_role="${phase%%-*}" ;; *) probe_role="" ;; esac
  if [ -n "$probe_role" ]; then
    case "$resolution_status" in
      confirmed)
        case "$input_mode" in structured-json|text-envelope) ;; *) emit_invalid invalid-input-mode; exit 1 ;; esac
        case "$input_transport" in argument|stdin) ;; *) emit_invalid invalid-input-transport; exit 1 ;; esac
        case "$role_channel" in system|prompt) ;; *) emit_invalid invalid-role-channel; exit 1 ;; esac
        case "$schema_enforced" in true|false) ;; *) emit_invalid invalid-schema-enforced; exit 1 ;; esac
        case "$output_mode" in json|stream-json|text) ;; *) emit_invalid invalid-output-mode; exit 1 ;; esac
        if [ -n "$resolved_usage" ]; then write_value "$probe_role-usage" "$resolved_usage"; fi
        effective_usage="$(read_value "$probe_role-usage")"
        if [ "$input_mode" = structured-json ]; then
          printf '%s' "$effective_usage" | grep -Fq '{task}' || { emit_invalid structured-usage-missing-task; exit 1; }
        else
          printf '%s' "$effective_usage" | grep -Fq '{prompt}' || { emit_invalid text-usage-missing-prompt; exit 1; }
        fi
        ;;
      unconfirmed)
        input_mode=text-envelope; input_transport=argument; role_channel=prompt; schema_enforced=false; output_mode=text
        fallback_usage="$(read_value "$probe_role-text-usage")"; [ -n "$fallback_usage" ] || fallback_usage="$(read_value "$probe_role-usage")"
        write_value "$probe_role-usage" "$fallback_usage"
        ;;
      *) emit_invalid missing-resolution-status; exit 1 ;;
    esac
    write_value "$probe_role-input-mode" "$input_mode"; write_value "$probe_role-input-transport" "$input_transport"
    write_value "$probe_role-role-channel" "$role_channel"; write_value "$probe_role-schema-enforced" "$schema_enforced"
    write_value "$probe_role-output-mode" "$output_mode"
    if [ "$resolution_status" = confirmed ]; then store_confirmed_capabilities "$probe_role"; fi
    store_selection "$probe_role"
    if [ "$probe_role" = executor ]; then write_value phase reviewer-choice; else write_value phase automation; fi
    increment_revision; emit_current; exit 0
  fi
  case "$phase" in executor-resolve|reviewer-resolve) role="${phase%%-*}" ;; *) emit_invalid resolution-not-expected; exit 1 ;; esac
  case "$resolution_status" in
    unconfirmed)
      write_value phase "$role-choice"
      increment_revision
      if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then message="刚刚输入的自定义 CLI 或模型无法确认可用，请重新选择。"; else message="The custom CLI or model could not be confirmed as available. Choose again."; fi
      emit_notice_choice "$role" "$message"
      ;;
    confirmed)
      if ! printf '%s' "$executor_id" | grep -Eq '^[A-Za-z0-9._:/+@-]+$' || \
         ! printf '%s' "$resolved_command" | grep -Eq '^[A-Za-z0-9._:/+@-]+$' || \
         [ -z "$resolved_label" ] || [ -z "$resolved_usage" ]; then
        emit_invalid invalid-resolution; exit 1
      fi
      if [ -n "$resolved_model" ] && ! printf '%s' "$resolved_model" | grep -Eq '^[A-Za-z0-9._:/+@-]+$'; then
        emit_invalid invalid-model-id; exit 1
      fi
      set +e
      confirmed_command_path="$(resolve_command_path "$resolved_command")"
      command_path_status=$?
      confirmed_command_version="$(run_version "$resolved_command")"
      command_version_status=$?
      set -e
      if [ "$command_path_status" -ne 0 ] || [ "$command_version_status" -ne 0 ] || [ -z "$confirmed_command_version" ]; then
        write_value phase "$role-choice"
        increment_revision
        if [ "$locale" = zh-CN ] || [ "$locale" = zh ]; then message="刚刚输入的自定义 CLI 或模型无法确认可用，请重新选择。"; else message="The custom CLI or model could not be confirmed as available. Choose again."; fi
        emit_notice_choice "$role" "$message"
        exit 0
      fi
      write_value "$role-id" "$executor_id"; write_value "$role-label" "$resolved_label"
      write_value "$role-command" "$resolved_command"; write_value "$role-model" "$resolved_model"
      write_value "$role-usage" "$resolved_usage"; write_value "$role-source" custom
      write_value "$role-text-usage" "$resolved_usage"
      write_value "$role-probe-usage" "$resolved_usage"
      write_value "$role-command-path" "$confirmed_command_path"
      write_value "$role-command-version" "$confirmed_command_version"
      if [ "$role" = executor ]; then write_value phase executor-probe; else write_value phase reviewer-probe; fi
      increment_revision
      emit_current
      ;;
    *) emit_invalid missing-resolution-status; exit 1 ;;
  esac
fi
