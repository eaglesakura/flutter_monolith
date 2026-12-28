#!/usr/bin/env bash
# Purpose:
#   Cloud Agent 向けに、本リポジトリと外部 APM パッケージを
#   user-scope の apm install -g で導入する。
#   ルート apm.yml と .apm/ は配布物兼開発対象なので書き換えない。
#
# Processing:
#   1. credential 付き url.insteadOf を外した git 設定で
#      apm install -g --target cursor を実行する
#   2. ~/.agents/skills へ展開されたことを確認する
#
# Example:
#   bash scripts/mise/apm-install-env.sh
#   mise run monolith:apm:install:env
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

if [[ -n "${CURSOR_WORKSPACE:-}" && -d "${CURSOR_WORKSPACE}" ]]; then
  ROOT="${CURSOR_WORKSPACE}"
elif [[ -d '/agent/repos/flutter_monolith' ]]; then
  ROOT='/agent/repos/flutter_monolith'
elif [[ -f "${PWD}/apm.yml" || -f "${PWD}/.mise.toml" ]]; then
  ROOT="${PWD}"
fi

cd "${ROOT}"

export MISE_DATA_DIR="${MISE_DATA_DIR:-/opt/mise}"
export MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-/opt/mise}"
export MISE_CACHE_DIR="${MISE_CACHE_DIR:-/opt/mise/cache}"
export MISE_TRUSTED_CONFIG_PATHS="${MISE_TRUSTED_CONFIG_PATHS:-/workspace:${ROOT}:/opt/fm-build:/agent:/agent/repos}"
export PATH="/opt/mise/shims:/usr/local/bin:${PATH}"

# shellcheck source=apm-run.sh
source "${SCRIPT_DIR}/apm-run.sh"

PACKAGES=(
  eaglesakura/flutter_monolith#main
  eaglesakura/agent-skills/packages/agent-creator#main
  eaglesakura/agent-skills/packages/agentic-workspace#main
  eaglesakura/agent-skills/packages/coding-xm3#main
  eaglesakura/agent-skills/packages/cursor-extensions#main
  eaglesakura/agent-skills/packages/github#main
  eaglesakura/agent-skills/packages/ohitorisama#main
  eaglesakura/agent-skills/packages/flutter#main
)

apm_exec_with_sanitized_git install -g --target cursor --refresh --force --no-frozen "${PACKAGES[@]}"

require_skill() {
  local name="$1"
  if [[ ! -f "${HOME}/.agents/skills/${name}/SKILL.md" ]]; then
    echo "error: skill was not installed: ${HOME}/.agents/skills/${name}/SKILL.md" >&2
    exit 1
  fi
}

require_skill flutter-use-monolith
require_skill flutter-use-monolith-define
require_skill flutter-use-monolith-install
require_skill flutter-use-monolith-localization
require_skill flutter-use-monolith-localization-runtime
require_skill flutter-use-monolith-runner
require_skill flutter-use-monolith-xcodegen
require_skill tool-skill-creator-extension
require_skill workspace-layout
require_skill coding-execute
require_skill claude-alias-cursor
require_skill github-resolve-url-metadata
require_skill git-commit-comment-rule
require_skill flutter-app-debug

skill_count="$(find "${HOME}/.agents/skills" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"
echo "apm env install ok: ${skill_count} skills under ${HOME}/.agents/skills"
