# Skills - Fully Automated Management

One-command sync for all your skills.

## Quick Start

```bash
./sync-skills.sh
```

This automatically:
1. ✅ Updates all Git repos
2. ✅ Discovers available skills
3. ✅ Updates `skills.conf`
4. ✅ Syncs enabled skills
5. ✅ Removes disabled skills

## Usage

### Enable a skill

Edit `skills.conf`:
```ini
# Before (disabled)
# pdf:pdf

# After (enabled)
pdf:pdf
```

Run: `./sync-skills.sh`

### Disable a skill

Edit `skills.conf`:
```ini
# Before (enabled)
pdf:pdf

# After (disabled)
# pdf:pdf
```

Run: `./sync-skills.sh`

The disabled skill will be removed automatically.

## That's it!

Just edit `skills.conf` and run `./sync-skills.sh`. Everything else is automatic.
