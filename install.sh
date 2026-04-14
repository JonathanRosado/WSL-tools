#!/usr/bin/env bash
# WSL-tools installer
#
# Idempotent: re-run at any time to pull the latest tools. Adds exactly one
# block to ~/.bashrc; the block auto-sources every tools/*.sh file so new
# tools require no installer changes — just `cd ~/.wsl-tools && git pull`.
#
# Uninstall: remove the block between the wsl-tools markers in ~/.bashrc and
# `rm -rf ~/.wsl-tools`.

set -euo pipefail

REPO="JonathanRosado/WSL-tools"
BRANCH="${WSL_TOOLS_BRANCH:-main}"
INSTALL_DIR="${WSL_TOOLS_DIR:-$HOME/.wsl-tools}"
BASHRC="${WSL_TOOLS_RC:-$HOME/.bashrc}"
MARKER_BEGIN="# >>> wsl-tools >>>"
MARKER_END="# <<< wsl-tools <<<"

die() { printf 'wsl-tools install: %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null 2>&1 || die "git is required but not installed"
[[ -w "$(dirname "$BASHRC")" ]] || die "cannot write near $BASHRC"

if [[ -d "$INSTALL_DIR/.git" ]]; then
  printf 'updating %s\n' "$INSTALL_DIR"
  git -C "$INSTALL_DIR" fetch --quiet origin "$BRANCH"
  git -C "$INSTALL_DIR" reset --hard --quiet "origin/$BRANCH"
else
  printf 'cloning into %s\n' "$INSTALL_DIR"
  git clone --depth 1 --branch "$BRANCH" --quiet \
    "https://github.com/${REPO}.git" "$INSTALL_DIR"
fi

if grep -qF "$MARKER_BEGIN" "$BASHRC" 2>/dev/null; then
  printf 'bashrc hook already present (skipping)\n'
else
  cat >>"$BASHRC" <<EOF

$MARKER_BEGIN
# Sources every tool file under $INSTALL_DIR/tools/. Remove this block to
# uninstall. Re-run the wsl-tools installer at any time to update.
for __wt_f in "$INSTALL_DIR"/tools/*.sh; do
  [[ -r "\$__wt_f" ]] && source "\$__wt_f"
done
unset __wt_f
$MARKER_END
EOF
  printf 'hook appended to %s\n' "$BASHRC"
fi

if ! command -v clip.exe >/dev/null 2>&1; then
  printf 'note: clip.exe not found on PATH — some tools assume a WSL host\n' >&2
fi

cat <<'EOF'

  installed. open a new shell — or run:   source ~/.bashrc

  try it:   cc echo hello world
EOF
