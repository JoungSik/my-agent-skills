#!/bin/bash
# config.sh와 스킬 설치·제거가 공유하는 지침 생성 함수

CLAUDE_HOME="$HOME/.claude"
CLAUDE_SKILLS="$CLAUDE_HOME/skills"
CODEX_SKILLS="$HOME/.agents/skills"
CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
MANIFEST="$CLAUDE_SKILLS/.my-agent-skills-installed"
SHARED_MD="$CLAUDE_HOME/shared.md"
SOURCE_MD="$SCRIPT_DIR/home/.agents/shared.md"
IMPORT_LINE='@~/.claude/shared.md'

# 자동 생성 목록은 저장소에 백업하지 않는다. 기존 목록도 같은 방식으로 처리한다.
without_skill_list() {
    awk '
        /^## 설치된 스킬$/ { skip=1; next }
        /^## / { skip=0 }
        !skip && /^$/ { blanks++; next }
        !skip { while (blanks>0) { print ""; blanks-- }; print }
    ' "$1"
}

skill_entry() {
    local file="$1" directory="$2"
    awk -v name="$directory" '
        NR==1 { if ($0!="---") exit; next }
        /^---$/ { exit }
        /^name:/ { sub(/^name:[[:space:]]*/, ""); name=$0 }
        /^description:/ {
            sub(/^description:[[:space:]]*/, "")
            multiline=($0 ~ /^[|>][-+]?$/)
            if (!multiline) description=$0
            next
        }
        /^[^[:space:]]/ { multiline=0 }
        multiline { sub(/^[[:space:]]+/, ""); description=description " " $0 }
        END {
            gsub(/^["\047]|["\047]$/, "", name)
            sub(/^ +/, "", description)
            printf "\n### %s\n", name
            if (description!="") printf "- 사용 상황: %s\n", description
            printf "- 호출 방법: Claude Code `/%s`, Codex `$%s`\n", name, name
        }
    ' "$file"
}

render_shared() {
    without_skill_list "$1"
    local name file listed=false
    [ -f "$MANIFEST" ] || return 0
    while IFS= read -r name; do
        file="$CLAUDE_SKILLS/$name/SKILL.md"
        [ -f "$file" ] || continue
        if ! $listed; then
            printf '\n## 설치된 스킬\n\n해당 상황에서 다음 스킬을 적극적으로 활용할 것.\n'
            listed=true
        fi
        skill_entry "$file" "$name"
    done < "$MANIFEST"
}

render_codex() {
    cat "$1"
    local line module style
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            '@~/.claude/modules/'*.md)
                module="$CLAUDE_HOME/modules/${line#@~/.claude/modules/}"
                printf '\n'
                cat "$module"
                ;;
        esac
    done < "$CLAUDE_HOME/CLAUDE.md"

    style=$(jq -r '.outputStyle // empty' "$CLAUDE_HOME/settings.json")
    if [ -n "$style" ] && [ -f "$CLAUDE_HOME/output-styles/$style.md" ]; then
        printf '\n## 출력 스타일 (%s)\n' "$style"
        awk 'NR==1 && /^---$/ { meta=1; next } meta && /^---$/ { meta=0; next } !meta' \
            "$CLAUDE_HOME/output-styles/$style.md"
    fi
}

refresh_instructions() (
    local source_md="${1:-$SHARED_MD}"
    if [ ! -f "$source_md" ] || [ ! -f "$CLAUDE_HOME/CLAUDE.md" ] || [ ! -f "$CLAUDE_HOME/settings.json" ]; then
        echo "전역 지침을 처음 설치하려면 ./config.sh deploy를 실행하세요."
        exit 0
    fi
    mkdir -p "$CODEX_DIR"
    local work
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    render_shared "$source_md" > "$work/shared.md"
    render_codex "$work/shared.md" > "$work/AGENTS.md"
    if ! cmp -s "$work/shared.md" "$SHARED_MD"; then
        cat "$work/shared.md" > "$SHARED_MD"
    fi
    if ! cmp -s "$work/AGENTS.md" "$CODEX_DIR/AGENTS.md"; then
        cat "$work/AGENTS.md" > "$CODEX_DIR/AGENTS.md"
    fi
    echo "지침 적용 완료 — $SHARED_MD, $CODEX_DIR/AGENTS.md"
)
