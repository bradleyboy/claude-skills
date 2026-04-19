# claude-skills

Personal Claude Code skills, synced across machines via git.

Each directory under `skills/` is a skill with a `SKILL.md` entrypoint. `install.sh` symlinks each one into `~/.claude/skills/<name>` so Claude Code discovers them.

## Install on a new machine

```sh
git clone <this-repo> ~/code/claude-skills
cd ~/code/claude-skills
./install.sh
```

Re-run `./install.sh` after adding a new skill. Pass `--force` to replace symlinks that point somewhere else.

## Add a skill

```sh
mkdir -p skills/my-skill
$EDITOR skills/my-skill/SKILL.md
./install.sh
```

Minimum `SKILL.md`:

```markdown
---
name: my-skill
description: One sentence describing when Claude should invoke this skill.
---

Instructions for the skill go here.
```

Frontmatter reference: https://code.claude.com/docs/en/skills.md

Editing an existing `SKILL.md` live-reloads. Adding a brand-new skill may require restarting Claude Code.
