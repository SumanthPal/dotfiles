# dotfiles

Managed with [GNU Stow](https://www.gnu.org/software/stow/). One directory per tool ("package"); each package mirrors the layout of `$HOME`, and `stow` symlinks the contents back into `$HOME`.

## Usage

```bash
cd ~/dotfiles

# link a package into $HOME
stow -t ~ zsh

# link everything
stow -t ~ */

# unlink a package
stow -t ~ -D zsh

# re-link after adding/removing files inside a package
stow -t ~ -R zsh
```

## Fresh machine

```bash
git clone --recurse-submodules https://github.com/SumanthPal/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh          # installs brew deps, stows, tpm, oh-my-zsh
# or manual:
brew bundle --file=Brewfile
mkdir -p ~/.agents/skills ~/.config   # REQUIRED: stow folds a whole dir into one
                                     # symlink if the target does not exist yet
stow -t ~ zsh bash git vim tmux agents herdr nvim ghostty
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm  # then tmux → prefix+I
```

Secrets: copy `zsh/.zshenv.local.example` → `zsh/.zshenv.local` (or `~/.zshenv.local`, both gitignored and sourced by `.zshrc` — see `install.sh` Step 10 which creates + links it idempotently) and add `ZOTGPT_API_KEY` / `GOOGLE_VERTEX_*` etc.

## Packages

| Package | Files |
|---|---|
| `zsh` | `.zshrc`, `.zprofile`, `.zshenv` (secrets in `.zshenv.local`, gitignored) |
| `bash` | `.bash_profile`, `.bash_completion`, `.profile` |
| `git` | `.gitconfig`, `.gitignore_global` |
| `vim` | `.vimrc` |
| `tmux` | `.tmux.conf` only. Plugins are not tracked — on a fresh machine run `git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm`, then prefix+I inside tmux. |
| `agents` | `AGENTS.md` → `~/AGENTS.md` (shared AI-harness rules), plus `.agents/skills/` → `~/.agents/skills/` (`grilling`, `grill-me`, `wait-what`, `shortest-path`). Other skills there are installed out of band and untracked. Note: `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md` currently include only `RTK.md`, **not** `AGENTS.md` — see the wiring section in `agents/AGENTS.md`. |
| `herdr` | `.config/herdr/config.toml` (plugins.json/session.json/logs gitignored — runtime state) |
| `ghostty` | `Library/Application Support/com.mitchellh.ghostty/config.ghostty` — macOS Ghostty reads this path, **not** `~/.config/ghostty/config`. Font comes from the `font-jetbrains-mono-nerd-font` cask in the Brewfile; the family name must be `JetBrainsMono Nerd Font Mono` exactly or Ghostty silently falls back. |
| `nvim` | `.config/nvim` — git **submodule** of [SumanthPal/nvim-dotfiles](https://github.com/SumanthPal/nvim-dotfiles); clone with `git clone --recurse-submodules` |

## oh-my-zsh plugins

`zsh-autosuggestions` and `zsh-syntax-highlighting` come from brew, but oh-my-zsh only
resolves `plugins=(...)` from `$ZSH/plugins` and `$ZSH_CUSTOM/plugins` — it never looks
in brew's `share/`. Each therefore needs a shim:

```
~/.oh-my-zsh/custom/plugins/<name>/<name>.plugin.zsh -> $(brew --prefix)/share/<name>/<name>.zsh
```

`install.sh` step 6b creates both idempotently. Without them the plugins fail silently —
no error, just no autosuggestions or highlighting. `history-substring-search` is
oh-my-zsh's own builtin and needs neither a shim nor a formula.

## Updating the Brewfile

`Brewfile` mirrors `brew leaves` (formulas installed on request) plus the taps they need.
After installing something you want on every machine:

```bash
cd ~/dotfiles
# what is installed but not yet listed:
comm -23 <(brew leaves | sort) <(grep -oE '^brew "[^"]+"' Brewfile | sed 's/brew "//;s/"//' | sort)
# what is listed but no longer installed:
comm -13 <(brew leaves | sort) <(grep -oE '^brew "[^"]+"' Brewfile | sed 's/brew "//;s/"//' | sort)
```

Add or drop the lines by hand so the grouping comments stay meaningful.

Expected output: the second command prints `python@3.14` and nothing else. That is the
one deliberate exception — it is only installed as a dependency of other formulas (so it
never appears in `brew leaves`) but is pinned explicitly so a fresh machine gets the
interpreter deterministically. The first command should print nothing.

Note: `brew bundle check` reports *outdated* formulas as unmet dependencies, so it can
fail even when everything listed is installed. Run `brew upgrade` first if you want a
clean check.

Tools installed outside brew (`herdr`, `bun`, `ccstatusline`, oh-my-zsh, tpm) are listed
as comments at the bottom of the Brewfile as a fresh-machine checklist.

## Adding a new dotfile

```bash
mkdir -p ~/dotfiles/<tool>
mv ~/.<file> ~/dotfiles/<tool>/.<file>
cd ~/dotfiles && stow -t ~ <tool>
```

For files under `~/.config/`, mirror the path inside the package (e.g. `~/dotfiles/foo/.config/foo/config.toml`).


