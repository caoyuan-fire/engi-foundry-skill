#!/bin/sh

set -eu

usage() {
  echo "Usage: probe-cache.sh lookup|store --role ROLE --executor-id ID --command-path PATH --command-version VERSION --model MODEL --probe-usage USAGE --state-root PATH" >&2
}

action="${1:-}"
[ "$#" -eq 0 ] || shift
role=""
executor_id=""
command_path=""
command_version=""
model=""
probe_usage=""
state_root=""
contract_version="1"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --role) role="${2:-}"; shift 2 ;;
    --executor-id) executor_id="${2:-}"; shift 2 ;;
    --command-path) command_path="${2:-}"; shift 2 ;;
    --command-version) command_version="${2:-}"; shift 2 ;;
    --model) model="${2:-}"; shift 2 ;;
    --probe-usage) probe_usage="${2:-}"; shift 2 ;;
    --state-root) state_root="${2:-}"; shift 2 ;;
    *) usage; exit 2 ;;
  esac
done

case "$action" in lookup|store) ;; *) usage; exit 2 ;; esac
case "$role" in executor|reviewer) ;; *) usage; exit 2 ;; esac
[ -n "$executor_id" ] && [ -n "$command_path" ] && [ -n "$command_version" ] && \
  [ -n "$probe_usage" ] && [ -d "$state_root" ] || { usage; exit 2; }

if [ -n "${ENGIFOUNDRY_USER_DATA_DIR:-}" ]; then
  application_root="$ENGIFOUNDRY_USER_DATA_DIR"
elif [ "$(uname -s 2>/dev/null || printf unknown)" = Darwin ]; then
  application_root="${HOME:?}/Library/Application Support/EngiFoundry"
else
  application_root="${XDG_DATA_HOME:-${HOME:?}/.local/share}/engifoundry"
fi
cache_root="$application_root/probes/v1"
if [ -n "$model" ]; then model_mode=pinned; else model_mode=cli-default; fi

field_equals() {
  record="$1"; name="$2"; expected="$3"
  [ -f "$record/$name" ] && [ ! -L "$record/$name" ] && \
    [ "$(cat "$record/$name")" = "$expected" ]
}

record_matches() {
  record="$1"
  [ -f "$record/complete" ] && [ ! -L "$record/complete" ] && \
    field_equals "$record" contract-version "$contract_version" && \
    field_equals "$record" role "$role" && \
    field_equals "$record" executor-id "$executor_id" && \
    field_equals "$record" command-path "$command_path" && \
    field_equals "$record" command-version "$command_version" && \
    field_equals "$record" model-mode "$model_mode" && \
    field_equals "$record" model "$model" && \
    field_equals "$record" probe-usage "$probe_usage"
}

valid_conclusion() {
  record="$1"
  input_mode="$(cat "$record/input-mode" 2>/dev/null || true)"
  input_transport="$(cat "$record/input-transport" 2>/dev/null || true)"
  role_channel="$(cat "$record/role-channel" 2>/dev/null || true)"
  schema_enforced="$(cat "$record/schema-enforced" 2>/dev/null || true)"
  output_mode="$(cat "$record/output-mode" 2>/dev/null || true)"
  usage="$(cat "$record/usage" 2>/dev/null || true)"
  case "$input_mode" in structured-json|text-envelope) ;; *) return 1 ;; esac
  case "$input_transport" in argument|stdin) ;; *) return 1 ;; esac
  case "$role_channel" in system|prompt) ;; *) return 1 ;; esac
  case "$schema_enforced" in true|false) ;; *) return 1 ;; esac
  case "$output_mode" in json|stream-json|text) ;; *) return 1 ;; esac
  if [ "$input_mode" = structured-json ]; then
    printf '%s' "$usage" | grep -Fq '{task}' || return 1
  else
    printf '%s' "$usage" | grep -Fq '{prompt}' || return 1
  fi
}

write_state_value() {
  name="$1"; value="$2"
  temporary="$state_root/$name.tmp.$$"
  printf '%s' "$value" > "$temporary"
  mv "$temporary" "$state_root/$name"
}

if [ "$action" = lookup ]; then
  [ -d "$cache_root" ] || { printf '%s\n' miss; exit 0; }
  for record in "$cache_root"/record-*; do
    [ -d "$record" ] && [ ! -L "$record" ] || continue
    record_matches "$record" || continue
    valid_conclusion "$record" || continue
    write_state_value "$role-usage" "$(cat "$record/usage")"
    write_state_value "$role-input-mode" "$(cat "$record/input-mode")"
    write_state_value "$role-input-transport" "$(cat "$record/input-transport")"
    write_state_value "$role-role-channel" "$(cat "$record/role-channel")"
    write_state_value "$role-schema-enforced" "$(cat "$record/schema-enforced")"
    write_state_value "$role-output-mode" "$(cat "$record/output-mode")"
    printf '%s\n' hit
    exit 0
  done
  printf '%s\n' miss
  exit 0
fi

input_mode="$(cat "$state_root/$role-input-mode" 2>/dev/null || true)"
input_transport="$(cat "$state_root/$role-input-transport" 2>/dev/null || true)"
role_channel="$(cat "$state_root/$role-role-channel" 2>/dev/null || true)"
schema_enforced="$(cat "$state_root/$role-schema-enforced" 2>/dev/null || true)"
output_mode="$(cat "$state_root/$role-output-mode" 2>/dev/null || true)"
usage="$(cat "$state_root/$role-usage" 2>/dev/null || true)"

temporary_record="${TMPDIR:-/tmp}/engifoundry-probe-cache.$$.tmp"
counter=0
while [ -e "$temporary_record" ]; do
  counter=$((counter + 1))
  temporary_record="${TMPDIR:-/tmp}/engifoundry-probe-cache.$$.$counter.tmp"
done
umask 077
mkdir "$temporary_record"
cleanup() { [ ! -d "$temporary_record" ] || find "$temporary_record" -depth -mindepth 1 -delete; rmdir "$temporary_record" 2>/dev/null || true; }
trap cleanup EXIT HUP INT TERM

for pair in \
  "contract-version:$contract_version" "role:$role" "executor-id:$executor_id" \
  "command-path:$command_path" "command-version:$command_version" "model:$model" \
  "model-mode:$model_mode" \
  "probe-usage:$probe_usage" "usage:$usage" "input-mode:$input_mode" \
  "input-transport:$input_transport" "role-channel:$role_channel" \
  "schema-enforced:$schema_enforced" "output-mode:$output_mode"
do
  name="${pair%%:*}"
  value="${pair#*:}"
  printf '%s' "$value" > "$temporary_record/$name"
done
printf '%s' confirmed > "$temporary_record/complete"
valid_conclusion "$temporary_record" || exit 0

mkdir -p "$cache_root"
identity="$(printf '%s\n' "$contract_version" "$role" "$executor_id" "$command_path" "$command_version" "$model" "$probe_usage" | cksum | awk '{print $1 "-" $2}')"
destination="$cache_root/record-$identity"
if [ -e "$destination" ]; then
  if [ -d "$destination" ] && record_matches "$destination" && valid_conclusion "$destination"; then exit 0; fi
  destination="$destination-$$"
fi
mv "$temporary_record" "$destination"
trap - EXIT HUP INT TERM
