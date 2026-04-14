# WSL-tools

A small, opinionated collection of shell tools for WSL (Windows Subsystem for Linux).

One-line install. No dotfiles framework, no plugin manager, no daemon. Every tool is a
plain bash file under `tools/`, and the installer auto-sources them on shell startup.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/JonathanRosado/WSL-tools/main/install.sh | bash
```

Open a new shell, or `source ~/.bashrc`. That's the whole setup.

## Update

Re-run the install command. It's idempotent — pulls the latest, never duplicates the
`~/.bashrc` hook.

## Uninstall

```bash
sed -i '/# >>> wsl-tools >>>/,/# <<< wsl-tools <<</d' ~/.bashrc
rm -rf ~/.wsl-tools
```

## Tools

| Command | What it does |
|---------|--------------|
| [`cc`](#cc--copy-any-commands-output-to-the-windows-clipboard) | Run a command and copy its output to the Windows clipboard. |

---

## `cc` — copy any command's output to the Windows clipboard

Prefix a command with `cc` to run it AND pipe its stdout + stderr to `clip.exe`:

```bash
cc terraform plan
cc kubectl get pods -A
cc nebius compute instance list --format json
```

Then `Ctrl+V` into any Windows app — chat, email, docs, GitHub issues, Slack. No
mouse, no "select all / copy" dance, no terminal scrollback hunting.

Zero-arg `cc` re-copies the last capture (for when you already ran the command and
your hand-copy lost the first three lines):

```bash
cc
```

### Why this is not `command | tee | clip.exe`

Because that would break anything TTY-aware. Progress bars, colored output, readline,
nano, ncurses apps — they all check `isatty(stdout)` and switch to a degraded mode
when stdout is a pipe.

`cc` runs your command under a real PTY via `script(1)`, so `isatty()` is true and
every program behaves exactly as it does when you run it bare. The only thing that
changes is a side channel: output also lands in `~/.cc_last` and then on the clipboard.

### Under the hood

- `script --return --quiet --command "<your cmd>" ~/.cc_last`
- Typescript cleaned in-place: `Script started/done` banners dropped, ANSI CSI + OSC
  sequences stripped, trailing `\r` bytes removed
- Exit code of the wrapped command is propagated via `--return`; `cc`'s return code
  equals the command's
- No global `exec` redirect, no `PROMPT_COMMAND` mutation, no `DEBUG` trap. Commands
  run without `cc` are completely untouched.

### Caveats

- WSL `clip.exe` silently truncates past roughly 512 KiB of input. `cc` warns when
  your capture exceeds that; it still copies whatever Windows accepts.
- `~/.cc_last` is a single global cache — two `cc` invocations in concurrent shells
  will race over the file.
- OSC sequences terminated by ST (ESC + `\`) rather than BEL aren't stripped. Rare
  in CLI output; hyperlinks emitted by some newer TUIs may survive as escape garbage
  in the clipboard.
- Requires `script(1)` (util-linux 2.x+, installed by default on Ubuntu/Debian WSL
  distros) and `clip.exe` on `$PATH`.

## Contributing

Each tool is a self-contained `.sh` file under `tools/` that defines one or more bash
functions. The installer auto-sources every `tools/*.sh` on shell startup — drop a new
one in, open a new shell, done. Keep tools small, documented at the top of the file,
and safe to source (no side effects beyond defining functions or setting variables).

## License

MIT — see [LICENSE](LICENSE).
