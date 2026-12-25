# Neovim (LazyVim) with a transparent background

My `~/.config/nvim`. Works on any machine, including WSL.

## Install

Run `install.sh` from the repo root. It links `~/.config/nvim` to this folder.
lazy.nvim installs everything on first start.

To install only this config by hand, from the repo root:

```bash
mv ~/.config/nvim ~/.config/nvim.bak 2>/dev/null
ln -s "$PWD/general/nvim" ~/.config/nvim
```

To pull the latest plugin versions instead of the ones pinned in
`lazy-lock.json`, delete that file before starting, or run `:Lazy update`.

## Transparency: how the pieces fit

Neovim cannot make itself see-through. It only declines to paint a background,
and the terminal's own opacity setting shows through the gap. So two things
have to be set, in two different places.

### 1. The terminal

| Terminal         | Setting                                        |
| ---------------- | ---------------------------------------------- |
| Windows Terminal | `"useAcrylic": true`, `"opacity": 80`          |
| WezTerm          | `window_background_opacity = 0.8`              |
| Alacritty        | `window.opacity = 0.8`                         |
| kitty            | `background_opacity 0.8`                       |
| iTerm2           | Profiles > Window > Transparency               |

In Windows Terminal this goes on the WSL profile, not on the top-level
defaults, unless you want it everywhere.

### 2. Neovim

`lua/plugins/theme.lua` holds all of it. The theme is
[gruvbox.nvim](https://github.com/ellisonleao/gruvbox.nvim) with hard contrast.
Two things in there are worth knowing:

**Clear the cursor row yourself.** `transparent_mode` deliberately keeps
`CursorLine` filled so the cursor stays findable. A terminal paints any named
background colour as solid, so there is no half-transparent option. Clear the
fill and mark the row some other way instead:

```lua
CursorLine = { bg = "NONE", underline = true, sp = palette.dark2 }
```

Drop `underline` and `sp` if you would rather the row carry no mark at all.

**Give pickers their own selection colour.** gruvbox points the selected row in
pickers at `CursorLine`, and the underline above is too faint there. Link it to
`Visual` instead:

```lua
SnacksPickerListCursorLine = { link = "Visual" }
TelescopeSelection = { link = "Visual" }
```

## What else is in here

- `lua/plugins/diagnostics.lua` shows the cursor line's errors below the line,
  wrapped to the window. Neovim's own version cuts off long messages near the
  right edge. It is off inside CodeDiff, where the extra lines would push the
  two sides out of line
- `lua/plugins/lazygit.lua` makes lazygit (`Space g g`) fill the window and
  narrows its side lists, so the diff gets more room. The panel layout is in
  `general/lazygit/config.yml`, because Snacks can't write it
- `lua/plugins/codediff.lua` adds [CodeDiff](https://github.com/esmuellert/codediff.nvim)
  on `Space g v`. It lists changed files next to a side-by-side diff. `]c` goes
  to the next change, `]f` to the next file, `t` switches to an inline diff,
  `-` stages the file, `Space g e` hides the file list, `g?` shows every key and
  `q` closes it. It downloads a small prebuilt library on first use. Inside it
  the buffer bar is empty and the keys that switch or close buffers do nothing,
  because they would break its panes. Closing it drops the files it opened from
  the buffer list, except ones with unsaved changes
- `lua/plugins/biome.lua` checks every supported file with
  [Biome](https://biomejs.dev), but only formats in projects that use Biome.
  It expects `biome` on `PATH` and does not install it through Mason
- `lua/plugins/go.lua` makes golangci-lint check a Go file's package from the
  nearest `go.mod`, so linting works in a monorepo opened at its root. Files
  outside any module keep nvim-lint's default
- `lua/plugins/markdown.lua` makes saving a Markdown file wrap its prose at 80
  columns and line up its tables, using Prettier. A project's own Prettier
  config wins over this. `.markdownlint.yaml` stops the line length warning on
  table rows and code blocks, which cannot be wrapped
- `lua/plugins/inlay-hints.lua` turns off inlay hints, the grey type and
  parameter names the language server adds inside the code. `Space u h` still
  turns them on for the current buffer
- `lua/plugins/explorer.lua` shows the file explorer's preview over the editor
  area instead of in a small panel under the file list. In the explorer
  (`Space e`), `P` turns the preview on, and moving through the list shows
  each file without opening it as a buffer. `l` or `Enter` opens it for real
- `lua/plugins/neo-tree.lua` shows dotfiles and gitignored files in the tree
- `lua/plugins/remote-ssh.lua` adds [remote-nvim](https://github.com/amitds1997/remote-nvim.nvim)
  for editing on remote machines over SSH (`:RemoteStart`)
- `lazyvim.json` holds the language extras: Docker, Go, JSON, Markdown, SQL,
  Tailwind, TypeScript (vtsls, Biome)
- `lua/config/keymaps.lua` maps `Ctrl+j` / `Ctrl+k` to jump 10 lines down / up
  in normal mode. This replaces LazyVim's default of moving between windows
  with those keys (`Ctrl+w j` / `Ctrl+w k` still do that)
- `lua/config/keymaps.lua` maps `Alt+w` to close the current buffer, the same
  as `Space b d`. The window stays open and shows the next buffer. On macOS the
  terminal must send Option as Alt, which the Alacritty, kitty and Ghostty
  configs here already do
- `lua/config/keymaps.lua` also maps `Space r` to replace text in the whole
  file, like `Cmd+Shift+L` in VS Code. In normal mode it takes the word under
  the cursor, in visual mode the selection. Type the new text and watch every
  match change, then `Enter` to apply or `Esc` to cancel. A number first limits
  it to that many lines from the cursor down: `4 Space r` covers four lines
- `lua/config/keymaps.lua` also maps `Space g u` to show the current file's
  changes since the last commit as one `+` / `-` diff in a popup. `q` closes
  it. Unsaved edits are not included
- `lua/config/autocmds.lua` reloads files changed outside Neovim, by git or
  another tool, when you switch buffers or pause. LazyVim alone only checks
  when the terminal regains focus. Buffers with unsaved changes still ask first
- `lua/config/autocmds.lua` also clears errors left behind by a restarted
  language server. Neovim only clears them from buffers the old server was
  attached to, so other files could keep stale "undefined" errors
- The rest of `lua/config/` is unchanged from the LazyVim starter

## WSL notes

- A Nerd Font is needed for the icons. Install it on Windows and set it as the
  font in the Windows Terminal profile, not inside WSL.
- The language extras expect their toolchains on `PATH` in the WSL side: `node`
  for TypeScript and Tailwind, `go` for Go. Mason installs the servers, not the
  runtimes.
- Clipboard sharing with Windows works out of the box on WSL2 via `win32yank`,
  which Neovim finds on its own if it is on `PATH`.
