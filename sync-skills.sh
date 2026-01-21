#!/bin/bash
# Multi-Source Skills Sync Script
# Supports multiple skill repositories with auto-discovery

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/skills.conf"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

print_success() { echo -e "${GREEN}✅ $1${NC}"; }
print_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
print_error() { echo -e "${RED}❌ $1${NC}"; }
print_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }

# Parse config file to get sources
parse_sources() {
    local current_source=""
    local sources=()
    
    while IFS= read -r line; do
        # Skip comments and empty lines
        [[ "$line" =~ ^#.*$ ]] && continue
        [[ -z "$line" ]] && continue
        
        # Detect source section
        if [[ "$line" =~ ^\[(.+)\]$ ]]; then
            current_source="${BASH_REMATCH[1]}"
            sources+=("$current_source")
        fi
    done < "$CONFIG_FILE"
    
    echo "${sources[@]}"
}

# Get config value for a source
get_config_value() {
    local source=$1
    local key=$2
    local in_section=false
    
    while IFS= read -r line; do
        if [[ "$line" =~ ^\[$source\]$ ]]; then
            in_section=true
            continue
        fi
        
        if [[ "$line" =~ ^\[.*\]$ ]]; then
            in_section=false
        fi
        
        if $in_section && [[ "$line" =~ ^$key[[:space:]]*=[[:space:]]*(.+)$ ]]; then
            echo "${BASH_REMATCH[1]}"
            return
        fi
    done < "$CONFIG_FILE"
}

# Get enabled skills for a source
get_enabled_skills() {
    local source=$1
    local in_section=false
    local skills=()
    
    while IFS= read -r line; do
        # Detect section
        if [[ "$line" =~ ^\[$source\]$ ]]; then
            in_section=true
            continue
        fi
        
        # End of section
        if [[ "$line" =~ ^\[.*\]$ ]]; then
            in_section=false
        fi
        
        # Skip metadata lines
        if [[ "$line" =~ ^(url|path|branch)[[:space:]]*= ]]; then
            continue
        fi
        
        # In section, non-comment, skill format
        if $in_section && [[ ! "$line" =~ ^#.*$ ]] && [[ "$line" =~ ^([^:]+):(.+)$ ]]; then
            local pack="${BASH_REMATCH[1]}"
            local skill="${BASH_REMATCH[2]}"
            echo "$pack:$skill"
        fi
    done < "$CONFIG_FILE"
}

# Update or add submodule
ensure_submodule() {
    local url=$1
    local path=$2
    
    if [ ! -d "$SCRIPT_DIR/$path" ]; then
        print_info "Adding submodule: $path"
        cd "$SCRIPT_DIR"
        git submodule add "$url" "$path" 2>/dev/null || true
        git submodule update --init --recursive "$path"
    fi
}

# Update submodule to latest
update_submodule() {
    local path=$1
    
    print_info "Updating submodule: $path"
    cd "$SCRIPT_DIR"
    git submodule update --remote "$path" || true
}

# Discover all available skills in a source
discover_skills() {
    local source=$1
    local path=$(get_config_value "$source" "path")
    
    case "$source" in
        pai)
            # PAI structure: Packs/pai-*-skill/
            if [ -d "$SCRIPT_DIR/$path/Packs" ]; then
                find "$SCRIPT_DIR/$path/Packs" -maxdepth 1 -type d -name "pai-*-skill" | while read dir; do
                    local pack=$(basename "$dir")
                    # Try to find skill name
                    local skill_dir=$(find "$dir/src/skills" -maxdepth 1 -type d ! -name skills 2>/dev/null | head -1)
                    if [ -n "$skill_dir" ]; then
                        local skill_name=$(basename "$skill_dir")
                        echo "$pack:$skill_name"
                    fi
                done
            fi
            ;;
        anthropic)
            # Anthropic structure: skills/*
            if [ -d "$SCRIPT_DIR/$path" ]; then
                find "$SCRIPT_DIR/$path" -maxdepth 1 -type d ! -name ".*" ! -name "$path" | while read dir; do
                    if [ -f "$dir/SKILL.md" ]; then
                        local skill_name=$(basename "$dir")
                        echo "$skill_name:$skill_name"
                    fi
                done
            fi
            ;;
    esac
}

# Sync a skill from a source
sync_skill() {
    local source=$1
    local pack=$2
    local skill_name=$3
    
    echo ""
    echo "📦 $skill_name (from $source/$pack)"
    
    local path=$(get_config_value "$source" "path")
    local dest_dir="$SCRIPT_DIR/${source}-skills"
    mkdir -p "$dest_dir"
    
    # Determine source path based on source type
    case "$source" in
        pai)
            local src="$SCRIPT_DIR/$path/Packs/$pack/src/skills/$skill_name"
            ;;
        anthropic)
            local src="$SCRIPT_DIR/$path/$pack"
            ;;
        *)
            print_warning "Unknown source type: $source"
            return 1
            ;;
    esac
    
    if [ ! -d "$src" ]; then
        print_warning "Source not found: $src"
        return 1
    fi
    
    local dest="$dest_dir/$skill_name"
    
    # Backup if exists
    if [ -d "$dest" ]; then
        local backup="$SCRIPT_DIR/.backups/${skill_name}_$(date +%Y%m%d_%H%M%S)"
        mkdir -p "$SCRIPT_DIR/.backups"
        cp -r "$dest" "$backup"
    fi
    
    # Copy
    rm -rf "$dest"
    cp -r "$src" "$dest"
    
    # Create origin metadata
    cat > "$dest/ORIGIN.md" << EOF
# Origin Information

- **Source**: $source
- **Pack**: $pack
- **Synced**: $(date '+%Y-%m-%d %H:%M:%S')
- **Repository**: $(get_config_value "$source" "url")

## Update

\`\`\`bash
./sync-skills.sh
\`\`\`
EOF
    
    print_success "Synced to ${source}-skills/$skill_name"
    return 0
}

# Main sync operation
sync_all() {
    local update_mode=$1
    
    echo ""
    echo "🔄 Syncing skills from all sources..."
    
    local sources=($(parse_sources))
    
    for source in "${sources[@]}"; do
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "Source: $source"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        
        local url=$(get_config_value "$source" "url")
        local path=$(get_config_value "$source" "path")
        
        # Ensure submodule exists
        ensure_submodule "$url" "$path"
        
        # Update if requested
        if [ "$update_mode" = "update" ]; then
            update_submodule "$path"
        fi
        
        # Sync enabled skills
        local success=0
        local total=0
        
        while IFS=: read -r pack skill_name; do
            ((total++))
            if sync_skill "$source" "$pack" "$skill_name"; then
                ((success++))
            fi
        done < <(get_enabled_skills "$source")
        
        if [ $total -eq 0 ]; then
            print_info "No skills enabled for $source"
        else
            print_success "$source: $success/$total skills synced"
        fi
    done
}

# Discover and update config
discover_all() {
    echo ""
    echo "🔍 Discovering available skills..."
    
    local sources=($(parse_sources))
    
    for source in "${sources[@]}"; do
        echo ""
        echo "Source: $source"
        
        local path=$(get_config_value "$source" "path")
        
        if [ ! -d "$SCRIPT_DIR/$path" ]; then
            print_warning "Submodule not initialized: $path"
            continue
        fi
        
        echo "Available skills:"
        discover_skills "$source" | while read skill; do
            echo "  - $skill"
        done
    done
    
    echo ""
    print_info "Edit skills.conf to enable/disable skills"
}

# Show help
show_help() {
    cat << EOF
Usage: $0 [OPTIONS]

Sync skills from configured Git repositories.

Options:
  --list, -l      List all available skills (without syncing)
  --help, -h      Show this help

Default behavior (no options):
  1. Update all Git submodules to latest
  2. Sync all enabled skills

Examples:
  $0              # Update repos and sync all enabled skills
  $0 --list       # See all available skills
EOF
}

# Main
main() {
    case "${1:-}" in
        --list|-l)
            discover_all
            ;;
        --help|-h)
            show_help
            ;;
        "")
            # Default: update and sync
            sync_all "update"
            ;;
        *)
            print_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
}

main "$@"
