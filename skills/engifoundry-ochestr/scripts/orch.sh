#!/bin/sh

set -eu

usage() {
  echo "Usage: orch.sh create-phase|create-ochestr|check [options]" >&2
}

action="${1:-}"
if [ "$#" -gt 0 ]; then shift; fi
project_root="."
kind="mainline"
base_phase_id=""
phase_id=""
package_id=""
job_count=""
title="Task goal"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --project-root) project_root="${2:-}"; shift 2 ;;
    --kind) kind="${2:-}"; shift 2 ;;
    --base-phase-id) base_phase_id="${2:-}"; shift 2 ;;
    --phase-id) phase_id="${2:-}"; shift 2 ;;
    --package-id) package_id="${2:-}"; shift 2 ;;
    --job-count) job_count="${2:-}"; shift 2 ;;
    --title) title="${2:-}"; shift 2 ;;
    *) usage; exit 2 ;;
  esac
done

case "$action" in
  create-phase|create-ochestr|check) ;;
  *) usage; exit 2 ;;
esac
if [ ! -d "$project_root" ]; then
  printf '%s\n' '{"status":"error","reason":"invalid-project-root"}'
  exit 2
fi

project_root="$(cd "$project_root" && pwd -P)"
script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
template_root="$(dirname "$script_dir")/references/templates"
root_config="$project_root/engifoundry.config.json"
read_json_string() {
  file="$1"
  key="$2"
  sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$file" | sed -n '1p'
}

init_required() {
  printf '%s\n' '{"status":"error","reason":"init-required"}'
  exit 2
}

[ -f "$root_config" ] || init_required
initialization_relative="$(read_json_string "$root_config" initializationConfig)"
case "$initialization_relative" in ""|/*|*..*) init_required ;; esac
initialization="$project_root/$initialization_relative"
if [ ! -f "$initialization" ] || [ "$(read_json_string "$initialization" status)" != complete ]; then
  init_required
fi

package_root="$project_root/.engifoundry/packages"

json_escape() {
  printf '%s\n' "$1" | LC_ALL=C awk '
    BEGIN {
      for (i = 1; i < 32; i++) escaped[sprintf("%c", i)] = sprintf("\\u%04x", i)
      escaped["\\"] = "\\\\"
      escaped["\""] = "\\\""
    }
    NR > 1 { printf "\\n" }
    {
      for (i = 1; i <= length($0); i++) {
        char = substr($0, i, 1)
        printf "%s", (char in escaped ? escaped[char] : char)
      }
    }
  '
}

next_number() {
  parent="$1"
  prefix="$2"
  width="$3"
  max=0
  for path in "$parent"/"$prefix"*; do
    [ -e "$path" ] || continue
    name="$(basename "$path")"
    number="${name#"$prefix"}"
    case "$number" in *[!0-9]*|"") continue ;; esac
    value="$(printf '%s\n' "$number" | awk '{ print $1 + 0 }')"
    [ "$value" -le "$max" ] || max="$value"
  done
  printf "%0${width}d" $((max + 1))
}

valid_id() {
  [ "$(printf '%s' "$1" | tr -d '\r\n')" = "$1" ] &&
    printf '%s\n' "$1" | LC_ALL=C grep -Eq "$2"
}

package_path() {
  printf '%s/%s/%s' "$package_root" "$phase_id" "$package_id"
}

has_list_entries() {
  tr -d '\r\n' < "$1" | grep -Eq "\"$2\"[[:space:]]*:[[:space:]]*\[[[:space:]]*[^][:space:]]"
}

check_plan() {
  directory="$(package_path)"
  errors=""
  config="$directory/package.config.json"
  if [ ! -s "$config" ]; then
    errors="$errors missing-package-config"
  elif [ "$(read_json_string "$config" executionMode)" != "OCHESTR" ]; then
    errors="$errors invalid-execution-mode"
  else
    [ "$(read_json_string "$config" phaseId)" = "$phase_id" ] || errors="$errors phase-mismatch"
    [ "$(read_json_string "$config" packageId)" = "$package_id" ] || errors="$errors package-mismatch"
    has_list_entries "$config" acceptanceCriteria || errors="$errors missing-plan-acceptance"
  fi
  if [ ! -s "$directory/summary.md" ] || grep -Fqx 'TODO' "$directory/summary.md"; then
    errors="$errors incomplete-summary"
  fi
  jobs=0
  for job in "$directory/jobs"/JOB-*; do
    [ -d "$job" ] || continue
    jobs=$((jobs + 1))
    if [ ! -s "$job/job.md" ] || grep -Fqx 'TODO' "$job/job.md"; then
      errors="$errors incomplete-job-md"
    fi
    job_config="$job/job.config.json"
    if [ ! -s "$job_config" ]; then
      errors="$errors missing-job-config"
      continue
    fi
    [ "$(read_json_string "$job_config" jobId)" = "$(basename "$job")" ] || errors="$errors job-mismatch"
    [ "$(read_json_string "$job_config" phaseId)" = "$phase_id" ] || errors="$errors job-phase-mismatch"
    [ "$(read_json_string "$job_config" packageId)" = "$package_id" ] || errors="$errors job-package-mismatch"
    has_list_entries "$job_config" allowedAreas || errors="$errors missing-job-scope"
    has_list_entries "$job_config" acceptanceCriteria || errors="$errors missing-job-acceptance"
  done
  [ "$jobs" -gt 0 ] || errors="$errors no-jobs"
  if [ -n "$errors" ]; then
    printf '{"status":"invalid","reason":"plan-check-failed","details":"%s"}\n' "${errors# }"
    return 1
  fi
  printf '{"status":"ok","phaseId":"%s","packageId":"%s","executionMode":"OCHESTR","jobCount":%s}\n' "$phase_id" "$package_id" "$jobs"
}

if [ "$action" = "create-phase" ]; then
  case "$kind" in mainline|extension) ;; *) usage; exit 2 ;; esac
  if [ "$kind" = "mainline" ]; then
    phase_id="PHASE-$(next_number "$package_root" PHASE- 3)"
    base_phase_id=""
  else
    valid_id "$base_phase_id" '^PHASE-[0-9]{3,}$' || { usage; exit 2; }
    [ -d "$package_root/$base_phase_id" ] || { printf '%s\n' '{"status":"invalid","reason":"missing-base-phase"}'; exit 1; }
    suffix="$(next_number "$package_root" "$base_phase_id-EX" 2)"
    phase_id="$base_phase_id-EX$suffix"
  fi
  mkdir -p "$package_root"
  ignore_file="$package_root/.gitignore"
  if [ ! -e "$ignore_file" ] && [ ! -L "$ignore_file" ]; then
    cp "$template_root/gitignore" "$ignore_file"
  fi
  directory="$package_root/$phase_id"
  mkdir "$directory"
  if [ -n "$base_phase_id" ]; then base_json="\"$base_phase_id\""; else base_json="null"; fi
  cat > "$directory/phase.config.json" <<EOF
{
  "schemaVersion": 1,
  "phaseId": "$phase_id",
  "kind": "$kind",
  "basePhaseId": $base_json,
  "status": "available"
}
EOF
  printf '{"status":"created","phaseId":"%s"}\n' "$phase_id"
  exit 0
fi

valid_id "$phase_id" '^PHASE-[0-9]{3,}(-EX[0-9]{2,})?$' || { usage; exit 2; }
phase_directory="$package_root/$phase_id"
[ -d "$phase_directory" ] || { printf '%s\n' '{"status":"invalid","reason":"missing-phase"}'; exit 1; }

if [ "$action" = "create-ochestr" ]; then
  case "$job_count" in ""|*[!0-9]*) usage; exit 2 ;; esac
  job_count="$(printf '%s' "$job_count" | sed 's/^0*//')"
  [ -n "$job_count" ] && [ "$job_count" -ge 1 ] && [ "$job_count" -le 999 ] || { usage; exit 2; }
  phase_status="$(read_json_string "$phase_directory/phase.config.json" status)"
  [ "$phase_status" = "available" ] || { printf '%s\n' '{"status":"invalid","reason":"phase-not-available"}'; exit 1; }
  package_id="PAK-$(next_number "$phase_directory" PAK- 3)"
  directory="$phase_directory/$package_id"
  for template in summary.md job.md; do
    if [ ! -r "$template_root/$template" ]; then
      printf '%s\n' '{"status":"error","reason":"missing-plan-template"}'
      exit 1
    fi
  done
  mkdir "$directory"
  mkdir "$directory/jobs"
  escaped_title="$(json_escape "$title")"
  index=1
  while [ "$index" -le "$job_count" ]; do
    job_id="JOB-$(printf '%03d' "$index")"
    job_directory="$directory/jobs/$job_id"
    mkdir "$job_directory"
    {
      printf '# %s\n\n' "$job_id"
      cat "$template_root/job.md"
    } > "$job_directory/job.md"
    cat > "$job_directory/job.config.json" <<EOF
{
  "schemaVersion": 3,
  "phaseId": "$phase_id",
  "packageId": "$package_id",
  "jobId": "$job_id",
  "status": "planned",
  "dependsOn": [],
  "allowedAreas": [],
  "forbiddenAreas": [],
  "stopConditions": [],
  "acceptanceCriteria": [],
  "requiredOutputs": [],
  "evidenceRefs": []
}
EOF
    index=$((index + 1))
  done
  {
    printf '# %s: %s\n\n' "$package_id" "$title"
    cat "$template_root/summary.md"
  } > "$directory/summary.md"
  {
    printf '{\n  "schemaVersion": 3,\n  "phaseId": "%s",\n  "packageId": "%s",\n  "executionMode": "OCHESTR",\n  "title": "%s",\n' "$phase_id" "$package_id" "$escaped_title"
    printf '  "planning": {"status": "draft"},\n  "execution": {"status": "not-started"},\n'
    printf '  "acceptanceCriteria": [],\n  "requiredArtifacts": []\n}\n'
  } > "$directory/package.config.json"
  printf '{"status":"created","phaseId":"%s","packageId":"%s","executionMode":"OCHESTR","jobCount":%s}\n' "$phase_id" "$package_id" "$job_count"
  exit 0
fi

valid_id "$package_id" '^PAK-[0-9]{3,}$' || { usage; exit 2; }
directory="$(package_path)"
[ -d "$directory" ] || { printf '%s\n' '{"status":"invalid","reason":"missing-package"}'; exit 1; }

check_plan
