#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
workspace=$(mktemp -d)
trap 'rm -rf "$workspace"' EXIT
export HOME="$workspace/home"
export CODEX_HOME="$HOME/.codex"
claude="$HOME/.claude"
skills="$HOME/.agents/skills"
instructions="$CODEX_HOME/AGENTS.md"
manifest="$claude/skills/.my-agent-skills-installed"
mkdir -p "$workspace/repo" "$CODEX_HOME" "$skills/aside-browser" "$claude/skills/synced"
cp -R *.sh home skills output-styles "$workspace/repo/"
cd "$workspace/repo"

mkdir -p home/.claude/modules skills/eli5/references "$claude/skills/eli5"
echo '참고 자료' > skills/eli5/references/example.md
echo '선택한 규칙' > home/.claude/modules/selected.md
echo '선택하지 않은 규칙' > home/.claude/modules/unused.md
printf '# 로컬 설정\n@~/.claude/modules/selected.md\n' > "$claude/CLAUDE.md"
echo '{"theme":"dark"}' > "$claude/settings.json"
echo '기존 규칙' > "$instructions"
echo 'eli5' > "$claude/skills/.my-claude-skills-installed"
echo '외부 스킬' > "$skills/aside-browser/SKILL.md"
echo '외부 스킬' > "$claude/skills/synced/SKILL.md"

./config.sh deploy
grep -Fxq '# 로컬 설정' "$claude/CLAUDE.md"
grep -Fxq '@~/.claude/shared.md' "$claude/CLAUDE.md"
jq -e '.theme == "dark" and .outputStyle == "fluent-korean"' "$claude/settings.json" >/dev/null
grep -Fxq '선택한 규칙' "$instructions"
if grep -Eq '선택하지 않은 규칙|기존 규칙|keep-coding-instructions' "$instructions"; then exit 1; fi
grep -Fxq '## 출력 스타일 (fluent-korean)' "$instructions"
grep -Fq '$eli5' "$instructions"
grep -Fq '/eli5' "$claude/shared.md"
test ! -e "$instructions.bak"
test ! -e "$claude/skills/.my-claude-skills-installed"
test "$(grep -c '^eli5$' "$manifest")" -eq 1
test ! -e "$skills/eli5/SOURCE.md"
cmp skills/eli5/references/example.md "$skills/eli5/references/example.md"
test "$skills/eli5/SKILL.md" -ef "$claude/skills/eli5/SKILL.md"

cp "$instructions" "$workspace/first.md"
cp home/.agents/shared.md "$workspace/source.md"
./config.sh deploy
cmp "$instructions" "$workspace/first.md"
./config.sh backup
cmp home/.agents/shared.md "$workspace/source.md"

./uninstall.sh eli5
test ! -L "$skills/eli5"
test ! -d "$claude/skills/eli5"
if grep -q '^### eli5$' "$instructions"; then exit 1; fi
grep -Fxq '### prompt-engineering' "$instructions"
./install.sh eli5
test "$(grep -c '^### eli5$' "$instructions")" -eq 1
./uninstall.sh fluent-korean
if grep -q '^## 출력 스타일' "$instructions"; then exit 1; fi
./install.sh fluent-korean
grep -Fxq '## 출력 스타일 (fluent-korean)' "$instructions"

mv skills/eli5 "$workspace/removed"
./install.sh
test ! -L "$skills/eli5"
test ! -d "$claude/skills/eli5"
./uninstall.sh
test ! -L "$skills/prompt-engineering"
if grep -q '^## 설치된 스킬' "$instructions"; then exit 1; fi
if ./uninstall.sh ../skills; then exit 1; fi
mkdir "$skills/prompt-engineering"
echo '별도 설치' > "$skills/prompt-engineering/SKILL.md"
if ./install.sh prompt-engineering; then exit 1; fi
grep -Fxq '별도 설치' "$skills/prompt-engineering/SKILL.md"
cmp "$skills/aside-browser/SKILL.md" "$claude/skills/synced/SKILL.md"

export HOME="$workspace/clean"
export CODEX_HOME="$workspace/custom-codex"
./config.sh deploy
test -s "$CODEX_HOME/AGENTS.md"
test -f "$HOME/.agents/skills/prompt-engineering/SKILL.md"
echo '동기화 테스트 통과'
