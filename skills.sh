#!/bin/bash

LEGACY_MANIFEST="$CLAUDE_SKILLS/.my-claude-skills-installed"
STYLE_DIR="$CLAUDE_HOME/output-styles"

validate_name() {
    if [[ ! "$1" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ ]]; then
        echo "잘못된 이름입니다. $1" >&2
        exit 1
    fi
}

is_managed() {
    [ -f "$MANIFEST" ] && grep -Fxq -- "$1" "$MANIFEST"
}

is_shared_link() {
    [ -L "$CODEX_SKILLS/$1" ] && [ "$(readlink "$CODEX_SKILLS/$1")" = "$CLAUDE_SKILLS/$1" ]
}

check_destination() {
    local name="$1" dest="$CLAUDE_SKILLS/$1" link="$CODEX_SKILLS/$1"
    validate_name "$name"
    if [ -L "$dest" ] || { [ -e "$dest" ] && ! is_managed "$name"; }; then
        echo "관리 대상이 아닌 스킬을 보호하기 위해 중단합니다. $dest" >&2
        exit 1
    fi
    if { [ -e "$link" ] || [ -L "$link" ]; } && ! is_shared_link "$name"; then
        echo "기존 Codex 스킬을 보호하기 위해 중단합니다. $link" >&2
        exit 1
    fi
}

install_skill() {
    local name="$1" dest="$CLAUDE_SKILLS/$1"
    mkdir -p "$dest"
    rsync -a --delete --exclude='/.git' --exclude='/SOURCE.md' --exclude='/README.md' \
        --exclude='/LICENSE.md' --exclude='/CHANGELOG.md' "$SCRIPT_DIR/skills/$name/" "$dest/"
    if ! is_managed "$name"; then
        printf '%s\n' "$name" >> "$MANIFEST"
    fi
    if ! is_shared_link "$name"; then
        ln -s "$dest" "$CODEX_SKILLS/$name"
    fi
    echo "스킬 설치 — $name"
}

remove_skill() {
    local name="$1"
    validate_name "$name"
    is_managed "$name" || return 0
    if is_shared_link "$name"; then
        unlink "$CODEX_SKILLS/$name"
    fi
    rm -rf "$CLAUDE_SKILLS/$name"
    awk -v name="$name" '$0!=name' "$MANIFEST" > "$MANIFEST.new"
    mv "$MANIFEST.new" "$MANIFEST"
    echo "스킬 제거 — $name"
}

sync_style() {
    local action="$1" dir="$2" file dest
    for file in "$dir"/*.md; do
        [ -f "$file" ] || continue
        case "${file##*/}" in README.md|CHANGELOG.md|LICENSE.md|SOURCE.md) continue ;; esac
        dest="$STYLE_DIR/${file##*/}"
        if [ "$action" = install ]; then
            mkdir -p "$STYLE_DIR"
            cp -p "$file" "$dest"
        elif cmp -s "$file" "$dest"; then
            rm -f "$dest"
        fi
    done
}

sync_skills() {
    local action="$1" target="$2" dir name
    local sources="$SCRIPT_DIR/skills" styles="$SCRIPT_DIR/output-styles"
    if [ -n "$target" ]; then
        validate_name "$target"
    fi
    mkdir -p "$CLAUDE_SKILLS" "$CODEX_SKILLS"
    if [ -f "$LEGACY_MANIFEST" ]; then
        touch "$MANIFEST"
        sort -u "$LEGACY_MANIFEST" "$MANIFEST" > "$MANIFEST.new"
        mv "$MANIFEST.new" "$MANIFEST"
        rm -f "$LEGACY_MANIFEST"
    fi

    if [ -n "$target" ]; then
        if [ -d "$styles/$target" ]; then
            sync_style "$action" "$styles/$target"
        elif [ "$action" = uninstall ]; then
            remove_skill "$target"
        elif [ -d "$sources/$target" ]; then
            check_destination "$target"
            install_skill "$target"
        else
            echo "스킬을 찾을 수 없습니다. $target" >&2
            exit 1
        fi
        return
    fi

    if [ "$action" = install ]; then
        [ -d "$sources" ] || exit 1
        for dir in "$sources"/*; do
            [ -d "$dir" ] || continue
            check_destination "${dir##*/}"
        done
    fi
    if [ -f "$MANIFEST" ]; then
        while IFS= read -r name; do
            validate_name "$name"
            if [ "$action" = uninstall ] || [ ! -d "$sources/$name" ]; then
                remove_skill "$name"
            fi
        done < "$MANIFEST"
    fi
    if [ "$action" = install ]; then
        for dir in "$sources"/*; do
            [ -d "$dir" ] || continue
            install_skill "${dir##*/}"
        done
    fi
    for dir in "$styles"/*; do
        [ -d "$dir" ] || continue
        sync_style "$action" "$dir"
    done
}
