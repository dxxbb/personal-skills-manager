# Skills - Sparse Checkout Management

Minimal, elegant skills management using Git sparse checkout.

## How It Works

```
skills.conf  →  sync-skills.sh  →  pai/Packs (sparse checkout)
   (config)        (script)          (only enabled skills)
```

No copying, no duplication. Just Git.

## Usage

```bash
./sync-skills.sh
```

That's it! This will:
1. Update Git repositories
2. Apply sparse checkout based on skills.conf
3. Only the enabled skills exist in pai/ and anthropic-skills/

## Enable/Disable Skills

Edit `skills.conf`:
```ini
# Enable
pai-research-skill:Research

# Disable (comment out)
# pai-council-skill:Council
```

Run: `./sync-skills.sh`

## Directory Structure

```
skills/
├── pai/                  # Sparse checkout (only enabled)
│   └── Packs/
│       ├── pai-research-skill/
│       └── ...
├── anthropic-skills/     # Sparse checkout (only enabled)
│   └── skills/
├── custom/               # Your custom skills
└── skills.conf           # Configuration
```

## Benefits

✅ **No duplication** - Skills only exist once  
✅ **Minimal disk usage** - Only checkout what you need  
✅ **Direct Git control** - No copy/sync complexity  
✅ **Clean structure** - One source of truth
