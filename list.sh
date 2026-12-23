#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/instructions.sh"

status() {
    if [ -f "$1/SKILL.md" ]; then
        printf '설치됨'
    else
        printf '미설치'
    fi
}

for dir in "$SCRIPT_DIR"/skills/*; do
    [ -d "$dir" ] || continue
    name="${dir##*/}"
    printf '%s — Claude Code %s / Codex %s\n' "$name" \
        "$(status "$CLAUDE_SKILLS/$name")" "$(status "$CODEX_SKILLS/$name")"
    find "$dir" -name '*.md' -type f ! -name README.md ! -name CHANGELOG.md \
        ! -name LICENSE.md ! -name SOURCE.md | while IFS= read -r file; do
        printf '  └─ %s\n' "${file#"$dir"/}"
    done
done
