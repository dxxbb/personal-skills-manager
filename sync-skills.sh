#!/bin/bash
# PAI Skills Sync Script
# Synchronizes PAI Skills based on skills.conf

set -e  # Exit on error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/skills.conf"
PAI_DIR="$SCRIPT_DIR/pai"
BACKUP_DIR="$SCRIPT_DIR/.backups"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions
print_success() { echo -e "${GREEN}✅ $1${NC}"; }
print_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
print_error() { echo -e "${RED}❌ $1${NC}"; }
print_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }

# Read enabled skills from config
read_enabled_skills() {
    if [ ! -f "$CONFIG_FILE" ]; then
        print_error "Config file not found: $CONFIG_FILE"
        exit 1
    fi
    
    # Read non-comment, non-empty lines
    grep -v '^#' "$CONFIG_FILE" | grep -v '^[[:space:]]*$' || true
}

# Update PAI submodule
update_pai_submodule() {
    echo "📦 Updating PAI submodule..."
    
    if [ ! -d "$PAI_DIR" ]; then
        print_warning "PAI submodule not found, initializing..."
        cd "$SCRIPT_DIR"
        git submodule update --init --recursive
    fi
    
    cd "$SCRIPT_DIR"
    git submodule update --remote pai
    
    print_success "PAI submodule updated to latest"
}

# Sync a single skill
sync_skill() {
    local pack_name=$1
    local skill_name=$2
    
    echo ""
    echo "📦 $skill_name (from $pack_name)"
    
    local src="$PAI_DIR/Packs/$pack_name/src/skills/$skill_name"
    local dest="$SCRIPT_DIR/$skill_name"
    
    # Check source exists
    if [ ! -d "$src" ]; then
        print_warning "Source not found: $pack_name/src/skills/$skill_name"
        return 1
    fi
    
    # Backup existing skill
    if [ -d "$dest" ]; then
        mkdir -p "$BACKUP_DIR"
        local timestamp=$(date +%Y%m%d_%H%M%S)
        local backup="$BACKUP_DIR/${skill_name}_${timestamp}"
        cp -r "$dest" "$backup"
        echo "  💾 Backed up to: .backups/${skill_name}_${timestamp}"
        
        # Preserve customizations
        local preserved_files=()
        [ -f "$dest/CUSTOMIZATIONS.md" ] && preserved_files+=("CUSTOMIZATIONS.md")
        [ -f "$dest/ORIGIN.md" ] && preserved_files+=("ORIGIN.md")
        
        # Save preserved files
        local temp_dir="/tmp/pai_sync_$$"
        mkdir -p "$temp_dir"
        for file in "${preserved_files[@]}"; do
            cp "$dest/$file" "$temp_dir/" 2>/dev/null || true
        done
    fi
    
    # Copy from PAI
    rm -rf "$dest"
    cp -r "$src" "$dest"
    
    # Restore preserved files
    if [ -d "/tmp/pai_sync_$$" ]; then
        cp "/tmp/pai_sync_$$"/* "$dest/" 2>/dev/null || true
        rm -rf "/tmp/pai_sync_$$"
    fi
    
    # Create/update origin metadata
    cat > "$dest/ORIGIN.md" << EOF
# Origin Information

- **Source**: PAI $pack_name
- **Synced**: $(date '+%Y-%m-%d %H:%M:%S')
- **Original Path**: pai/Packs/$pack_name/src/skills/$skill_name

## Update

To update this skill:
\`\`\`bash
./sync-skills.sh
\`\`\`

Or update PAI first:
\`\`\`bash
./sync-skills.sh --update-pai
\`\`\`
EOF
    
    print_success "Synced successfully"
    return 0
}

# Show status
show_status() {
    echo ""
    echo "📊 Skills Status"
    echo ""
    
    local enabled_count=0
    local synced_count=0
    
    while IFS=: read -r pack_name skill_name; do
        [ -z "$pack_name" ] && continue
        ((enabled_count++))
        
        local dest="$SCRIPT_DIR/$skill_name"
        if [ -d "$dest" ]; then
            if [ -f "$dest/ORIGIN.md" ]; then
                local sync_time=$(grep "Synced:" "$dest/ORIGIN.md" | cut -d: -f2- | xargs)
                echo "  ✅ $skill_name (synced: $sync_time)"
                ((synced_count++))
            else
                echo "  ⚠️  $skill_name (no origin info)"
            fi
        else
            echo "  ❌ $skill_name (not synced)"
        fi
    done < <(read_enabled_skills)
    
    echo ""
    echo "Total: $synced_count/$enabled_count synced"
}

# Clean removed skills
clean_removed() {
    echo ""
    echo "🗑️  Cleaning disabled skills..."
    
    # Get list of enabled skill names
    local enabled_skills=()
    while IFS=: read -r pack_name skill_name; do
        [ -z "$pack_name" ] && continue
        enabled_skills+=("$skill_name")
    done < <(read_enabled_skills)
    
    # Check each directory
    for dir in "$SCRIPT_DIR"/*/; do
        [ ! -d "$dir" ] && continue
        
        local dirname=$(basename "$dir")
        
        # Skip special directories
        [[ "$dirname" == "pai" ]] && continue
        [[ "$dirname" == ".git" ]] && continue
        [[ "$dirname" == ".backups" ]] && continue
        [[ "$dirname" == "anthropic" ]] && continue
        
        # Check if it has ORIGIN.md (it's a synced PAI skill)
        if [ -f "$dir/ORIGIN.md" ]; then
            # Check if it's in enabled list
            local is_enabled=false
            for enabled in "${enabled_skills[@]}"; do
                if [ "$dirname" == "$enabled" ]; then
                    is_enabled=true
                    break
                fi
            done
            
            if [ "$is_enabled" = false ]; then
                echo "  🗑️  Removing: $dirname"
                rm -rf "$dir"
            fi
        fi
    done
    
    print_success "Clean completed"
}

# Sync all enabled skills
sync_all() {
    echo ""
    echo "🔄 Syncing enabled skills..."
    
    local success_count=0
    local total_count=0
    
    while IFS=: read -r pack_name skill_name; do
        [ -z "$pack_name" ] && continue
        ((total_count++))
        
        if sync_skill "$pack_name" "$skill_name"; then
            ((success_count++))
        fi
    done < <(read_enabled_skills)
    
    echo ""
    print_success "Sync complete: $success_count/$total_count skills synced"
}

# Main
main() {
    local update_pai=false
    local show_status_only=false
    local clean_mode=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --update-pai)
                update_pai=true
                shift
                ;;
            --status)
                show_status_only=true
                shift
                ;;
            --clean)
                clean_mode=true
                shift
                ;;
            --help|-h)
                echo "Usage: $0 [OPTIONS]"
                echo ""
                echo "Options:"
                echo "  --update-pai    Update PAI submodule before syncing"
                echo "  --status        Show sync status only"
                echo "  --clean         Remove skills not in config"
                echo "  --help          Show this help message"
                exit 0
                ;;
            *)
                print_error "Unknown option: $1"
                echo "Use --help for usage information"
                exit 1
                ;;
        esac
    done
    
    # Execute based on flags
    if [ "$show_status_only" = true ]; then
        show_status
        exit 0
    fi
    
    if [ "$update_pai" = true ]; then
        update_pai_submodule
    fi
    
    sync_all
    
    if [ "$clean_mode" = true ]; then
        clean_removed
    fi
}

# Run main
main "$@"
