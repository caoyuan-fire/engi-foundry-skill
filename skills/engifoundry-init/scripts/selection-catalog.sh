#!/bin/sh

set -eu

usage() {
  echo "Usage: selection-catalog.sh list --output-root PATH | store --executor-id ID --label LABEL --command COMMAND --command-path PATH --command-version VERSION --model MODEL --usage USAGE --original-description TEXT" >&2
}

action="${1:-}"
[ "$#" -eq 0 ] || shift
output_root=""
executor_id=""
label=""
command_name=""
command_path=""
command_version=""
model=""
selection_usage=""
original_description=""
schema_version="1"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --output-root) output_root="${2:-}"; shift 2 ;;
    --executor-id) executor_id="${2:-}"; shift 2 ;;
    --label) label="${2:-}"; shift 2 ;;
    --command) command_name="${2:-}"; shift 2 ;;
    --command-path) command_path="${2:-}"; shift 2 ;;
    --command-version) command_version="${2:-}"; shift 2 ;;
    --model) model="${2:-}"; shift 2 ;;
    --usage) selection_usage="${2:-}"; shift 2 ;;
    --original-description) original_description="${2:-}"; shift 2 ;;
    *) usage; exit 2 ;;
  esac
done

case "$action" in list|store) ;; *) usage; exit 2 ;; esac

if [ -n "${ENGIFOUNDRY_USER_DATA_DIR:-}" ]; then
  application_root="$ENGIFOUNDRY_USER_DATA_DIR"
elif [ "$(uname -s 2>/dev/null || printf unknown)" = Darwin ]; then
  application_root="${HOME:?}/Library/Application Support/EngiFoundry"
else
  application_root="${XDG_DATA_HOME:-${HOME:?}/.local/share}/engifoundry"
fi
catalog_root="$application_root/selections/v1"

read_field() {
  record="$1"; name="$2"
  [ -f "$record/$name" ] && [ ! -L "$record/$name" ] || return 1
  cat "$record/$name"
}

valid_single_line() {
  value="$1"
  [ -n "$value" ] && \
    [ "$(printf '%s\n' "$value" | wc -l | tr -d ' ')" -eq 1 ] && \
    ! printf '%s' "$value" | LC_ALL=C grep -q '[[:cntrl:]]'
}

valid_record() {
  record="$1"
  [ "$(read_field "$record" complete 2>/dev/null || true)" = confirmed ] || return 1
  [ "$(read_field "$record" schema-version 2>/dev/null || true)" = "$schema_version" ] || return 1
  record_id="$(read_field "$record" executor-id 2>/dev/null || true)"
  record_label="$(read_field "$record" label 2>/dev/null || true)"
  record_command="$(read_field "$record" command 2>/dev/null || true)"
  record_path="$(read_field "$record" command-path 2>/dev/null || true)"
  record_version="$(read_field "$record" command-version 2>/dev/null || true)"
  record_model="$(read_field "$record" model 2>/dev/null || true)"
  record_usage="$(read_field "$record" usage 2>/dev/null || true)"
  record_original="$(read_field "$record" original-description 2>/dev/null || true)"
  valid_single_line "$record_id" && valid_single_line "$record_label" && \
    valid_single_line "$record_command" && valid_single_line "$record_path" && \
    valid_single_line "$record_version" && valid_single_line "$record_usage" || return 1
  if [ -n "$record_original" ]; then valid_single_line "$record_original" || return 1; fi
  printf '%s' "$record_id" | grep -Eq '^[A-Za-z0-9._:/+@-]+$' || return 1
  printf '%s' "$record_command" | grep -Eq '^[A-Za-z0-9._:/+@-]+$' || return 1
  if [ -n "$record_model" ]; then printf '%s' "$record_model" | grep -Eq '^[A-Za-z0-9._:/+@-]+$' || return 1; fi
  printf '%s' "$record_usage" | grep -Fq '{prompt}' || return 1
}

write_field() {
  directory="$1"; name="$2"; value="$3"
  printf '%s' "$value" > "$directory/$name"
}

if [ "$action" = list ]; then
  [ -n "$output_root" ] || { usage; exit 2; }
  if [ -e "$output_root" ]; then find "$output_root" -depth -mindepth 1 -delete; fi
  mkdir -p "$output_root"
  count=0
  [ -d "$catalog_root" ] || exit 0
  for record in "$catalog_root"/selection-*; do
    [ -d "$record" ] && [ ! -L "$record" ] || continue
    valid_record "$record" || continue
    count=$((count + 1))
    destination="$output_root/candidate-$count"
    mkdir "$destination"
    for name in executor-id label command command-path command-version model usage original-description; do
      write_field "$destination" "$name" "$(read_field "$record" "$name" 2>/dev/null || true)"
    done
  done
  exit 0
fi

[ -n "$executor_id" ] && [ -n "$label" ] && [ -n "$command_name" ] && \
  [ -n "$command_path" ] && [ -n "$command_version" ] && [ -n "$selection_usage" ] || { usage; exit 2; }

temporary_record="${TMPDIR:-/tmp}/engifoundry-selection.$$.tmp"
counter=0
while [ -e "$temporary_record" ]; do
  counter=$((counter + 1))
  temporary_record="${TMPDIR:-/tmp}/engifoundry-selection.$$.$counter.tmp"
done
umask 077
mkdir "$temporary_record"
cleanup() { [ ! -d "$temporary_record" ] || find "$temporary_record" -depth -mindepth 1 -delete; rmdir "$temporary_record" 2>/dev/null || true; }
trap cleanup EXIT HUP INT TERM

write_field "$temporary_record" schema-version "$schema_version"
write_field "$temporary_record" executor-id "$executor_id"
write_field "$temporary_record" label "$label"
write_field "$temporary_record" command "$command_name"
write_field "$temporary_record" command-path "$command_path"
write_field "$temporary_record" command-version "$command_version"
write_field "$temporary_record" model "$model"
write_field "$temporary_record" usage "$selection_usage"
write_field "$temporary_record" original-description "$original_description"
write_field "$temporary_record" complete confirmed
valid_record "$temporary_record" || exit 0

mkdir -p "$catalog_root"
identity="$(printf '%s\n' "$executor_id" "$command_name" "$model" "$selection_usage" | cksum | awk '{print $1 "-" $2}')"
destination="$catalog_root/selection-$identity"
if [ -e "$destination" ]; then
  if [ -d "$destination" ] && valid_record "$destination"; then
    unlink "$destination/complete"
    for name in schema-version executor-id label command command-path command-version model usage original-description; do
      temporary_field="$destination/$name.tmp.$$"
      cat "$temporary_record/$name" > "$temporary_field"
      mv "$temporary_field" "$destination/$name"
    done
    cat "$temporary_record/complete" > "$destination/complete"
    exit 0
  fi
  destination="$destination-$$"
fi
mv "$temporary_record" "$destination"
trap - EXIT HUP INT TERM
