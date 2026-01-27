#!/usr/bin/env bash

# Antigravity Skills Manager v2.0
# A repository-based skills manager with TUI and CLI support

set -eo pipefail

# ============================================================================
# Configuration
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/skills.conf"
STATE_DIR="${SCRIPT_DIR}/.state"
SOURCES_DIR="${SCRIPT_DIR}/thirdparty-skills"
INSTALLED_STATE="${STATE_DIR}/installed.json"
SYNC_STATE="${STATE_DIR}/last_sync.json"

# Default installation paths
GLOBAL_INSTALL_PATH="${HOME}/.gemini/antigravity/skills"

# Colors
COLOR_RESET='\033[0m'
COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[0;33m'
COLOR_BLUE='\033[0;34m'
COLOR_CYAN='\033[0;36m'

# ============================================================================
# Utility Functions
# ============================================================================

log_info() {
    echo -e "${COLOR_CYAN}ℹ️  $*${COLOR_RESET}"
}

log_success() {
    echo -e "${COLOR_GREEN}✓ $*${COLOR_RESET}"
}

log_warn() {
    echo -e "${COLOR_YELLOW}⚠️  $*${COLOR_RESET}"
}

log_error() {
    echo -e "${COLOR_RED}❌ $*${COLOR_RESET}" >&2
}

check_gum_available() {
    command -v gum >/dev/null 2>&1
}

check_dependencies() {
    local missing_deps=()
    
    # Check for required dependencies
    if ! command -v jq >/dev/null 2>&1; then
        missing_deps+=("jq")
    fi
    
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        log_error "Missing required dependencies: ${missing_deps[*]}"
        echo ""
        echo "Please install the missing dependencies:"
        for dep in "${missing_deps[@]}"; do
            case "$dep" in
                jq)
                    echo "  brew install jq"
                    ;;
            esac
        done
        echo ""
        return 1
    fi
    
    return 0
}


ensure_state_dir() {
    mkdir -p "${STATE_DIR}"
    [[ -f "${INSTALLED_STATE}" ]] || echo '{"global":{"path":"","skills":{}},"projects":{}}' > "${INSTALLED_STATE}"
    [[ -f "${SYNC_STATE}" ]] || echo '{}' > "${SYNC_STATE}"
}

# ============================================================================
# Configuration Parsing
# ============================================================================

parse_config() {
    local section=""
    local key=""
    local value=""
    
    while IFS= read -r line; do
        # Skip comments and empty lines
        [[ "$line" =~ ^[[:space:]]*# ]] && continue
        [[ -z "${line// }" ]] && continue
        
        # Section header
        if [[ "$line" =~ ^\[(.*)\]$ ]]; then
            section="${BASH_REMATCH[1]}"
            continue
        fi
        
        # Key-value pair
        if [[ "$line" =~ ^([^=]+)=(.*)$ ]]; then
            key="${BASH_REMATCH[1]// /}"
            value="${BASH_REMATCH[2]}"
            value="${value#"${value%%[![:space:]]*}"}" # trim leading
            value="${value%"${value##*[![:space:]]}"}" # trim trailing
            
            echo "${section}|${key}|${value}"
        fi
    done < "${CONFIG_FILE}"
}

get_sources() {
    local sources=""
    while IFS='|' read -r section key value; do
        if [[ "$section" =~ ^sources\. ]]; then
            local source_name="${section#sources.}"
            if [[ "$key" == "url" ]] || [[ "$key" == "type" ]]; then
                # Add to sources list if not already present
                if ! echo "$sources" | grep -q "^${source_name}$"; then
                    sources="${sources}${source_name}"$'\n'
                fi
            fi
        fi
    done < <(parse_config)
    
    echo "$sources" | grep -v '^$' | sort -u
}

get_source_config() {
    local source_name="$1"
    local config_key="$2"
    local default_value="${3:-}"
    
    while IFS='|' read -r section key value; do
        if [[ "$section" == "sources.${source_name}" ]] && [[ "$key" == "$config_key" ]]; then
            echo "$value"
            return 0
        fi
    done < <(parse_config)
    
    echo "$default_value"
}

get_enabled_skills() {
    while IFS='|' read -r section key value; do
        if [[ "$section" == "skills" ]] && [[ "$value" == "enabled" ]]; then
            echo "$key"
        fi
    done < <(parse_config)
}

# ============================================================================
# Source Management Functions
# ============================================================================

cmd_sources_list() {
    log_info "Configured Skill Sources:"
    echo ""
    
    while IFS= read -r source; do
        local url=$(get_source_config "$source" "url")
        local type=$(get_source_config "$source" "type" "git")
        local local_path=$(get_source_config "$source" "local_path" "thirdparty-skills/${source}")
        local enabled=$(get_source_config "$source" "enabled" "true")
        
        local status_icon="✓"
        [[ "$enabled" == "false" ]] && status_icon="○"
        
        echo -e "${COLOR_GREEN}${status_icon}${COLOR_RESET} ${COLOR_CYAN}${source}${COLOR_RESET}"
        
        if [[ "$type" == "local" ]]; then
            echo "   Type: Local"
        else
            echo "   URL: ${url}"
        fi
        
        echo "   Path: ${local_path}"
        
        # Count skills in this source - count actual SKILL.md files in the repository
        local skill_count=0
        if [[ -d "${SCRIPT_DIR}/${local_path}" ]]; then
            skill_count=$(find "${SCRIPT_DIR}/${local_path}" -name "SKILL.md" -type f 2>/dev/null | wc -l | tr -d ' ')
        fi
        echo "   Skills: ${skill_count}"
        
        echo ""
    done < <(get_sources)
}

cmd_sources_sync() {
    log_info "Syncing all sources..."
    
    while IFS= read -r source; do
        local url=$(get_source_config "$source" "url")
        local type=$(get_source_config "$source" "type" "git")
        local local_path=$(get_source_config "$source" "local_path" "thirdparty-skills/${source}")
        local branch=$(get_source_config "$source" "branch" "main")
        local enabled=$(get_source_config "$source" "enabled" "true")
        
        [[ "$enabled" == "false" ]] && continue
        
        local full_path="${SCRIPT_DIR}/${local_path}"
        
        if [[ "$type" == "local" ]]; then
            log_info "Skipping local source: ${source}"
            continue
        fi
        
        log_info "Syncing ${source}..."
        
        if [[ -d "${full_path}/.git" ]]; then
            ( cd "${full_path}" && git pull origin "${branch}" 2>&1 ) || log_warn "Failed to sync ${source}"
        elif [[ -d "${full_path}" ]] && [[ -z "$(ls -A "${full_path}")" ]]; then
            # Directory exists but is empty
            rmdir "${full_path}"
            log_info "Cloning ${source}..."
            mkdir -p "$(dirname "${full_path}")"
            git clone --branch "${branch}" "${url}" "${full_path}" 2>&1 || log_warn "Failed to clone ${source}"
        elif [[ -d "${full_path}" ]]; then
            # Directory exists and has content but no .git
            log_warn "${source} exists but is not a git repository. Initializing..."
            ( cd "${full_path}" && git init && git remote add origin "${url}" && git fetch && git checkout -t "origin/${branch}" 2>&1 ) || log_warn "Failed to initialize ${source}"
        else
            log_info "Cloning ${source}..."
            mkdir -p "$(dirname "${full_path}")"
            git clone --branch "${branch}" "${url}" "${full_path}" 2>&1 || log_warn "Failed to clone ${source}"
        fi
    done < <(get_sources)
    
    # Update sync timestamp
    echo "{\"last_sync\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"}" > "${SYNC_STATE}"
    
    log_success "All sources synced!"
}

# ============================================================================
# Skills Discovery Functions
# ============================================================================

discover_skills() {
    local source_filter="${1:-}"
    local show_installed_only="${2:-false}"
    
    # Get installed skills as a string list
    local installed_skills=""
    if [[ -f "${INSTALLED_STATE}" ]]; then
        installed_skills=$(jq -r '.global.skills | keys[]' "${INSTALLED_STATE}" 2>/dev/null || true)
    fi
    
    while IFS= read -r source; do
        [[ -n "$source_filter" ]] && [[ "$source" != "$source_filter" ]] && continue
        
        local local_path=$(get_source_config "$source" "local_path" "thirdparty-skills/${source}")
        local full_path="${SCRIPT_DIR}/${local_path}"
        
        [[ ! -d "$full_path" ]] && continue
        
        # Find all SKILL.md files
        while IFS= read -r skill_file; do
            local skill_dir=$(dirname "$skill_file")
            
            # Try to extract skill name from SKILL.md frontmatter
            local skill_name=$(grep -m 1 '^name:' "$skill_file" 2>/dev/null | sed 's/^name: *//' | tr -d '\r')
            
            # Fallback to directory basename if no name in frontmatter
            if [[ -z "$skill_name" ]]; then
                skill_name=$(basename "$skill_dir")
            fi
            
            # Check if skill is installed
            local is_installed="false"
            if echo "$installed_skills" | grep -q "^${skill_name}$"; then
                is_installed="true"
            fi
            
            # Skip if filtering for installed only and not installed
            if [[ "$show_installed_only" == "true" ]] && [[ "$is_installed" == "false" ]]; then
                continue
            fi
            
            echo "${source}|${skill_name}|${skill_dir}"
        done < <(find "$full_path" -name "SKILL.md" -type f 2>/dev/null)
    done < <(get_sources)
}

# ============================================================================
# Installation Functions
# ============================================================================

cmd_install() {
    local skill_names=("$@")
    local install_path="${GLOBAL_INSTALL_PATH}"
    
    if [[ ${#skill_names[@]} -eq 0 ]]; then
        log_error "No skills specified. Usage: $0 install <skill-name> [<skill-name> ...]"
        return 1
    fi
    
    # Auto-sync before install
    check_and_auto_sync
    
    mkdir -p "${install_path}"
    
    for skill_name in "${skill_names[@]}"; do
        log_info "Installing ${skill_name}..."
        
        # Find the skill
        local found=false
        while IFS='|' read -r source name path; do
            if [[ "$name" == "$skill_name" ]]; then
                found=true
                
                # Copy skill to install path
                local dest="${install_path}/${skill_name}"
                rsync -a --delete "${path}/" "${dest}/" || {
                    log_error "Failed to install ${skill_name}"
                    continue
                }
                
                # Update installed state
                update_installed_state "${skill_name}" "${path}" "global"
                
                log_success "Installed ${skill_name} to ${install_path}"
                break
            fi
        done < <(discover_skills)
        
        if [[ "$found" == "false" ]]; then
            log_error "Skill not found: ${skill_name}"
        fi
    done
}

cmd_uninstall() {
    local skill_names=("$@")
    local install_path="${GLOBAL_INSTALL_PATH}"
    
    if [[ ${#skill_names[@]} -eq 0 ]]; then
        log_error "No skills specified. Usage: $0 uninstall <skill-name> [<skill-name> ...]"
        return 1
    fi
    
    for skill_name in "${skill_names[@]}"; do
        local dest="${install_path}/${skill_name}"
        
        if [[ ! -d "$dest" ]]; then
            log_warn "Skill not installed: ${skill_name}"
            continue
        fi
        
        log_info "Uninstalling ${skill_name}..."
        rm -rf "$dest"
        
        # Update state
        remove_from_installed_state "${skill_name}" "global"
        
        log_success "Uninstalled ${skill_name}"
    done
}

# ============================================================================
# State Management
# ============================================================================

update_installed_state() {
    local skill_name="$1"
    local source_path="$2"
    local scope="${3:-global}"
    
    local install_path="${GLOBAL_INSTALL_PATH}"
    
    local timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    
    # Update JSON state (simplified - in production use jq properly)
    jq --arg path "$install_path" \
       --arg skill "$skill_name" \
       --arg source "$source_path" \
       --arg time "$timestamp" \
       '.global.path = $path | .global.skills[$skill] = {"source": $source, "installed_at": $time}' \
       "${INSTALLED_STATE}" > "${INSTALLED_STATE}.tmp" && mv "${INSTALLED_STATE}.tmp" "${INSTALLED_STATE}"
}

remove_from_installed_state() {
    local skill_name="$1"
    local scope="${2:-global}"
    
    jq --arg skill "$skill_name" \
       'del(.global.skills[$skill])' \
       "${INSTALLED_STATE}" > "${INSTALLED_STATE}.tmp" && mv "${INSTALLED_STATE}.tmp" "${INSTALLED_STATE}"
}

check_and_auto_sync() {
    # Check if we need to auto-sync (>1 hour since last sync)
    if [[ ! -f "${SYNC_STATE}" ]]; then
        log_info "First run, syncing sources..."
        cmd_sources_sync
        return
    fi
    
    local last_sync=$(jq -r '.last_sync // ""' "${SYNC_STATE}" 2>/dev/null)
    
    if [[ -z "$last_sync" ]]; then
        log_info "No sync history, syncing sources..."
        cmd_sources_sync
        return
    fi
    
    # Calculate time difference (simplified - check if >1 hour old)
    local current_time=$(date -u +%s)
    local last_sync_time=$(date -jf "%Y-%m-%dT%H:%M:%SZ" "$last_sync" +%s 2>/dev/null || echo 0)
    local diff=$((current_time - last_sync_time))
    
    if [[ $diff -gt 3600 ]]; then
        log_info "Auto-syncing sources (>1 hour since last sync)..."
        cmd_sources_sync
    fi
}

# ============================================================================
# CLI Commands
# ============================================================================

cmd_list() {
    local source_filter="${1:-}"
    
    log_info "Available Skills:"
    echo ""
    
    local current_source=""
    while IFS='|' read -r source name path; do
        if [[ "$current_source" != "$source" ]]; then
            echo ""
            echo -e "${COLOR_CYAN}${source}:${COLOR_RESET}"
            current_source="$source"
        fi
        
        # Check if installed
        local installed_marker=""
        if jq -e --arg skill "$name" '.global.skills[$skill]' "${INSTALLED_STATE}" >/dev/null 2>&1; then
            installed_marker="${COLOR_GREEN} [installed]${COLOR_RESET}"
        fi
        
        echo -e "  • ${name}${installed_marker}"
    done < <(discover_skills "$source_filter")
    
    echo ""
}

cmd_status() {
    echo ""
    echo -e "${COLOR_CYAN}📊 Skills Manager Status${COLOR_RESET}"
    echo "────────────────────────"
    
    # Count sources
    local source_count=$(get_sources | wc -l | tr -d ' ')
    echo "Total Sources:     ${source_count}"
    
    # Count total skills - from all SKILL.md files in sources directory
    local total_skills=$(find "${SOURCES_DIR}" -name "SKILL.md" -type f 2>/dev/null | wc -l | tr -d ' ')
    echo "Total Skills:      ${total_skills}"
    
    # Count installed skills
    local installed_count=$(jq -r '.global.skills | keys | length' "${INSTALLED_STATE}" 2>/dev/null || echo 0)
    echo "Installed (Global): ${installed_count}"
    
    # Last sync
    local last_sync=$(jq -r '.last_sync // "Never"' "${SYNC_STATE}" 2>/dev/null)
    echo "Last Sync:         ${last_sync}"
    
    # Paths
    echo ""
    echo "Global Path:  ${GLOBAL_INSTALL_PATH}"
    echo "Config:       ${CONFIG_FILE}"
    
    echo ""
}

# ============================================================================
# TUI Functions
# ============================================================================

show_main_menu() {
    if ! check_gum_available; then
        log_error "gum is not installed. This TUI requires gum."
        echo ""
        echo "Install with: brew install gum"
        echo "Or use CLI mode: $0 --help"
        return 1
    fi
    
    # Auto-sync on startup
    check_and_auto_sync
    
    local current_tab="Installed"
    
    while true; do
        clear
        
        # Header
        gum style \
            --foreground 212 --border-foreground 212 --border double \
            --align center --width 60 --margin "1 2" --padding "1 2" \
            "Skills Manager v2.0" "IDE-Style Plugin Manager"
        
        # Tab selection
        echo ""
        local tab_choice=$(gum choose --header="Select View:" \
            "📦 Installed Skills" \
            "🌐 Browse All Skills" \
            "⚙️  Settings & Sync" \
            "❌ Exit" \
            --selected="$current_tab")
        
        case "$tab_choice" in
            "📦 Installed Skills")
                current_tab="Installed Skills"
                tui_installed_tab
                ;;
            "🌐 Browse All Skills")
                current_tab="Browse All Skills"
                tui_browse_tab
                ;;
            "⚙️  Settings & Sync")
                tui_settings_tab
                ;;
            "❌ Exit"|"")
                clear
                gum style --foreground 212 "👋 Goodbye!"
                exit 0
                ;;
        esac
    done
}

# Installed Skills Tab - Shows installed skills with option to remove
tui_installed_tab() {
    while true; do
        clear
        gum style --border double --border-foreground 212 --padding "1 2" \
            --bold "📦 Installed Skills"
        
        echo ""
        
        # Get installed skills
        local installed_skills=()
        while IFS= read -r skill_name; do
            installed_skills+=("$skill_name")
        done < <(jq -r '.global.skills | keys[]' "${INSTALLED_STATE}" 2>/dev/null)
        
        if [[ ${#installed_skills[@]} -eq 0 ]]; then
            gum style --foreground=yellow --padding="1 4" "No skills installed."
            echo ""
            gum style --foreground=cyan "💡 Tip: Go to 'Browse All Skills' to install skills"
            echo ""
            gum input --placeholder="Press Enter to return..."
            return
        fi
        
        # Build menu with skills and Back
        local -a menu_items=()  # Explicitly initialize as empty array
        for skill in "${installed_skills[@]}"; do
            menu_items+=("✓ $skill")
        done
        menu_items+=("")
        menu_items+=("⬅️  Back")
        
        # Show menu
        gum style --padding="0 2" --foreground=246 "Select a skill to uninstall:"
        echo ""
        
        local selected=$(printf '%s\n' "${menu_items[@]}" | gum choose --header="")
        local exit_code=$?
        
        # Handle selection - check exit code first
        if [[ $exit_code -ne 0 ]] || [[ -z "$selected" ]] || [[ "$selected" == "⬅️  Back" ]] || [[ "$selected" == "" ]]; then
            return
        fi
        
        # Extract skill name (remove checkmark)
        local skill_name=$(echo "$selected" | sed 's/^✓ //')
        
        # Confirm uninstallation
        echo ""
        if ! gum confirm "Uninstall ${skill_name}?"; then
            continue
        fi
        
        # Uninstall
        gum spin --spinner dot --title="Uninstalling ${skill_name}..." -- \
            bash -c "{ sleep 0.3; } >/dev/null 2>&1"
        
        if cmd_uninstall "$skill_name" >/dev/null 2>&1; then
            gum style --foreground=green "✓ Uninstalled ${skill_name}"
            sleep 1
        else
            gum style --foreground=red "✗ Failed to uninstall ${skill_name}"
            sleep 2
        fi
        # Loop continues to show updated list
    done
}

tui_uninstall_skills() {
    clear
    gum style --border double --border-foreground 212 --padding "1 2" "Uninstall Skills"
    echo ""
    
    # Get installed skills
    local installed_skills=()
    while IFS= read -r skill_name; do
        installed_skills+=("$skill_name")
    done < <(jq -r '.global.skills | keys[]' "${INSTALLED_STATE}" 2>/dev/null)
    
    if [[ ${#installed_skills[@]} -eq 0 ]]; then
        gum style --foreground=yellow "No skills installed."
        gum input --placeholder="Press Enter to continue..."
        return
    fi
    
    # Let user select skills to uninstall (multi-select)
    local selected=$(printf '%s\n' "${installed_skills[@]}" | \
        gum choose --no-limit --header="Select skills to uninstall (Space to select, Enter to confirm):" || true)
    
    [[ -z "$selected" ]] && return
    
    local skills_to_uninstall=()
    while IFS= read -r skill; do
        [[ -n "$skill" ]] && skills_to_uninstall+=("$skill")
    done <<< "$selected"
    
    if [[ ${#skills_to_uninstall[@]} -eq 0 ]]; then
        return
    fi
    
    # Confirm uninstallation
    local count=${#skills_to_uninstall[@]}
    echo ""
    gum confirm "Uninstall ${count} skill(s)?" || return
    
    # Uninstall with feedback
    for skill in "${skills_to_uninstall[@]}"; do
        gum spin --spinner dot --title="Uninstalling ${skill}..." -- \
            bash -c "{ sleep 0.3; } >/dev/null 2>&1"
        cmd_uninstall "$skill" >/dev/null 2>&1 && \
            gum style --foreground=green "  ✓ Uninstalled ${skill}"
    done
    
    echo ""
    gum style --foreground=green --bold "✓ Successfully uninstalled ${count} skill(s)!"
    sleep 2
}

tui_browse_tab() {
    while true; do
        clear
        gum style --border double --border-foreground 212 --padding "1 2" \
            --bold "🌐 Browse All Skills"
        
        echo ""
        gum style --foreground=cyan "Loading skills from all sources..."
        
        # Get installed skills list
        local installed_list=$(jq -r '.global.skills | keys[]' "${INSTALLED_STATE}" 2>/dev/null)
        
        # Build hierarchical menu with source headers and skills
        local -a menu_items=()  # Explicitly initialize as empty array
        local current_source=""
        
        while IFS='|' read -r source name path; do
            # Add source header when source changes
            if [[ "$current_source" != "$source" ]]; then
                [[ -n "$current_source" ]] && menu_items+=("")  # Empty line between sources
                menu_items+=("  $(gum style --foreground=212 --bold "[$source]")")
                current_source="$source"
            fi
            
            # Check if installed and label accordingly with icons
            if echo "$installed_list" | grep -q "^${name}$"; then
                menu_items+=("    ✓ $name")
            else
                menu_items+=("    ○ $name")
            fi
        done < <(discover_skills)
        
        if [[ ${#menu_items[@]} -eq 0 ]]; then
            gum style --foreground=yellow "No skills found. Try syncing sources first."
            echo ""
            gum input --placeholder="Press Enter to return..."
            return
        fi
        
        menu_items+=("")
        menu_items+=("🔄 Sync & Refresh")
        menu_items+=("⬅️  Back")
        
        # Show menu
        clear
        gum style --border double --border-foreground 212 --padding "1 2" "🌐 Browse All Skills"
        echo ""
        gum style --padding="0 2" --foreground=246 "✓ Installed (select to uninstall)  ○ Not installed (select to install)"
        echo ""
        
        local selected=$(printf '%s\n' "${menu_items[@]}" | \
            gum choose --header="")
        local exit_code=$?
        
        # Handle selection - check exit code first
        if [[ $exit_code -ne 0 ]] || [[ -z "$selected" ]] || [[ "$selected" == "⬅️  Back" ]]; then
            return
        fi
        
        if [[ "$selected" == "🔄 Sync & Refresh" ]]; then
            clear
            gum spin --spinner dot --title="Syncing sources..." -- \
                bash -c "cd ${SCRIPT_DIR} && ./manage_skills.sh sources sync >/dev/null 2>&1"
            gum style --foreground=green "✓ Sources synced!"
            sleep 1
            continue
        fi
        
        # Skip if it's a header or empty line
        if [[ "$selected" =~ ^\[ ]] || [[ "$selected" == "" ]]; then
            continue
        fi
        
        # Determine if this is install or uninstall based on icon
        local is_installed=false
        if [[ "$selected" =~ ^[[:space:]]*✓ ]]; then
            is_installed=true
        fi
        
        # Extract skill name (remove icon and spaces)
        local skill_name=$(echo "$selected" | sed -e 's/^[[:space:]]*[✓○][[:space:]]*//')
        
        # Confirm action
        echo ""
        if [[ "$is_installed" == "true" ]]; then
            if ! gum confirm "Uninstall ${skill_name}?"; then
                continue
            fi
            
            # Uninstall
            gum spin --spinner dot --title="Uninstalling ${skill_name}..." -- \
                bash -c "{ sleep 0.3; } >/dev/null 2>&1"
            
            if cmd_uninstall "$skill_name" >/dev/null 2>&1; then
                gum style --foreground=green "✓ Uninstalled ${skill_name}"
                sleep 1
            else
                gum style --foreground=red "✗ Failed to uninstall ${skill_name}"
                sleep 2
            fi
        else
            if ! gum confirm "Install ${skill_name}?"; then
                continue
            fi
            
            # Install
            gum spin --spinner dot --title="Installing ${skill_name}..." -- \
                bash -c "{ sleep 0.3; } >/dev/null 2>&1"
            
            if cmd_install "$skill_name" >/dev/null 2>&1; then
                gum style --foreground=green "✓ Installed ${skill_name}"
                sleep 1
            else
                gum style --foreground=red "✗ Failed to install ${skill_name}"
                sleep 2
            fi
        fi
        # Loop continues to show updated list
    done
}

# Install from browse view
tui_install_from_browse() {
    clear
    gum style --border double --border-foreground 212 --padding "1 2" "Install Skills"
    echo ""
    
    # Get only non-installed skills
    local -a available_skills
    local installed_list=$(jq -r '.global.skills | keys[]' "${INSTALLED_STATE}" 2>/dev/null)
    
    while IFS='|' read -r source name path; do
        # Check if not installed
        if ! echo "$installed_list" | grep -q "^${name}$"; then
            available_skills+=("${name} (${source})")
        fi
    done < <(discover_skills)
    
    if [[ ${#available_skills[@]} -eq 0 ]]; then
        gum style --foreground=yellow "All available skills are already installed!"
        sleep 2
        return
    fi
    
    # Let user select skills to install
    local selected=$(printf '%s\n' "${available_skills[@]}" | \
        gum choose --no-limit --header="Select skills to install (Space to select, Enter to confirm):" || true)
    
    [[ -z "$selected" ]] && return
    
    local skills_to_install=()
    while IFS= read -r line; do
        # Extract skill name (remove source part)
        local skill_name=$(echo "$line" | sed 's/ (.*)$//')
        [[ -n "$skill_name" ]] && skills_to_install+=("$skill_name")
    done <<< "$selected"
    
    if [[ ${#skills_to_install[@]} -eq 0 ]]; then
        return
    fi
    
    # Confirm installation
    local count=${#skills_to_install[@]}
    echo ""
    gum confirm "Install ${count} skill(s)?" || return
    
    # Install with feedback
    for skill in "${skills_to_install[@]}"; do
        gum spin --spinner dot --title="Installing ${skill}..." -- \
            bash -c "{ sleep 0.3; } >/dev/null 2>&1"
        cmd_install "$skill" >/dev/null 2>&1 && \
            gum style --foreground=green "  ✓ Installed ${skill}"
    done
    
    echo ""
    gum style --foreground=green --bold "✓ Successfully installed ${count} skill(s)!"
    sleep 2
}

tui_settings_tab() {
    while true; do
        clear
        gum style --border double --border-foreground 212 --padding "1 2" "⚙️  Settings & Sync"
        echo ""
        
        # Show current status summary
        local total_sources=$(get_sources | wc -l | tr -d ' ')
        local total_skills=$(discover_skills |wc -l | tr -d ' ')
        local installed_count=$(jq -r '.global.skills | length' "${INSTALLED_STATE}" 2>/dev/null || echo "0")
        
        gum style --padding="0 2" "📊 System Status"
        echo "  Total Sources: $total_sources"
        echo "  Total Skills: $total_skills"
        echo "  Installed: $installed_count"
        echo ""
        
        # Build menu with sources
        local -a menu_items
        
        while IFS= read -r source; do
            local source_type=$(get_source_config "$source" "type" "git")
            local source_url=$(get_source_config "$source" "url" "")
            
            if [[ "$source_type" == "local" ]]; then
                menu_items+=("$source (local) - Enter to remove")
            else
                menu_items+=("$source (git) - Enter to remove")
            fi
        done < <(get_sources)
        
        menu_items+=("")
        menu_items+=("🔄 Sync All Sources")
        menu_items+=("➕ Add New Source")
        menu_items+=("⬅️  Back")
        
        # Show menu
        gum style --padding="0 2" "Select a source or action:"
        echo ""
        
        local selected=$(printf '%s\n' "${menu_items[@]}" | \
            gum choose --header="Sources:" || echo "⬅️  Back")
        
        # Handle selection
        if [[ "$selected" == "⬅️  Back" ]] || [[ -z "$selected" ]]; then
            return
        fi
        
        if [[ "$selected" == "🔄 Sync All Sources" ]]; then
            clear
            gum spin --spinner dot --title="Syncing all sources..." -- \
                bash -c "cd ${SCRIPT_DIR} && ./manage_skills.sh sources sync >/dev/null 2>&1"
            gum style --foreground=green "✓ All sources synced!"
            sleep 2
            continue
        fi
        
        if [[ "$selected" == "➕ Add New Source" ]]; then
            tui_add_source
            continue
        fi
        
        # Skip empty lines
        if [[ "$selected" == "" ]]; then
            continue
        fi
        
        # Extract source name (remove type and hint)
        local source_name=$(echo "$selected" | sed -e 's/ (local.*//' -e 's/ (git.*//')
        
        # Confirm removal
        echo ""
        if ! gum confirm "Remove source ${source_name}?"; then
            continue
        fi
        
        # TODO: Implement source removal
        gum style --foreground=yellow "⚠️  Source removal not yet implemented"
        sleep 2
        # Loop continues
    done
}

# ============================================================================
# Help & Main Entry Point
# ============================================================================

show_help() {
    cat << EOF
Antigravity Skills Manager v2.0

USAGE:
    $0 [COMMAND] [OPTIONS]

COMMANDS:
    ui                      Start interactive TUI (default if no args)
    
    list [SOURCE]           List all available skills
    install SKILL...        Install skills to global directory
    uninstall SKILL...      Uninstall skills from global directory
    
    sources list            List all configured sources
    sources sync            Sync all sources
    
    status                  Show system status
    
    --help, -h             Show this help message

EXAMPLES:
    $0                                  # Start TUI
    $0 list                             # List all skills
    $0 install pai-research-skill       # Install a skill
    $0 sources sync                     # Sync all sources

EOF
}

main() {
    ensure_state_dir
    
    # Check for required dependencies
    if ! check_dependencies; then
        return 1
    fi
    
    # No arguments - start TUI
    if [[ $# -eq 0 ]]; then
        show_main_menu
        return $?
    fi
    
    # Parse command
    local command="$1"
    shift
    
    case "$command" in
        ui)
            show_main_menu
            ;;
        list)
            cmd_list "$@"
            ;;
        install)
            cmd_install "$@"
            ;;
        uninstall)
            cmd_uninstall "$@"
            ;;
        sources)
            local subcommand="${1:-list}"
            shift || true
            case "$subcommand" in
                list) cmd_sources_list ;;
                sync) cmd_sources_sync ;;
                *) log_error "Unknown sources subcommand: $subcommand" ; exit 1 ;;
            esac
            ;;
        status)
            cmd_status
            ;;
        --help|-h|help)
            show_help
            ;;
        *)
            log_error "Unknown command: $command"
            show_help
            exit 1
            ;;
    esac
}

# Run main if not sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi

# Add new source
tui_add_source() {
    clear
    gum style --border double --border-foreground 212 --padding "1 2" "Add New Source"
    echo ""
    
    # Get source details
    local source_name=$(gum input --placeholder="Source name (e.g., my-skills)" --prompt="Name: ")
    [[ -z "$source_name" ]] && return
    
    # Check if already exists
    if get_sources | grep -q "^${source_name}$"; then
        gum style --foreground=red "❌ Source '${source_name}' already exists!"
        sleep 2
        return
    fi
    
    local source_type=$(gum choose --header="Source Type:" "Git Repository" "Local Directory")
    
    if [[ "$source_type" == "Git Repository" ]]; then
        local url=$(gum input --placeholder="https://github.com/user/repo.git" --prompt="Git URL: ")
        [[ -z "$url" ]] && return
        
        local branch=$(gum input --placeholder="main" --prompt="Branch: " --value="main")
        
        # Add to config file
        cat >> "${CONFIG_FILE}" << EOF

[sources.${source_name}]
url = ${url}
branch = ${branch}
local_path = sources/${source_name}
enabled = true
EOF
        
        gum style --foreground=green "✓ Added source '${source_name}'"
        echo ""
        
        # Ask if want to sync now
        if gum confirm "Sync this source now?"; then
            gum spin --spinner dot --title="Syncing ${source_name}..." -- \
                bash -c "cd ${SCRIPT_DIR} && ./manage_skills.sh sources sync >/dev/null 2>&1"
            gum style --foreground=green "✓ Synced!"
        fi
        
    else
        # Local directory
        local local_path=$(gum input --placeholder="sources/my-skills" --prompt="Local Path: " --value="sources/${source_name}")
        
        # Add to config
        cat >> "${CONFIG_FILE}" << EOF

[sources.${source_name}]
type = local
local_path = ${local_path}
EOF
        
        # Create directory if it doesn't exist
        mkdir -p "${SCRIPT_DIR}/${local_path}"
        
        gum style --foreground=green "✓ Added local source '${source_name}' at ${local_path}"
    fi
    
    sleep 2
}

# Remove source
tui_remove_source() {
    clear
    gum style --border double --border-foreground 212 --padding "1 2" "Remove Source"
    echo ""
    
    # Get list of sources
    local -a sources
    while IFS= read -r source; do
        sources+=("$source")
    done < <(get_sources)
    
    if [[ ${#sources[@]} -eq 0 ]]; then
        gum style --foreground=yellow "No sources configured."
        sleep 2
        return
    fi
    
    # Let user select source to remove
    local source_to_remove=$(printf '%s\n' "${sources[@]}" | gum choose --header="Select source to remove:" || true)
    [[ -z "$source_to_remove" ]] && return
    
    echo ""
    gum style --foreground=yellow "⚠️  Warning: This will remove the source from configuration."
    gum style "   The files will remain in sources/${source_to_remove}/"
    echo ""
    
    if ! gum confirm "Remove source '${source_to_remove}'?"; then
        return
    fi
    
    # Remove from config file by creating a new file without this source
    local temp_file="${CONFIG_FILE}.tmp"
    local in_section=false
    local section_name=""
    
    while IFS= read -r line; do
        # Check if this is the source section we want to remove
        if [[ "$line" =~ ^\[sources\.(.+)\]$ ]]; then
            section_name="${BASH_REMATCH[1]}"
            if [[ "$section_name" == "$source_to_remove" ]]; then
                in_section=true
                continue
            else
                in_section=false
            fi
        elif [[ "$line" =~ ^\[.*\]$ ]]; then
            in_section=false
        fi
        
        # Skip lines in the removed section
        if [[ "$in_section" == "true" ]]; then
            continue
        fi
        
        echo "$line"
    done < "${CONFIG_FILE}" > "$temp_file"
    
    mv "$temp_file" "${CONFIG_FILE}"
    
    gum style --foreground=green "✓ Removed source '${source_to_remove}' from configuration"
    sleep 2
}

