# cc — copy the stdout+stderr of a wrapped command (or the last capture) to
# the Windows clipboard via clip.exe. Uses script(1) to run the child under a
# REAL PTY so isatty()-sensitive tools (terraform, nano, vim, progress bars,
# readline-driven REPLs) behave exactly as they do when run bare. There is NO
# global shell redirection, no PROMPT_COMMAND rewrite, no DEBUG trap — the
# wrapper only intercepts the one command the user explicitly prefixes.
#
# Usage:
#   cc terraform plan -out=plan.tfplan   # run + capture + copy to clipboard
#   cc                                    # re-copy the last capture
cc() {
  local cache="$HOME/.cc_last"
  local max_bytes=524288   # ~512 KiB; clip.exe truncates silently past this
  local rc=0

  if [[ $# -gt 0 ]]; then
    # printf '%q ' safely escapes every arg so `script -c` receives a single
    # valid shell command string even with spaces, quotes, or glob chars.
    local quoted
    quoted=$(printf '%q ' "$@")

    # --return: propagate the child's exit code
    # --quiet:  suppress "Script started/done" banners on stdout
    # --command: run this shell string inside the allocated PTY
    # final positional arg: the typescript (output) file
    script --return --quiet --command "$quoted" "$cache"
    rc=$?

    # Clean the typescript for clipboard paste:
    #  - drop script(1)'s own "Script started/done" banners (--quiet suppresses
    #    them on stdout but they still land in the typescript on util-linux 2.39)
    #  - strip ANSI CSI sequences (color, cursor)
    #  - strip ANSI OSC sequences (hyperlinks, window titles)
    #  - strip trailing carriage returns left over from the PTY line endings
    sed -i \
      -e '/^Script started on /d' \
      -e '/^Script done on /d' \
      -e 's/\x1b\[[0-9;?]*[a-zA-Z]//g' \
      -e 's/\x1b\][^\x07]*\x07//g' \
      -e 's/\r$//' \
      "$cache"
  elif [[ ! -s "$cache" ]]; then
    echo "cc: nothing captured yet" >&2
    return 1
  fi

  local bytes
  bytes=$(stat -c %s "$cache")
  if (( bytes > max_bytes )); then
    echo "cc: capture is $bytes bytes; clip.exe may truncate (~$max_bytes limit)" >&2
  fi
  clip.exe < "$cache" && echo "Copied ($bytes bytes, $(wc -l < "$cache") lines, exit=$rc)"
  return $rc
}
