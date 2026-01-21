# Skills - Multi-Source Management

Manage skills from multiple Git repositories.

## Quick Start

```bash
# Sync all enabled skills (auto-updates repos)
./sync-skills.sh

# List available skills
./sync-skills.sh --list
```

## Configuration: `skills.conf`

```ini
[pai]
url = https://github.com/danielmiessler/Personal_AI_Infrastructure.git
path = pai

# Comment/uncomment to enable/disable
pai-research-skill:Research
# pai-council-skill:Council  # Disabled
```

## Usage

### Sync enabled skills
```bash
./sync-skills.sh
```
This will:
1. Update all Git submodules
2. Sync all enabled skills

### List available skills
```bash
./sync-skills.sh --list
```

### Enable/disable skills
1. Edit `skills.conf`
2. Comment out to disable: `# pai-council-skill:Council`
3. Uncomment to enable: `pai-council-skill:Council`
4. Run: `./sync-skills.sh`

## Directory Structure

```
skills/
├── pai-skills/          # Synced from PAI
├── anthropic-skills/    # Synced from Anthropic
├── custom/              # Your custom skills
├── pai/                 # PAI submodule (auto-managed)
└── anthropic-skills/    # Anthropic submodule (auto-managed)
```

## Add New Source

Edit `skills.conf`:
```ini
[mysource]
url = https://github.com/user/repo.git
path = mysource

# Skills auto-discovered
```
