# my-agent-skills

Claude Code와 Codex의 전역 지침, 스킬, 한국어 출력 스타일을 한 저장소에서 관리합니다. Bash, Git, jq, rsync가 필요합니다.

## 설치와 갱신

```bash
./config.sh deploy
./list.sh
```

`deploy`를 한 번 실행하면 두 도구에 공통 지침과 스킬을 적용합니다. 공통 지침을 수정할 때는 [home/.agents/shared.md](home/.agents/shared.md)를 편집하고 같은 명령을 실행합니다. 변경된 전역 지침은 새 세션에서 확인합니다.

**Codex의 전역 `AGENTS.md`는 배포할 때 백업 없이 교체합니다.** 설치와 제거 명령도 스킬 목록을 갱신하면서 이 파일을 다시 생성합니다. `CODEX_HOME`을 지정하면 해당 경로에 생성합니다. Codex의 `config.toml`과 시스템 스킬은 수정하지 않습니다.

| 관리 대상 | Claude Code | Codex |
|---|---|---|
| 공통 규칙과 설치된 스킬 목록 | `~/.claude/CLAUDE.md`가 `~/.claude/shared.md`를 불러옵니다. | `~/.codex/AGENTS.md`에 같은 내용을 기록합니다. |
| 선택 모듈 | `CLAUDE.md`에서 선택한 모듈을 불러옵니다. | 선택한 모듈의 본문을 전역 지침에 추가합니다. |
| 출력 스타일 | `~/.claude/output-styles/`에 설치하고 `settings.json`에서 선택합니다. | 선택한 스타일에서 YAML 머리말을 제외한 본문을 전역 지침에 추가합니다. |
| 스킬과 참고 자료 | `~/.claude/skills/<이름>/`에 설치합니다. | `~/.agents/skills/<이름>`이 같은 디렉터리를 가리킵니다. |

이 저장소에서만 적용할 지침은 [AGENTS.md](AGENTS.md)에 작성합니다. 저장소의 `CLAUDE.md`가 이 파일을 불러옵니다.

## 머신별 설정

- 배포할 때 기존 `~/.claude/CLAUDE.md`의 내용을 유지하고, 공통 지침을 불러오는 줄이 없으면 추가합니다. 기존 본문에 공통 지침과 중복된 규칙이 있다면 한 번만 정리합니다.
- 두 도구에서 사용할 선택 모듈은 `home/.claude/modules/`에 작성합니다. 아래 예시처럼 `~/.claude/CLAUDE.md`에 모듈마다 한 줄씩 추가한 뒤 배포합니다. 그 외에 이 파일에 직접 쓴 로컬 지침은 Claude Code에만 적용합니다.

```markdown
@~/.claude/shared.md
@~/.claude/modules/example.md
```

- [shared-settings.json](home/.claude/shared-settings.json)은 Claude Code 전용입니다. jq로 객체를 재귀적으로 병합하며, 같은 키는 공유 설정이 우선합니다. 배열은 통째로 교체합니다. `settings.local.json`은 수정하지 않습니다.
- `home/.claude/hooks/*.sh`에 있는 훅은 Claude Code에만 복사합니다. 조직별 규칙은 해당 조직의 저장소에서 관리합니다.
- `./config.sh backup`을 실행하면 로컬의 `~/.claude/shared.md`, 모듈, 훅을 저장소에 반영합니다. 자동 생성한 스킬 목록과 머신별 설정은 제외합니다.

## 스킬 관리

```bash
./add.sh <저장소URL> [폴더명]
./install.sh                   # 전체 스킬과 출력 스타일을 설치합니다.
./install.sh eli5              # 한 스킬만 설치합니다.
./uninstall.sh eli5            # 두 도구에서 해당 스킬을 제거합니다.
./uninstall.sh                 # 관리하는 스킬과 출력 스타일을 모두 제거합니다.
./update.sh --check            # 원본과의 차이를 확인합니다.
./update.sh prompt-engineering # 한 스킬의 원본을 갱신합니다.
./update.sh                    # 모든 원본을 갱신합니다.
```

`update.sh`는 각 `SOURCE.md`의 저장소와 경로를 기준으로 원본을 비교합니다. 변경된 자료의 수집일을 갱신하고, `커스텀 변경사항`이 있으면 차이만 표시합니다. 갱신 후 `./install.sh`를 실행하면 양쪽에 반영됩니다.

- 설치할 때 스킬 디렉터리의 하위 파일과 참고 자료를 함께 복사합니다. 최상위 `.git`, `SOURCE.md`, `README.md`, `CHANGELOG.md`, `LICENSE.md`는 제외합니다. 라이선스 고지는 저장소에서 보존합니다.
- 설치 목록은 `~/.claude/skills/.my-agent-skills-installed`에서 관리합니다. 첫 실행 때 이전 이름으로 기록한 설치 목록을 이관합니다.
- 전체 설치 시 저장소에서 사라진 스킬은 설치 목록에 있는 경우에만 제거합니다. `synced/`와 `aside-browser`처럼 별도로 설치한 스킬은 그대로 둡니다. 같은 이름의 외부 스킬이 있으면 설치를 중단합니다.

| 이름 | 원본 | 사용 방법 |
|---|---|---|
| prompt-engineering | [NeoLabHQ/context-engineering-kit](https://github.com/NeoLabHQ/context-engineering-kit) | Claude Code에서 `/prompt-engineering`, Codex에서 `$prompt-engineering`으로 호출합니다. |
| eli5 | [anthropics/claude-plugins-community](https://github.com/anthropics/claude-plugins-community) | `/eli5 <주제>` 또는 `$eli5 <주제>`로 HTML 설명을 만듭니다. |
| fluent-korean | [snflkd/fluent-korean](https://github.com/snflkd/fluent-korean) | `outputStyle`에서 `fluent-korean` 또는 `fluent-korean-not-coding`을 선택합니다. |

## 검증

`./tests/sync.sh`는 임시 홈과 저장소에서 최초 배포, 반복 실행, 이전 설치 목록 이관, 모듈과 스타일 반영, 스킬 설치·제거, 외부 스킬 보호를 검사합니다.
