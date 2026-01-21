# Skills Directory - Organized by Source

Skills are organized by their source for clarity and maintainability.

## Directory Structure

```
skills/
├── pai-skills/          # Skills from PAI (synced via script)
│   ├── Research/
│   ├── FirstPrinciples/
│   ├── Prompting/
│   ├── Art/
│   └── Browser/
├── anthropic/           # Anthropic official skills
│   └── skill-creator/
├── custom/              # Your custom skills
│   └── (create here)
├── pai/                 # PAI Git submodule (reference)
├── skills.conf          # Configuration
└── sync-skills.sh       # Sync script
```

## Management

### Sync PAI Skills
```bash
./sync-skills.sh              # Sync to pai-skills/
./sync-skills.sh --update-pai # Update PAI first
./sync-skills.sh --status     # Check status
```

### Add Custom Skill
```bash
mkdir -p custom/MySkill
# Create custom/MySkill/SKILL.md
```

### Enable New PAI Skill
1. Edit `skills.conf`:
   ```
   pai-council-skill:Council
   ```
2. Run: `./sync-skills.sh`
3. New skill appears in `pai-skills/Council/`

## Benefits

✅ **Clear Organization**: Know where each skill comes from  
✅ **Easy Updates**: `./sync-skills.sh` updates all PAI skills  
✅ **Multiple Sources**: Support PAI, Anthropic, and custom  
✅ **No Conflicts**: Different sources in different directories
