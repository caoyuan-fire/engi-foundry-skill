#!/bin/sh

set -eu

usage() {
  echo "Usage: init.sh init|check [--project-root PATH]" >&2
}

command_name="${1:-}"
if [ "$#" -gt 0 ]; then
  shift
fi
project_root="."

while [ "$#" -gt 0 ]; do
  case "$1" in
    --project-root)
      [ "$#" -ge 2 ] || { usage; exit 2; }
      project_root="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done

case "$command_name" in
  init|check) ;;
  *) usage; exit 2 ;;
esac

if [ ! -d "$project_root" ]; then
  echo "status: blocked"
  echo "project root is not a directory: $project_root" >&2
  exit 1
fi

project_root="$(cd "$project_root" && pwd -P)"
script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
skill_root="$(dirname "$script_dir")"
workspace_template="$skill_root/references/workspace.md"
template_root="$skill_root/references/templates"
root_config="$project_root/engifoundry.config.json"
data_root="$project_root/.engifoundry"

core_directories=".engifoundry .engifoundry/templates"
core_files=".engifoundry/workspace.md .engifoundry/initialization.json .engifoundry/templates/handoff.md engifoundry.config.json"

check_scaffold() {
  errors=0
  for relative in $core_directories; do
    if [ ! -d "$project_root/$relative" ]; then
      echo "missing directory: $project_root/$relative" >&2
      errors=1
    fi
  done
  for relative in $core_files; do
    if [ ! -f "$project_root/$relative" ] || [ ! -s "$project_root/$relative" ]; then
      echo "missing or empty file: $project_root/$relative" >&2
      errors=1
    fi
  done
  if [ -f "$data_root/initialization.json" ] &&
      ! grep -Eq '"status"[[:space:]]*:[[:space:]]*"complete"' "$data_root/initialization.json"; then
    echo "initialization is not complete: $data_root/initialization.json" >&2
    errors=1
  fi
  return "$errors"
}

if [ "$command_name" = "check" ]; then
  if check_scaffold; then
    echo "status: ok"
    exit 0
  fi
  echo "status: failed"
  exit 1
fi

staging="$project_root/.engifoundry-init.lock"
if ! mkdir "$staging"; then
  echo "status: blocked"
  exit 1
fi
created_directories=""
installed_files=""
committed=0
cleanup() {
  if [ "$committed" -ne 1 ]; then
    for relative in $installed_files; do
      rm -f "$project_root/$relative"
    done
    for relative in $created_directories; do
      rmdir "$project_root/$relative" 2>/dev/null || :
    done
  fi
  rm -rf "$staging"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

if [ -f "$root_config" ] && check_scaffold 2>/dev/null; then
  echo "status: ok"
  exit 0
fi

for relative in $core_directories; do
  path="$project_root/$relative"
  if [ -L "$path" ] || { [ -e "$path" ] && [ ! -d "$path" ]; }; then
    echo "status: blocked"
    echo "path already exists: $path" >&2
    exit 1
  fi
done
for relative in $core_files; do
  path="$project_root/$relative"
  if [ -e "$path" ] || [ -L "$path" ]; then
    echo "status: blocked"
    echo "path already exists: $path" >&2
    exit 1
  fi
done

for template in \
  "$workspace_template" \
  "$template_root/engifoundry.config.json" \
  "$template_root/initialization.json" \
  "$template_root/handoff.md"
do
  if [ ! -s "$template" ]; then
    echo "status: failed"
    echo "missing or empty template: $template" >&2
    exit 1
  fi
done

mkdir -p "$staging/.engifoundry/templates"
cp "$workspace_template" "$staging/.engifoundry/workspace.md"
cp "$template_root/initialization.json" "$staging/.engifoundry/initialization.json"
cp "$template_root/handoff.md" "$staging/.engifoundry/templates/handoff.md"
cp "$template_root/engifoundry.config.json" "$staging/engifoundry.config.json"

for relative in $core_directories; do
  if [ ! -d "$project_root/$relative" ]; then
    mkdir "$project_root/$relative"
    created_directories="$relative $created_directories"
  fi
done

for relative in $core_files; do
  mv "$staging/$relative" "$project_root/$relative"
  installed_files="$relative $installed_files"
done

if ! check_scaffold; then
  echo "status: failed"
  exit 1
fi
committed=1
echo "status: ok"
