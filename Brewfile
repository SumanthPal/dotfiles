# Brewfile — mirrors the formulas installed on request (`brew leaves`) on this machine.
# Run: brew bundle --file=~/dotfiles/Brewfile   (or ./install.sh does it)
# Refresh after installing something new (see README "Updating the Brewfile").
# One documented exception to the leaves rule: python@3.14 — see the Python section.

tap "rtk-ai/tap"      # rtk — token-optimized shell proxy (see agents/AGENTS.md)
tap "vjeantet/tap"    # alerter — macOS notifications from scripts

# Shell / dotfiles core
brew "stow"
brew "zsh"
brew "zsh-autosuggestions"
brew "zsh-syntax-highlighting"
# NOTE: history-substring-search comes from oh-my-zsh's builtin plugin (see .zshrc
# `plugins=`), so the zsh-history-substring-search formula is deliberately not installed.
brew "tmux"
brew "neovim"
brew "vim"        # .vimrc fallback
brew "git"
brew "git-lfs"
brew "gh"

# CLI replacements used in .zshrc aliases / init
brew "eza"        # ls
brew "bat"        # cat
brew "fd"         # find
brew "ripgrep"    # rg
brew "fzf"
brew "zoxide"     # z
brew "tree"
brew "tlrc"       # tldr client — backs the `help` alias
brew "thefuck"
brew "mcfly"      # ctrl-r history

# Dev helpers
brew "lazygit"
brew "worktrunk"  # git worktree helper used with herdr
brew "node"
brew "rustup"     # cargo toolchain installer

# Python
# python@3.14 is currently only present as a dependency of other formulas, so it does
# NOT show up in `brew leaves` — it is listed explicitly anyway so a fresh machine gets
# the interpreter deterministically instead of inheriting whatever a dep pulls in.
# This is the one deliberate exception to the "mirrors brew leaves" rule above.
# Bump this pin when a newer python@3.x becomes current.
brew "python@3.14"      # provides python3 / pip3 (3.14.7 as of this commit)
brew "uv"               # python package/venv manager — also installs standalone toolchains

# Agent rig
brew "rtk-ai/tap/rtk"   # rtk proxy — wired into Claude via the PreToolUse Bash hook
brew "vjeantet/tap/alerter"

# Misc tools
brew "bpytop"           # system monitor
brew "poppler"          # pdftotext etc. — used by the read-bin-docs skill
brew "redis"
brew "typst"            # typesetting
brew "imessage-exporter"
brew "sherlock"         # username search

# Casks
# Ghostty itself is installed manually (not via cask) — only the font is managed here.
# The family name Ghostty needs is "JetBrainsMono Nerd Font Mono"; see ghostty/ config.
cask "font-jetbrains-mono-nerd-font"

# Not brew-managed (installed out of band, kept here as a fresh-machine checklist):
#   herdr        -> ~/.local/bin/herdr
#   bun          -> curl -fsSL https://bun.sh/install | bash
#   ccstatusline -> bun install -g ccstatusline
#   oh-my-zsh    -> install.sh step 6
#   tpm          -> install.sh step 7
