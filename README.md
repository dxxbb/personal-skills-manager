# Antigravity Skills Manager

A powerful, Git-based system to manage AI skills from multiple sources (PAI, Anthropic, Custom) with zero duplication.

## 🚀 Quick Start

1. **Configure**: Edit `skills.conf` to enable skills.
   ```ini
   # Add your sources
   [pai]
   path = pai
   
   # Enable specific skills (uncomment)
   pai-research-skill:Research
   ```

2. **Sync**: Run the sync script.
   ```bash
   ./sync-skills.sh
   ```

3. **Done**: Skills are now available in `pai/` and `anthropic/`.

## ✨ Features

- **Multi-Source**: Manage skills from PAI, Anthropic, or any Git repo.
- **Zero Duplication**: Uses **Git Sparse Checkout** to only check out the enabled skills. No copying, no wasted disk space.
- **Config-Driven**: Simple `skills.conf` file to control everything.
- **Automated**: One command to update repos, manage config, and sync skills.
- **Clean**: Disabled skills are automatically removed.

## 📂 Directory Structure

```text
skills/
├── pai/                  # PAI Skills (Sparse Checkout)
│   └── Packs/
│       ├── pai-research-skill/
│       └── ...
├── anthropic/            # Anthropic Skills (Sparse Checkout)
│   └── skills/
│       ├── skill-creator/
│       └── ...
├── custom/               # Your Custom Skills (Local)
├── skills.conf           # Main Configuration File
└── sync-skills.sh        # Sync Script
```

## 🛠️ Configuration (`skills.conf`)

The configuration file supports multiple sources. Each source has:
- `url`: Git repository URL
- `path`: Local submodule path
- `branch`: Git branch to track

**Example:**

```ini
[pai]
url = https://github.com/danielmiessler/Personal_AI_Infrastructure.git
path = pai
branch = main

# Enabled Skills:
pai-research-skill:Research
```

## 📦 How It Works

1. **Update**: Pulls latest changes from all Git submodules.
2. **Discover**: Scans repositories for available skills (e.g. `SKILL.md`).
3. **Configure**: Updates `skills.conf` with newly discovered skills (commented out).
4. **Checkout**: Applies Git Sparse Checkout to only bring in the skills you enabled.

## ❓ Troubleshooting

**Q: A skill is enabled in config but missing in directory.**
A: Check for leading/trailing spaces in `skills.conf`. Run `./sync-skills.sh` again to apply changes.

**Q: How do I add a new skill source?**
A: Add a new section `[source-name]` in `skills.conf` with `url` and `path`. Run `./sync-skills.sh` to initialize.

**Q: How to reset?**
A: If things get messy, you can delete the submodule directory (e.g. `rm -rf pai`) and run `./sync-skills.sh` to re-initialize.
