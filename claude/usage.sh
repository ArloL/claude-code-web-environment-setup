#!/bin/sh
#
# Install cclogged and the global CLAUDE.md that tells agents to run it.
#
# Runs after skills.sh, which fetches the dotfiles for their AGENTS.md. The hooks
# that log usage and CLAUDE_USAGE_PROBE are in claude/settings.json.

set -o errexit
set -o nounset
set -o xtrace

# shellcheck source=SCRIPTDIR/../assert-environment.sh
. "$(dirname "$0")/../assert-environment.sh"

mkdir -p "${HOME}/.local/bin" "${HOME}/.config/claude" "${HOME}/.claude"

# The archives of all platforms hold the same Python script
archive="$(mktemp)"
curl --fail --silent --show-error --location \
    https://github.com/ArloL/cclogged/releases/latest/download/cclogged-linux-x64.tar.gz \
    --output "${archive}"
unpacked="$(mktemp -d)"
tar --extract --gzip --file "${archive}" --directory "${unpacked}"
install -m 755 "${unpacked}/cclogged" "${HOME}/.local/bin/cclogged"
rm -rf "${unpacked}"
rm -f "${archive}"

# The path the dotfiles' AGENTS.md names until they switch
ln -sf "${HOME}/.local/bin/cclogged" "${HOME}/.config/claude/claude-usage"

agents_md="${HOME}/arlo-dotfiles/claude/AGENTS.md"
if [ ! -f "${agents_md}" ]; then
    echo "usage.sh: ${agents_md} is missing -- did the dotfiles move it?" >&2
    exit 1
fi
ln -sf "${agents_md}" "${HOME}/.claude/CLAUDE.md"
