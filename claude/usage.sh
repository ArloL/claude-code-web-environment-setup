#!/bin/sh
#
# Install claude-usage and the global CLAUDE.md that tells agents to run it.
#
# Runs after skills.sh, which fetches the dotfiles. The hooks that log usage and
# CLAUDE_USAGE_PROBE are in claude/settings.json.

set -o errexit
set -o nounset
set -o xtrace

# shellcheck source=SCRIPTDIR/../assert-environment.sh
. "$(dirname "$0")/../assert-environment.sh"

dotfiles_dir="${HOME}/arlo-dotfiles"

link() {
    if [ ! -f "$1" ]; then
        echo "usage.sh: $1 is missing -- did the dotfiles move it?" >&2
        exit 1
    fi
    ln -sf "$1" "$2"
}

mkdir -p "${HOME}/.config/claude" "${HOME}/.claude"
link "${dotfiles_dir}/config/claude/claude-usage" "${HOME}/.config/claude/claude-usage"
link "${dotfiles_dir}/config/claude/claude_usage.py" "${HOME}/.config/claude/claude_usage.py"
link "${dotfiles_dir}/claude/AGENTS.md" "${HOME}/.claude/CLAUDE.md"
