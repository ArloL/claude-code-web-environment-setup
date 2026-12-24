# Claude Code on the web Environment Setup

This sets up the Claude Code on the web environment the way I like it.

# Quickstart

Create a new cloud environment:

1. Name: `Mine YYMM.0.N`, a CalVer tag, e.g. `Mine 2609.0.103`: the year and
   month of creation, and N counting the environments created that month: 101
   for the first, one higher for each after it. N starts over each month and
   has three digits so names sort lexicographically
2. Network access: Limited
3. Check **Allow package managers**. Everything
   Anthropic already trusts — npm, PyPI, Maven Central, the GitHub asset hosts,
   the Ubuntu apt mirrors — then needs no entry of its own. See
   [network/README.md](network/README.md).
4. Allowed domains — generated from [network/allowed-domains/](network/allowed-domains/),
   where every host is annotated with what needs it and how to re-derive it:
    <!-- BEGIN generated allowed-domains -->
    ```
    archive.mozilla.org
    arlol.github.io
    bugzilla.mozilla.org
    cdn.playwright.dev
    developer.mozilla.org
    docs.zizmor.sh
    download-installer.cdn.mozilla.net
    download.mozilla.org
    download.swift.org
    download.zigmirror.com
    example.com
    fs.liujiacai.net
    jitpack.io
    mise-java.jdx.dev
    mise-versions.jdx.dev
    mise.jdx.dev
    mise.run
    pkg.alexrp.com
    pkg.earth
    pkg.hexops.org
    playwright.download.prss.microsoft.com
    postman-echo.com
    product-details.mozilla.org
    registry.terraform.io
    searchfox.org
    sonarcloud.io
    wiki.mozilla.org
    www.freelance.de
    www.freelancermap.de
    zig-mirror.tsimnet.eu
    zig.bcr.ist
    zig.chainsafe.dev
    zig.linus.dev
    zig.mirror.mschae23.de
    zig.savalione.com
    zig.squirl.dev
    zig.tilok.dev
    zig.vortan.dev
    ziglang.freetls.fastly.net
    ziglang.org
    zigmirror.com
    zigmirror.hryx.net
    ```
    <!-- END generated allowed-domains -->
5. Environment variables:
    ```
    X_ENVIRONMENT_MINE=1
    ```
   The scripts refuse to run without it. They install mise into `~/.local/bin`
   and overwrite `~/.claude/settings.json`, which is fine on a throwaway VM and
   not fine on a workstation, so running them is an explicit opt-in. See
   [assert-environment.sh](assert-environment.sh).

   These variables reach the *session*, which is what `claude/session-start.sh`
   needs. They are **not** in scope while the setup script runs -- that happens
   earlier, when the environment image is built -- so the setup script has to
   export the marker itself.
6. Setup script:
    ```
    #!/bin/bash
    export X_ENVIRONMENT_MINE=1
    /bin/bash -c "$(curl --fail --silent --show-error --location https://raw.githubusercontent.com/ArloL/claude-code-web-environment-setup/HEAD/go.sh)"
    ```
   The `export` is the opt-in the guard is looking for: it is inherited by
   `go.sh` and everything below it. Copying just the `curl` line onto a
   workstation still gets refused, which is the point.

A cloud session can do all of this itself: ask Claude to create the next
environment from this Quickstart, and approve each prompt. Creating an
environment takes at most 20 allowed domains, so Claude adds the rest in a
second update. That update can only edit the environment the session runs on,
so the session has to move onto the new environment as part of creating it.
The setup script does not run in that session; the first fresh session on the
new environment is what tests it. The session cannot delete the previous
environment. Delete it in the environment settings once the new one works.

Changes here reach new sessions once the environment's cached image is rebuilt.
The setup script runs only then, so `~/arlo-setup` is a snapshot, not a checkout.
The image is
[rebuilt](https://code.claude.com/docs/en/cloud-environments#environment-caching)
when a new session starts and

- the image is more than about two days old, or
- the setup script or the allowed domains have changed.

To rebuild right away, add or change a comment in the setup script, such as
`# rebuilt 2026-12-22`, and start a new session. A session that is already
running keeps its old image. To update it in place:

```sh
X_ENVIRONMENT_MINE=1 /bin/bash -c "$(curl --fail --silent --show-error --location https://raw.githubusercontent.com/ArloL/claude-code-web-environment-setup/HEAD/go.sh)"
```

That re-runs this repo's own scripts. It stops at the first step that fetches
another repository -- the plugins, then the skills -- for the reason the plugins
section below gives.

# Claude Code plugins

[`claude/plugins.sh`](claude/plugins.sh) installs two plugins at user scope, so
they are available in every project:

| | |
| --- | --- |
| [obra/superpowers](https://github.com/obra/superpowers) | `superpowers@superpowers-dev` |
| [vladikk/modularity](https://github.com/vladikk/modularity) | `modularity@vladikk-modularity` |

The marketplace name is whatever the repository's `.claude-plugin/marketplace.json`
calls itself, which is not the repository name: `obra/superpowers` is the
`superpowers-dev` marketplace. `claude plugin list` shows what ended up
installed.

The obvious command, `claude plugin marketplace add obra/superpowers`, does not
work here. It is a `git clone` of github.com, and github.com goes through the
credential-swapping proxy that only serves repositories granted to the session,
so cloning somebody else's repository fails with HTTP 403 -- the same trap
[go.sh](go.sh) documents for this repo. So the script fetches a
`codeload.github.com` tarball, extracts it under `~/arlo-plugins/`, and adds
that directory as a local marketplace. `codeload.github.com` is in Anthropic's
default domain list, so this needs nothing in
[network/allowed-domains/](network/allowed-domains/).

Both plugins track `main` at image-build time and are then frozen with the rest
of the snapshot -- neither repository publishes releases a marketplace could
follow, and `vladikk/modularity` has no tags at all. The next image rebuild
updates them. `codeload.github.com` enforces the session's repository
scope, so inside a session that URL answers 403 for every repository except the
one the session was opened on, and the re-run above dies there.

The script calls `marketplace update` and `plugin update` after `add` and
`install`, which on their own report "already there" and keep serving the
cached copy.

# Claude Code skills

[`claude/skills.sh`](claude/skills.sh) installs the skills from my
[dotfiles](https://github.com/ArloL/dotfiles/tree/main/claude/skills) into
`~/.claude/skills`, at user scope, so they are available in every project. The
dotfiles link that directory into `~/.claude` from `install-macos.sh` only;
`install-linux.sh` links `settings.json` and `CLAUDE.md` and stops there.

It copies one skill directory at a time instead of replacing
`~/.claude/skills`. That directory is not ours the way `settings.json` is: the
image ships `session-start-hook` in it, and `synced/` holds the skills Claude
Code syncs down from my account.

The tarball is fetched from `codeload.github.com` for the reason the plugins
section gives, and carries the same limitation.

# Claude Code usage

[`claude/usage.sh`](claude/usage.sh) installs the latest release of
[`cclogged`](https://github.com/ArloL/cclogged) to `~/.local/bin`, and links the
dotfiles' `AGENTS.md`, which tells agents to run it, to `~/.claude/CLAUDE.md`. A
session can then see how much of the account's 5h and 7d limits is used, and how
much of that is its own doing.

- The hooks in [`claude/settings.json`](claude/settings.json) log each turn's
  tokens, a long turn's at most every 5 minutes. A session that archives itself
  never reaches `Stop`, so a hook before `archive_session` logs the rest.
- Cloud sessions have no status line, which is where the percentages come from
  on a Mac. `CLAUDE_USAGE_PROBE=1` in the same file makes `cclogged` ask a
  nested `claude --print` instead, at most every 10 minutes and only when an
  agent runs it.

The log lives in the VM and is gone with it, unless `cclogged` can send it to
[its server](https://github.com/ArloL/cclogged#send-the-records-to-a-server).
That takes two settings in each environment, neither of which belongs in this
public repository:

- the environment variable `CCLOGGED_URL`, the server's address without a path
- a network secret for the server's host that adds the header
  `Authorization: Bearer TOKEN`, with a token of the environment's own

The host of a network secret needs no entry in the allowed domains. If an upload
fails, `cclogged` says so in a line that starts with `server:`.

# Playwright

Browsers are not preinstalled — they are ~500 MB and tied to the Playwright
version a given project pins, so a project installs its own:

```sh
npx playwright install chromium
```

Verified to need only `cdn.playwright.dev` and
`playwright.download.prss.microsoft.com` beyond the defaults; see
[network/allowed-domains/playwright.txt](network/allowed-domains/playwright.txt).

Two things that are not covered by the allowed-domains list:

- `npx playwright install --with-deps` installs system libraries with `apt-get`
  and re-runs itself under `sudo`. The Ubuntu apt hosts are in Anthropic's
  default list, but Playwright does not forward proxy environment variables
  across that `sudo`, so if it fails, run
  `sudo HTTPS_PROXY="${HTTPS_PROXY}" npx playwright install-deps` instead.
- `npx playwright install chrome` installs branded Google Chrome from
  `dl.google.com`, which is *not* allowed. Use `chromium` unless a project
  specifically needs the branded build.

# Docker and Testcontainers

Out of the box, a Testcontainers suite fails here twice over, and neither
failure names its own cause.

**The daemon is not running.** The image has the whole Docker stack — CLI,
`dockerd`, `containerd`, `runc`, and a `docker.service` unit — but PID 1 is the
session supervisor, not systemd, so nothing starts it. There is no
`/var/run/docker.sock`, and Testcontainers reports `Could not find a valid
Docker environment`, which sounds like Docker is missing rather than merely
unstarted. [`claude/docker.sh`](claude/docker.sh), run from the SessionStart
hook, starts it and waits for the socket. It needs no proxy or CA setup: egress
is intercepted transparently, so `dockerd` behaves identically with and without
`HTTPS_PROXY`.

Starting it once per session start is not enough, though. A resumed session gets
a *new* container — the old one is reclaimed, and the daemon dies with it —
without necessarily getting a fresh SessionStart to put it back, and a daemon
that dies mid-session is never restarted either way. Both look the same from
inside: `Could not find a valid Docker environment`, in a session whose startup
output said `daemon ready` about a container that no longer exists. So
[`claude/ensure-docker.sh`](claude/ensure-docker.sh) also runs from a PreToolUse
hook on `Bash` and asks the question where it matters — right before a shell
command runs. It is a single `pgrep` when the daemon is up, and it retries the
expensive path at most once per boot for as long as starting keeps failing, so
an image without a working `dockerd` does not make every command wait.

`claude/docker.sh` runs *first* in the SessionStart hook, ahead of the mise and
Maven work, because it depends on none of it: running it last meant any earlier
failure took Docker down with it, under a name that pointed nowhere near the
real cause.

Anthropic's defaults cover Docker Hub: the registry hosts and the blob CDN
`production.cloudfront.docker.com` that layer downloads redirect to.

`quay.io` and `registry.k8s.io` are both blocked and are not in
`allowed-domains/`; a project pulling from either needs them added.

# Network access

The allowed-domains list is generated, not hand-edited. Adding a host means
recording *why* it is needed and *where* that can be re-checked, so the list
stays reviewable as it grows:

```sh
# Find out which hosts a tool actually needs
network/discover.sh -- npx playwright install chromium

# Prove the committed list is sufficient (unlisted hosts get a 503)
network/discover.sh --allow-file <(network/build-allowed-domains.py --effective) \
    -- npx playwright install chromium

# Pull upstream lists (Anthropic's defaults, Zig's mirrors) and re-render README
sh network/refresh-sources.sh
```

[network/README.md](network/README.md) has the details.
