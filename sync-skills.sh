#!/bin/bash
# Skills Sync - Sparse Checkout Version
# Uses Git sparse checkout to control which skills exist

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/skills.conf"

GREEN='\033[0;32m'; BLUE='\033[0;34m'; NC='\033[0m'
print_success() { echo -e "${GREEN}✅ $1${NC}"; }
print_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }

parse_sources() { grep -E '^\[.+\]$' "$CONFIG_FILE" | tr -d '[]'; }

get_config_value() {
    local source=$1 key=$2 in_section=false
    while IFS= read -r line; do
        [[ "$line" =~ ^\[$source\]$ ]] && in_section=true && continue
        [[ "$line" =~ ^\[.*\]$ ]] && in_section=false
        $in_section && [[ "$line" =~ ^$key[[:space:]]*=[[:space:]]*(.+)$ ]] && echo "${BASH_REMATCH[1]}" && return
    done < "$CONFIG_FILE"
}

get_enabled_skills() {
    local source=$1 in_section=false
    while IFS= read -r line; do
        [[ "$line" =~ ^\[$source\]$ ]] && in_section=true && continue
        [[ "$line" =~ ^\[.*\]$ ]] && in_section=false
        [[ "$line" =~ ^(url|path|branch)[[:space:]]*= ]] && continue
        $in_section && [[ ! "$line" =~ ^[[:space:]]*#.*$ ]] && [[ "$line" =~ ^[[:space:]]*([^:]+):(.+)$ ]] && echo "${BASH_REMATCH[1]}:${BASH_REMATCH[2]}"
    done < "$CONFIG_FILE"
}

setup_sparse_checkout() {
    local path=$1
    
    # Skip if directory doesn't exist
    if [ ! -d "$SCRIPT_DIR/$path" ]; then
        print_info "Skipping $path (not initialized)"
        return 1
    fi
    
    print_info "Setting up sparse checkout: $path"
    
    cd "$SCRIPT_DIR/$path"
    
    # Get actual git directory (submodules use .git file pointing to parent)
    local git_dir=$(git rev-parse --git-dir)
    
    git config core.sparseCheckout true
    mkdir -p "$git_dir/info"
}

update_sparse_patterns() {
    local source=$1 path=$2
    
    cd "$SCRIPT_DIR/$path"
    local git_dir=$(git rev-parse --git-dir)
    
    # Build sparse checkout patterns
    local patterns_file="$git_dir/info/sparse-checkout"
    echo "# Auto-generated sparse checkout patterns" > "$patterns_file"
    
    case "$source" in
        pai)
            while IFS=: read -r pack skill; do
                echo "Packs/$pack/" >> "$patterns_file"
            done < <(get_enabled_skills "$source")
            ;;
        anthropic)
            while IFS=: read -r pack skill; do
                echo "skills/$pack/" >> "$patterns_file"
            done < <(get_enabled_skills "$source")
            ;;
    esac
    
    print_success "Updated sparse patterns for $source"
}

apply_sparse_checkout() {
    local path=$1
    print_info "Applying sparse checkout: $path"
    
    cd "$SCRIPT_DIR/$path"
    git read-tree -mu HEAD
}

echo ""
echo "🔄 Syncing Skills (Sparse Checkout)"
echo ""

for source in $(parse_sources); do
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📦 $source"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    path=$(get_config_value "$source" "path")
    
    # Update repo
    cd "$SCRIPT_DIR"
    git submodule update --init --recursive "$path" 2>/dev/null || true
    git submodule update --remote "$path" 2>/dev/null || true
    
    # Setup and apply sparse checkout
    if ! setup_sparse_checkout "$path"; then
        echo ""
        continue
    fi
    
    update_sparse_patterns "$source" "$path"
    apply_sparse_checkout "$path"
    
    # Create Copies with Prefix (Hard Copy)
    print_info "Creating copies..."
    while IFS=: read -r pack skill; do
        if [ "$source" = "pai" ]; then
            target_path="$path/Packs/$pack"
        elif [ "$source" = "anthropic" ]; then
            target_path="$path/skills/$pack"
        fi
        
        # Check if skill starts with source name to avoid double prefix (e.g. pai-pai-research)
        if [[ "$pack" == "$source"* ]]; then
            link_name="$pack"
        else
            link_name="${source}-${pack}"
        fi
        
        # Create hard copy
        if [ -d "$SCRIPT_DIR/$target_path" ]; then
            # Clean up old copy/symlink
            rm -rf "$SCRIPT_DIR/$link_name"
            # Copy new content
            cp -R "$SCRIPT_DIR/$target_path" "$SCRIPT_DIR/$link_name"
        fi
    done < <(get_enabled_skills "$source")
    
    # Count
    count=$(get_enabled_skills "$source" | wc -l | tr -d ' ')
    print_success "$count skills checked out"
    echo ""
done

print_success "Done!"
