#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/instructions.sh"
source "$SCRIPT_DIR/skills.sh"

sync_skills uninstall "${1:-}"
refresh_instructions
