#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/instructions.sh"
source "$SCRIPT_DIR/skills.sh"
REPO_CLAUDE="$SCRIPT_DIR/home/.claude"

copy_files() {
    local src="$1" dest="$2" file
    mkdir -p "$dest/modules" "$dest/hooks"
    for file in "$src"/modules/*.md "$src"/hooks/*.sh; do
        [ -f "$file" ] || continue
        cp -p "$file" "$dest/${file#"$src"/}"
    done
}

backup() {
    [ -s "$SHARED_MD" ] || { echo "백업할 $SHARED_MD 파일이 없습니다." >&2; exit 1; }
    without_skill_list "$SHARED_MD" > "$SOURCE_MD.new"
    mv "$SOURCE_MD.new" "$SOURCE_MD"
    copy_files "$CLAUDE_HOME" "$REPO_CLAUDE"
    echo "공통 지침과 모듈, 훅을 저장소에 반영했습니다."
}

merge_settings() {
    local shared="$REPO_CLAUDE/shared-settings.json" settings="$CLAUDE_HOME/settings.json" merged
    jq -e 'type == "object"' "$shared" >/dev/null
    if [ ! -f "$settings" ]; then
        cp "$shared" "$settings"
        return
    fi
    jq -e 'type == "object"' "$settings" >/dev/null
    merged=$(jq -s '.[0] * .[1]' "$settings" "$shared")
    if [ "$(jq -S . "$settings")" != "$(printf '%s' "$merged" | jq -S .)" ]; then
        printf '%s\n' "$merged" > "$settings"
    fi
}

deploy() {
    local entry="$CLAUDE_HOME/CLAUDE.md"
    [ -s "$SOURCE_MD" ] || { echo "$SOURCE_MD 파일이 없습니다." >&2; exit 1; }
    mkdir -p "$CLAUDE_HOME"
    merge_settings
    copy_files "$REPO_CLAUDE" "$CLAUDE_HOME"
    if [ ! -f "$entry" ]; then
        printf '# Global Claude Code Instructions\n\n%s\n' "$IMPORT_LINE" > "$entry"
    elif ! grep -Fxq "$IMPORT_LINE" "$entry"; then
        printf '\n%s\n' "$IMPORT_LINE" >> "$entry"
    fi
    sync_skills install ""
    refresh_instructions "$SOURCE_MD"
}

case "${1:-}" in
    backup) backup ;;
    deploy) deploy ;;
    *) echo "사용법: ./config.sh <backup|deploy>" >&2; exit 1 ;;
esac
