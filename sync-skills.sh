#!/bin/bash
# PAI Skills Sync Script
# Synchronizes PAI Skills to pai-skills/ directory based on skills.conf

set -e  # Exit on error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/skills.conf"
PAI_DIR="$SCRIPT_DIR/pai"
DEST_DIR="$SCRIPT_DIR/pai-skills"  # Changed: sync to subdirectory
BACKUP_DIR="$SCRIPT_DIR/.backups"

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

read_enabled_skills() {
    if [ ! -f "$CONFIG_FILE" ]; then
        print_error "Config file not found: $CONFIG_FILE"
        exit 1
    fi
    grep -v '^#' "$CONFIG_FILE" | grep -v '^[[:space:]]*$' || true
}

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

sync_skill() {
    local pack_name=$1
    local skill_name=$2
    
    echo ""
    echo "📦 $skill_name (from $pack_name)"
    
    local src="$PAI_DIR/Packs/$pack_name/src/skills/$skill_name"
    local dest="$DEST_DIR/$skill_name"
    
    if [ ! -d "$src" ]; then
        print_warning "Source not found: $pack_name/src/skills/$skill_name"
        return 1
    fi
    
    # Create dest directory if needed
    mkdir -p "$DEST_DIR"
    
    # Backup existing skill
    if [ -d "$dest" ]; then
        mkdir -p "$BACKUP_DIR"
        local timestamp=$(date +%Y%m%d_%H%M%S)
        local backup="$BACKUP_DIR/${skill_name}_${timestamp}"
        cp -r "$dest" "$backup"
        echo "  💾 Backed up to: .backups/${skill_name}_${timestamp}"
        
        # Preserve files
        local temp_dir="/tmp/pai_sync_$$"
        mkdir -p "$temp_dir"
        [ -f "$dest/CUSTOMIZATIONS.md" ] && cp "$dest/CUSTOMIZATIONS.md" "$temp_dir/" 2>/dev/null || true
        [ -f "$dest/ORIGIN.md" ] && cp "$dest/ORIGIN.md" "$temp_dir/" 2>/dev/null || true
    fi
    
    # Copy from PAI
    rm -rf "$dest"
    cp -r "$src" "$dest"
    
    # Restore preserved files
    if [ -d "/tmp/pai_sync_$$" ]; then
        cp "/tmp/pai_sync_$$"/* "$dest/" 2>/dev/null || true
        rm -rf "/tmp/pai_sync_$$"
    fi
    
    # Create origin metadata
    cat > "$dest/ORIGIN.md" << EOF
# Origin Information

- **Source**: PAI $pack_name
- **Synced**: $(date '+%Y-%m-%d %H:%M:%S')
- **Original Path**: pai/Packs/$pack_name/src/skills/$skill_name
- **Sync Location**: pai-skills/$skill_name

## Update

\`\`\`bash
./sync-skills.sh
\`\`\`
EOF
    
    print_success "Synced successfully"
    return 0
}

show_status() {
    echo ""
    echo "📊 Skills Status"
    echo ""
    
    local enabled_count=0
    local synced_count=0
    
    while IFS=: read -r pack_name skill_name; do
        [ -z "$pack_name" ] && continue
        ((enabled_count++))
        
        local dest="$DEST_DIR/$skill_name"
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

clean_removed() {
    echo ""
    echo "🗑️  Cleaning disabled skills..."
    
    local enabled_skills=()
    while IFS=: read -r pack_name skill_name; do
        [ -z "$pack_name" ] && continue
        enabled_skills+=("$skill_name")
    done < <(read_enabled_skills)
    
    # Check pai-skills directory
    if [ -d "$DEST_DIR" ]; then
        for dir in "$DEST_DIR"/*/; do
            [ ! -d "$dir" ] && continue
            
            local dirname=$(basename "$dir")
            local is_enabled=false
            
            for enabled in "${enabled_skills[@]}"; do
                if [ "$dirname" == "$enabled" ]; then
                    is_enabled=true
                    break
                fi
            done
            
            if [ "$is_enabled" = false ]; then
                echo "  🗑️  Removing: pai-skills/$dirname"
                rm -rf "$dir"
            fi
        done
    fi
    
    print_success "Clean completed"
}

sync_all() {
    echo ""
    echo "🔄 Syncing enabled skills to pai-skills/..."
    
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
    print_success "Sync complete: $success_count/$total_count skills synced to pai-skills/"
}

main() {
    local update_pai=false
    local show_status_only=false
    local clean_mode=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --update-pai) update_pai=true; shift ;;
            --status) show_status_only=true; shift ;;
            --clean) clean_mode=true; shift ;;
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
                exit 1
                ;;
        esac
    done
    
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

main "$@"
