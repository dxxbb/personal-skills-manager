#!/bin/bash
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
        $in_section && [[ ! "$line" =~ ^#.*$ ]] && [[ "$line" =~ ^([^:]+):(.+)$ ]] && echo "${BASH_REMATCH[1]}:${BASH_REMATCH[2]}"
    done < "$CONFIG_FILE"
}

update_submodule() {
    print_info "Updating: $1"
    cd "$SCRIPT_DIR"
    git submodule update --init --recursive "$1" 2>/dev/null || true
    git submodule update --remote "$1" 2>/dev/null || true
}

sync_skill() {
    local source=$1 pack=$2 skill=$3 path src
    path=$(get_config_value "$source" "path")
    mkdir -p "$SCRIPT_DIR/${source}-skills"
    
    case "$source" in
        pai) src="$SCRIPT_DIR/$path/Packs/$pack/src/skills/$skill" ;;
        anthropic) src="$SCRIPT_DIR/$path/skills/$pack" ;;
        *) return 1 ;;
    esac
    
    [ ! -d "$src" ] && return 1
    
    rm -rf "$SCRIPT_DIR/${source}-skills/$skill"
    cp -r "$src" "$SCRIPT_DIR/${source}-skills/$skill"
    echo -e "# Origin: $source/$pack\nSynced: $(date '+%Y-%m-%d %H:%M:%S')" > "$SCRIPT_DIR/${source}-skills/$skill/ORIGIN.md"
}

clean_disabled() {
    local source=$1 enabled skill dir
    [ ! -d "$SCRIPT_DIR/${source}-skills" ] && return
    
    enabled=$(mktemp)
    get_enabled_skills "$source" | cut -d: -f2 > "$enabled"
    
    for dir in "$SCRIPT_DIR/${source}-skills"/*/; do
        [ ! -d "$dir" ] && continue
        skill=$(basename "$dir")
        grep -q "^${skill}$" "$enabled" || (echo "  🗑️  $skill" && rm -rf "$dir")
    done
    
    rm -f "$enabled"
}

echo ""
echo "🔄 Syncing Skills"
echo ""

for source in $(parse_sources); do
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📦 $source"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    update_submodule "$(get_config_value "$source" "path")"
    
    total=0
    success=0
    
    while IFS=: read -r pack skill; do
        total=$((total + 1))
        echo -n "  $skill ... "
        if sync_skill "$source" "$pack" "$skill"; then
            success=$((success + 1))
            echo "✅"
        else
            echo "❌"
        fi
    done < <(get_enabled_skills "$source")
    
    clean_disabled "$source"
    
    [ $total -eq 0 ] && print_info "No skills enabled" || print_success "$success/$total synced"
    echo ""
done

print_success "Done!"
