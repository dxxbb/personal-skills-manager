# Antigravity Skills Manager v2.0

A modern, repository-based skills manager for Antigravity with both CLI and TUI interfaces.

## 🎯 What is This?

This is a **skills repository manager** that helps you:
- **Centralize** skills from multiple Git sources (PAI, Anthropic, custom repos)
- **Install** skills to Antigravity's global or project directories
- **Manage** skill sources and installations with a beautiful TUI

**Key Change from v1**: This is NOT a direct symlink to Antigravity's skills directory anymore. Instead, it's a standalone repository that you use to **manage and install** skills.

## 🚀 Quick Start

### 1. First-Time Setup

```bash
cd /path/to/skills

# Sync all sources (downloads/updates skill repositories)
./manage_skills.sh sources sync

# Start the interactive TUI
./manage_skills.sh
```

### 2. Using the TUI (Interactive Mode)

Simply run:
```bash
./manage_skills.sh
```

**Modern IDE-Style Interface** with three main tabs:

#### 📦 Installed Skills
- View all currently installed skills
- **Direct selection**: Click a skill with Enter to uninstall
- ✓ icon marks installed skills
- Auto-refresh after operations

#### 🌐 Browse All Skills  
- **All-in-one view**: See all skills grouped by source
- **Status icons**: 
  - ✓ = Installed (select to uninstall)
  - ○ = Not installed (select to install)
- Install or uninstall from a single interface
- Real-time status updates
- Sync sources on demand

#### ⚙️ Settings & Sync
- View system status (sources, skills, installed count)
- Sync all sources
- Manage skill sources
- Add/remove sources

**Key Features**:
- **Direct interaction**: Select an item → Enter → Confirm → Done
- **Visual clarity**: Clear icons (✓/○) show installation status at a glance
- **Smart updates**: Lists refresh automatically after operations
- **Consistent UX**: All tabs use the same interaction pattern

### 3. Using the CLI

```bash
# List all available skills
./manage_skills.sh list

# Install skills
./manage_skills.sh install housing-price-analysis skill-creator

# Uninstall skills
./manage_skills.sh uninstall housing-price-analysis

# Manage sources
./manage_skills.sh sources list
./manage_skills.sh sources sync

# Check status
./manage_skills.sh status
```

## 📂 Directory Structure

```
skills/
├── thirdparty-skills/          # Third-party skill repositories (gitignored)
│   ├── pai/                   # PAI skills (synced from git)
│   └── anthropic/             # Anthropic skills (synced from git)
├── custom-skills/              # Your local custom skills (git tracked)
│   └── housing-price-analysis/
├── .state/                     # Runtime state (gitignored)
│   ├── installed.json         # Installation records
│   └── last_sync.json         # Sync timestamps
├── manage_skills.sh            # Main management script ⭐
├── skills.conf                 # Configuration file
└── README.md
```


## ⚙️ Configuration (`skills.conf`)

The configuration file controls sources and enabled skills:

```ini
# ========== Sources ==========
[sources.pai]
url = https://github.com/danielmiessler/Personal_AI_Infrastructure.git
branch = main
local_path = thirdparty-skills/pai
enabled = true

[sources.custom]
type = local
local_path = custom-skills

# ========== Skills ==========
[skills]
pai-research-skill = enabled
anthropic-skill-creator = enabled
custom-housing-price-analysis = enabled

# ========== Install Targets ==========
[install.global]
path = ~/.gemini/antigravity/skills
auto_install = false
```

## 🔄 Automatic Syncing

No manual sync needed! The manager automatically:
- ✅ Syncs on first run
- ✅ Syncs before install (if >1 hour since last sync)
- ✅ You can manual sync anytime: `./manage_skills.sh sources sync`

## 📦 Dependencies

### Required
- **jq** - JSON processor for state management
  ```bash
  brew install jq
  ```

### Optional
- **gum** - For the interactive TUI (the script falls back to CLI if not available)
  ```bash
  brew install gum
  ```

The script will automatically check for required dependencies on startup and provide installation instructions if anything is missing.


## 📝 Common Workflows

### Adding a New Skill Source

1. **Via CLI**:
   ```bash
   # Edit skills.conf and add:
   [sources.my-skills]
   url = https://github.com/username/my-skills.git
   branch = main
   local_path = sources/my-skills
   
   # Then sync
   ./manage_skills.sh sources sync
   ```

2. **Via TUI**: Coming soon - Add Source wizard

### Creating a Custom Skill

1. Create a directory in `custom-skills/`:
   ```bash
   mkdir -p custom-skills/my-skill
   ```

2. Add a `SKILL.md` file following Antigravity's format

3. Enable in `skills.conf`:
   ```ini
   [skills]
   custom-my-skill = enabled
   ```

4. Install:
   ```bash
   ./manage_skills.sh install my-skill
   ```

### Publishing Your Skills Collection

This repository is Git-managed, so you can:

```bash
git add skills.conf
git commit -m "Updated my skills configuration"
git push
```

The `.state/` directory is gitignored, so your installation state stays local.

## 🆚 Differences from v1

| v1 (Symlink Approach) | v2 (Repository Manager) |
|----------------------|------------------------|
| Direct symlink to system | Standalone repository |
| Always in sync | Install/update workflow |
| One global location only | Global + project installs |
| Shell script only | TUI + CLI |
| Hard to version control | Git-friendly |

## 🐛 Troubleshooting

**Q: `./manage_skills.sh list` shows no skills**
A: Run `./manage_skills.sh sources sync` first to download skills

**Q: `./manage_skills.sh list` shows missing skills (e.g. only 1 skill for Anthropic)**
A: This happens if the git repository was cloned with sparse-checkout. 
Fix: Delete the source directory and re-sync:
```bash
rm -rf thirdparty-skills/anthropic
./manage_skills.sh sources sync
```

**Q: Where are skills installed?**
A: By default: `~/.gemini/antigravity/skills` (check with `./manage_skills.sh status`)

**Q: Can I reset everything?**
A: Yes:
```bash
rm -rf .state/
rm -rf ~/.gemini/antigravity/skills/*
./manage_skills.sh sources sync
```

## 📄 License

This skills manager is open source. Individual skills retain their original licenses.

---

Made with ❤️ for the Antigravity community
