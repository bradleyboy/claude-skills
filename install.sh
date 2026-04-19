#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SRC="$REPO_DIR/skills"
SKILLS_DST="$HOME/.claude/skills"

FORCE=0
if [[ "${1:-}" == "--force" ]]; then
  FORCE=1
fi

mkdir -p "$SKILLS_DST"

skill_dirs=("$SKILLS_SRC"/*/)
if [[ ${#skill_dirs[@]} -eq 0 ]]; then
  echo "No skills found in $SKILLS_SRC. Create skills/<name>/SKILL.md and re-run."
  exit 0
fi

for skill in "${skill_dirs[@]}"; do
  name="$(basename "$skill")"
  target="$SKILLS_DST/$name"
  src="$(cd "$skill" && pwd)"

  if [[ -L "$target" ]]; then
    current="$(readlink "$target")"
    if [[ "$current" == "$src" ]]; then
      echo "ok:   $name (already linked)"
      continue
    fi
    if [[ "$FORCE" == "1" ]]; then
      rm "$target"
    else
      echo "skip: $name (symlink points to $current — rerun with --force to replace)"
      continue
    fi
  elif [[ -e "$target" ]]; then
    echo "skip: $name (exists and is not a symlink — remove manually)"
    continue
  fi

  ln -s "$src" "$target"
  echo "link: $name -> $src"
done
