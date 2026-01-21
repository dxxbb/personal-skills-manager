# Skills Directory - Multi-Source Management

Manage skills from multiple Git repositories with auto-discovery and selective syncing.

## Directory Structure

```
skills/
├── pai-skills/          # Synced from PAI
├── anthropic-skills/    # Synced from Anthropic  
├── custom/              # Your custom skills
├── pai/                 # PAI submodule (auto-managed)
├── anthropic-skills/    # Anthropic submodule (auto-managed)
├── skills.conf          # Configuration (what to sync)
└── sync-skills.sh       # Sync script
```

## Configuration: `skills.conf`

Supports multiple skill sources:

```ini
[pai]
url = https://github.com/danielmiessler/Personal_AI_Infrastructure.git
path = pai

# Enable/disable skills by commenting:
pai-research-skill:Research
# pai-council-skill:Council  # Disabled
```

## Usage

### Sync enabled skills
```bash
./sync-skills.sh
```

### Update repos and sync
```bash
./sync-skills.sh --update-all
```

### Discover all available skills
```bash
./sync-skills.sh --discover
```

## Enable/Disable Skills

1. Edit `skills.conf`
2. Uncomment to enable, comment to disable:
   ```
   pai-council-skill:Council     # Enabled
   # pai-agents-skill:Agents      # Disabled
   ```
3. Run `./sync-skills.sh`

## Add New Source

Add to `skills.conf`:
```ini
[mysource]
url = https://github.com/user/skills-repo.git
path = mysource-skills

# Skills will be auto-discovered
```

## Benefits

✅ **Multi-Source**: Support PAI, Anthropic, and any Git repo  
✅ **Auto-Discovery**: Automatically finds available skills  
✅ **Selective Sync**: Only sync what you need  
✅ **Simple Config**: Comment/uncomment to enable/disable  
✅ **Git Managed**: Everything version controlled
