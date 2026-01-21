# Skills Configuration Management

Configuration-driven PAI Skills management using Shell scripts.

## Quick Start

```bash
# Sync skills from config
./sync-skills.sh

# Update PAI and sync
./sync-skills.sh --update-pai

# Check status
./sync-skills.sh --status
```

## Files

- `skills.conf` - Configuration (which skills to enable)
- `sync-skills.sh` - Sync script
- `pai/` - PAI Git submodule

## Configuration: `skills.conf`

Simple text format:
```
pack-name:SkillName
```

Example:
```
pai-research-skill:Research
pai-art-skill:Art
# pai-council-skill:Council  # Disabled
```

## Usage

### Sync Skills
```bash
./sync-skills.sh
```

### Update PAI First
```bash
./sync-skills.sh --update-pai
```

### Check Status
```bash
./sync-skills.sh --status
```

### Clean Removed Skills
```bash
./sync-skills.sh --clean
```

## Enable New Skill

1. Edit `skills.conf`:
   ```
   pai-council-skill:Council
   ```

2. Sync:
   ```bash
   ./sync-skills.sh
   ```

## Disable Skill

1. Comment out in `skills.conf`:
   ```
   # pai-council-skill:Council
   ```

2. Optionally clean:
   ```bash
   ./sync-skills.sh --clean
   ```

## Features

✅ Automatic backups (`.backups/`)  
✅ Preserves customizations  
✅ Creates origin metadata  
✅ Clean unused skills  
✅ Simple text config  
✅ Pure Shell (no dependencies)
