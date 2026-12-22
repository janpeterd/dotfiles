# Global agent instructions

## Shell

Commands run in a **non-interactive shell** (zsh here; some agents use bash).
Interactive config (`.zshrc`, aliases, functions) is not loaded, so do not rely
on it.

- Write **bash-compatible** commands. Quote every expansion (`"$var"`,
  `"$(cmd)"`); zsh does not word-split unquoted parameters like bash.
- For bash-only features (`declare -a`, `mapfile`/`readarray`, `local -n`,
  `shopt`, `${var,,}`), wrap the snippet in `bash -lc '...'` or put it in a
  `#!/usr/bin/env bash` script.
- Use `command -v tool`, not `which tool`.
- Do not use zsh-only syntax in portable commands: glob qualifiers (`*(.)`),
  `setopt`, `zmodload`, `print -l`, `${(f)...}`, `$^array`.
- Do not `source ~/.zshrc` to obtain aliases; call the underlying command.

## Dotfiles

`$HOME` is managed by chezmoi. For dotfile changes, edit the source in
`~/.local/share/chezmoi` (or run `chezmoi edit --apply <path>`), then apply;
never edit a managed file directly in `$HOME`. Check drift with
`chezmoi status` and `chezmoi diff`. Machine-local secrets belong in
`~/.zshenv.local`.

## Tooling

- Prefer `rg`, `fd`, and `bat` when available.
- `java` and `mvn` default to sdkman's current versions; `sdk use` switches
  versions for the current shell.
- Report friction with JP's setup the moment you hit it (a confusing rule or doc, a
  slow, failing or repeated step, a tool or hook that misled you), in any repository:
  `jp feedback add --kind <confusion|friction|slow|repeat|wrong|idea> --area <tool|app> '<what happened>'`.

## Reference wiki

`~/Projects/wikis/dev` is a personal knowledge base of articles and syntheses on software development:
conventions, agents, repo setup, security, plus philosophies, mentalities and history. Consult it (`index.md` first) when asked about
those topics or when the user says "the wiki". It is reference material, not policy: pages say
what sources claim. What the user actually decided lives only in `wiki/positions/`. Do not edit it
unless asked; its own `AGENTS.md` governs work there.

## Interface taste

Defaults for any UI across repositories (a repo's own `docs/ui.md` or `DESIGN.md` takes precedence
and goes further):

- **Sentence case, no eyebrows, no all caps, no letter spacing** on UI labels (an AI smell); only
  data upper case by nature (codecs, digests, keys) keeps capitals.
- **Data over prose**: headings are names alone; compact indicators show only the value and
  icon/graph; no filler subtitles, security theatre, or marketing copy.
- **Flat, no nested cards**: do not wrap sections or inline blocks (thinking traces, tool calls,
  prompts) in cards inside cards; keep headers over content minimal.
- **No silent actions or nested scroll traps**: copy/refresh controls always show transient
  checkmark feedback; choice prompts expand inline in the main scroll flow rather than inside a
  height-capped inner scroll box or collapsed dropdowns.
- **Inspect screenshots before showing them**: open every rendered screenshot yourself, verify
  there are no overlaps, clipping, or console errors, and fix any defect before replying (state
  what you checked).
- **Dynamic information hierarchy**: separate foreground, background, and off-stage content by
  current context (reject equal-weight tabular dumps); protect destructive actions with inline
  arm-to-confirm or an explicit confirmation dialog.

## Reporting to JP

- His decisions (product, money, irreversible, outward-facing) follow the `decisions` skill:
  strictly one decision per message in plain Markdown, pick at the top, connected prose with
  concrete visuals/tables, naming the hinge and reversibility, with no multiple-choice question
  widgets or robotic trigger boilerplate. Work that does not hang on the answer goes on.
  Everything else is decided, done, then reported.
- A reply leads with what changed for him and what lands next, in a few lines. A notice that
  changes nothing for him gets one line.
- Inline key findings (short tables or bullets) directly in the reply rather than deferring the
  answer to local file paths that do not open on mobile; use `share_file` for large shareable
  artifacts.
- A command for him to run is one copy-paste line starting with `cd <absolute path> &&`.
