#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: bash install.sh [--agent all|codex|claude|antigravity] [--home DIR] [--replace]

Install the colab skill for all three agents by default.
Use --home DIR to stage the default directory layout under another directory.
Use --replace to update a different existing copy and save a backup.
EOF
}

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

agent=all
install_home=
replace=false
while (($#)); do
  case "$1" in
    --agent)
      (($# >= 2)) || die "--agent requires a value."
      agent=$2
      shift
      ;;
    --home)
      (($# >= 2)) && [[ "$2" == /* ]] || die "--home requires an absolute path."
      install_home=$2
      shift
      ;;
    --replace) replace=true ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown argument: $1. See --help." ;;
  esac
  shift
done

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
skill_source="$repo_dir/skills/colab/SKILL.md"
[[ -s "$skill_source" ]] || die "Missing skill file: $skill_source"

if [[ -n "$install_home" ]]; then
  codex_config="$install_home/.codex"
  claude_config="$install_home/.claude"
else
  install_home=${HOME:?HOME must be set}
  codex_config=${CODEX_HOME:-$install_home/.codex}
  claude_config=${CLAUDE_CONFIG_DIR:-$install_home/.claude}
fi
codex_dir="$install_home/.agents/skills/colab"
codex_legacy_dir="$codex_config/skills/colab"
if [[ ! -e "$codex_dir/SKILL.md" && ! -L "$codex_dir/SKILL.md" &&
      -f "$codex_legacy_dir/SKILL.md" ]]; then
  codex_dir=$codex_legacy_dir
fi
claude_dir="$claude_config/skills/colab"
antigravity_dir="$install_home/.gemini/config/skills/colab"

case "$agent" in
  all) targets=("$codex_dir" "$claude_dir" "$antigravity_dir") ;;
  codex) targets=("$codex_dir") ;;
  claude) targets=("$claude_dir") ;;
  antigravity) targets=("$antigravity_dir") ;;
  *) die "Unknown agent: $agent. See --help." ;;
esac

check_destination() {
  local dir=$1
  local target="$dir/SKILL.md"
  if [[ -L "$dir" || -L "$target" ]]; then
    die "Symbolic link at installation path: $target"
  fi
  if [[ -e "$dir" && ! -d "$dir" ]] || [[ -e "$target" && ! -f "$target" ]]; then
    die "Installation path has an unexpected file type: $target"
  fi
  if [[ -f "$target" && "$replace" == false ]] && ! cmp -s "$skill_source" "$target"; then
    die "A different skill exists at $target. Rerun with --replace to save a backup and update it."
  fi
}

install_skill() (
  local dir=$1
  local target="$dir/SKILL.md"
  local staged backup
  check_destination "$dir"
  if [[ -f "$target" ]] && cmp -s "$skill_source" "$target"; then
    printf 'Already up to date: %s\n' "$target"
    return
  fi

  mkdir -p -- "$dir"
  staged=$(mktemp "$dir/.SKILL.md.XXXXXXXX")
  trap 'rm -f -- "$staged"' EXIT
  cp -- "$skill_source" "$staged"
  if [[ "$replace" == true && -f "$target" ]]; then
    backup=$(mktemp "$dir/SKILL.md.backup.XXXXXXXX")
    if ! cp -p -- "$target" "$backup"; then
      rm -f -- "$backup"
      die "Could not back up $target."
    fi
    printf 'Backup saved: %s\n' "$backup"
    mv -f -- "$staged" "$target"
  else
    ln -- "$staged" "$target"
  fi
  printf 'Installed: %s\n' "$target"
)

for dir in "${targets[@]}"; do
  check_destination "$dir"
done
for dir in "${targets[@]}"; do
  install_skill "$dir"
done
