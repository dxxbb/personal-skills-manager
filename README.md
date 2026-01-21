# Antigravity Skills Manager | Skills 管理器

[English](#english) | [中文](#chinese)

---

<a name="english"></a>
## 🇬🇧 English

### Background
In the era of AI Agents, "Skills" are the executable capabilities that allow an agent to perform specific tasks—like searching the web, analyzing data, or generating art. However, these skills often reside in different repositories (e.g., PAI, Anthropic, or community repos), making them hard to manage centrally.

**Antigravity Skills Manager** is a lightweight, Git-based tool designed to solve this problem. It allows you to:
1.  **Centralize**: Pull skills from multiple sources into one `skills/` directory.
2.  **Curate**: Enable only the specific skills you need (using Git Sparse Checkout) to keep your workspace clean.
3.  **Sync**: Keep everything up-to-date with a single command.

### Features
- **Multi-Source**: Support for PAI (Personal AI Infrastructure), Anthropic, and custom Git repositories.
- **Zero Duplication**: No copying files. Skills are managed via Git submodules and sparse checkouts, ensuring you're always using the "real" files from the source.
- **Config-Driven**: A simple `skills.conf` file controls which skills are active.
- **Auto-Discovery**: The tool automatically scans connected repositories and lists available skills in your config file.

### 🚀 Quick Start

1.  **Configure Sources**:
    Edit `skills.conf` to define your skill sources (repositories).
    ```ini
    [pai]
    url = https://github.com/danielmiessler/Personal_AI_Infrastructure.git
    path = pai
    branch = main
    ```

2.  **Sync & Discover**:
    Run the sync script. This will pull the repos and populate `skills.conf` with available skills.
    ```bash
    ./sync-skills.sh
    ```

3.  **Enable Skills**:
    Open `skills.conf` again. You will see a list of discovered skills (commented out). Uncomment the ones you want to use.
    ```ini
    # Available PAI Skills (auto-discovered, edit to enable/disable):
    pai-research-skill:Research
    # pai-art-skill:Art  <-- Uncomment to enable
    ```

4.  **Apply Changes**:
    Run the sync script one more time to download the enabled skills.
    ```bash
    ./sync-skills.sh
    ```

### 📂 Directory Structure

```text
skills/
├── pai/                  # PAI Skills Source (Submodule)
│   └── Packs/            # (Only enabled packs are visible here)
│       ├── pai-research-skill/
│       └── ...
├── anthropic/            # Anthropic Skills Source (Submodule)
│   └── skills/           # (Only enabled skills are visible here)
│       ├── skill-creator/
│       └── ...
├── custom/               # Directory for your own local skills
├── skills.conf           # Main Configuration File
└── sync-skills.sh        # The Magic Script
```

---

<a name="chinese"></a>
## 🇨🇳 中文说明

### 背景介绍
在 AI Agent（智能体）的时代，“技能 (Skills)” 是赋予 AI 执行特定任务（如联网搜索、数据分析、绘画等）的核心能力。然而，这些技能往往分散在不同的开源项目（如 PAI, Anthropic 官方库）中，难以统一管理和维护。

**Antigravity Skills Manager** 是一个轻量级的、基于 Git 的管理工具，旨在解决这个问题。它能帮你：
1.  **统一管理**：将来自不同源（Source）的技能汇聚在一个 `skills/` 目录下。
2.  **按需加载**：利用 Git Sparse Checkout 技术，只下载和显示你启用的技能，保持工作区整洁，避免冗余。
3.  **一键同步**：一个命令即可保持所有技能与上游仓库同步。

### 核心特性
- **多源支持**：支持配置多个技能源（如 PAI, Anthropic 或任何 Git 仓库）。
- **零冗余**：不复制文件，而是使用 Git 子模块 (Submodule) 和稀疏检出 (Sparse Checkout) 直接映射源文件。
- **配置驱动**：通过简单的 `skills.conf` 文件管理所有技能的启用/禁用。
- **自动发现**：脚本会自动扫描源仓库，发现新技能并更新到你的配置文件中。

### 🚀 快速开始

1.  **配置源 (Sources)**：
    编辑 `skills.conf` 文件，定义技能源（Git 仓库）。
    ```ini
    [pai]
    url = https://github.com/danielmiessler/Personal_AI_Infrastructure.git
    path = pai
    branch = main
    ```

2.  **同步与发现**:
    运行同步脚本。脚本会拉取代码并自动在配置文件中列出所有可用的技能。
    ```bash
    ./sync-skills.sh
    ```

3.  **启用技能**:
    再次打开 `skills.conf`。你会看到脚本自动添加的技能列表（默认注释掉）。取消注释你需要的技能。
    ```ini
    # Available PAI Skills (auto-discovered, edit to enable/disable):
    pai-research-skill:Research
    # pai-art-skill:Art  <-- 取消注释以启用此技能
    ```

4.  **应用变更**:
    再次运行同步脚本，下载并检出你刚才启用的技能。
    ```bash
    ./sync-skills.sh
    ```

### 📂 目录结构

```text
skills/
├── pai/                  # PAI 技能源目录 (Submodule)
│   └── Packs/            # (只有你启用的 Packs 会显示在这里)
│       ├── pai-research-skill/
│       └── ...
├── anthropic/            # Anthropic 技能源目录 (Submodule)
│   └── skills/           # (只有你启用的 Skills 会显示在这里)
│       ├── skill-creator/
│       └── ...
├── custom/               # 用于存放你自己的本地技能
├── skills.conf           # 主配置文件
└── sync-skills.sh        # 同步脚本
```

### 常见问题 (FAQ)

**Q: 为什么我在目录里看不到某个技能？**
A: 请检查 `skills.conf` 中该技能是否已取消注释（启用）。修改后，**必须**重新运行 `./sync-skills.sh` 才能生效。

**Q: 如何添加新的技能源？**
A: 在 `skills.conf` 中添加一个新的 `[section]`，包含 `url` 和 `path`，然后运行脚本即可。

**Q: 如果环境乱了怎么办？**
A: 你可以直接删除出问题的子目录（例如 `rm -rf pai`），然后重新运行 `./sync-skills.sh`，脚本会自动重新初始化。
