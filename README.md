# Antigravity Skills Repository

Personal collection of AI Agent Skills for Google Antigravity IDE.

## Structure

- `pai/` - PAI official repository (Git submodule)
- `.gitignore` - Controls which PAI skills are loaded
- Custom skills in their own directories

## Enabled PAI Skills

Currently enabled (via .gitignore):
- ✅ Research - Multi-source research assistant
- ✅ FirstPrinciples - First principles analysis
- ✅ Prompting - Meta-prompting system
- ✅ Art - Image generation
- ✅ Browser - Browser automation

## Managing Skills

### Enable a new PAI Skill

Edit `.gitignore` and add:
```
!pai/Packs/pai-skillname-skill/src/skills/
```

### Disable a PAI Skill

Remove the `!` line from `.gitignore`

### Create custom Skill

Create a new directory with `SKILL.md`:
```bash
mkdir MyCustomSkill
# Create MyCustomSkill/SKILL.md
```

### Customize a PAI Skill

1. Copy from `pai/` to top level
2. Remove the `!` line from `.gitignore` for that skill
3. Modify as needed

## Update PAI

```bash
git submodule update --remote pai
git commit -am "Update PAI to latest"
```

## Setup Date

- Initialized: 2026-01-21
- PAI Version: Latest (main branch)
