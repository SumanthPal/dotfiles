#!/usr/bin/env bash
# Bootstrap a fresh Mac from zero. Idempotent — safe to re-run.
set -euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"

info() { printf "\033[1;34m==>\033[0m %s\n" "$*"; }
ok()   { printf "\033[1;32m✔\033[0m %s\n" "$*"; }

# 1. Xcode CLT (needed for git, brew)
if ! xcode-select -p &>/dev/null; then
  info "Installing Xcode Command Line Tools..."
  xcode-select --install || true
  echo "  Rerun this script after CLT finishes installing."
  exit 0
fi

# 2. Homebrew
if ! command -v brew &>/dev/null; then
  info "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  # Apple Silicon installs to /opt/homebrew, Intel to /usr/local. Hardcoding the ARM
  # path fails silently on Intel (eval of a missing command is a no-op under set -e).
  for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [[ -x "$_brew" ]] && eval "$("$_brew" shellenv)" && break
  done
else
  ok "Homebrew present"
fi

# 3. Clone / update dotfiles
if [[ ! -d "$DOTFILES_DIR/.git" ]]; then
  info "Cloning dotfiles..."
  git clone --recurse-submodules git@github.com:SumanthPal/dotfiles.git "$DOTFILES_DIR" 2>/dev/null \
    || git clone --recurse-submodules https://github.com/SumanthPal/dotfiles.git "$DOTFILES_DIR"
else
  info "Updating dotfiles..."
  git -C "$DOTFILES_DIR" pull --rebase --autostash || true
  git -C "$DOTFILES_DIR" submodule update --init --recursive || true
fi
cd "$DOTFILES_DIR"

# 4. Brew bundle (everything in Brewfile)
if [[ -f Brewfile ]]; then
  info "brew bundle (this takes a few minutes on first run)..."
  brew bundle --file=Brewfile || true
else
  echo "No Brewfile found — skipping brew bundle"
fi

# 5. Stow — link dotfiles into $HOME
info "Stowing dotfiles..."
brew list stow &>/dev/null || brew install stow
# Pre-create dirs that hold a MIX of tracked and untracked content. Without this, stow
# tree-folds the whole directory into a single symlink at ~/.agents (or ~/.agents/skills),
# and skills later installed out of band would be written inside the dotfiles repo.
mkdir -p "$HOME/.agents/skills" "$HOME/.config"
# herdr runtime files (plugins.json etc.) are gitignored; --adopt avoids conflicts if they exist pre-stow
for pkg in zsh bash git vim tmux agents herdr nvim ghostty; do
  if [[ -d "$pkg" ]]; then
    echo "  stow $pkg"
    if [[ "$pkg" == "herdr" ]]; then
      stow --adopt -t "$HOME" -R "$pkg" 2>&1 | sed 's/^/    /' || true
    else
      stow -t "$HOME" -R "$pkg" 2>&1 | sed 's/^/    /' || true
    fi
  fi
done

# 6. oh-my-zsh (only if not already)
# Guard on oh-my-zsh.sh, NOT on the directory: step 6b can create
# ~/.oh-my-zsh/custom/plugins/... even when the install failed, and a bare -d test would
# then report "present" forever and never retry, leaving every shell broken at
# `source $ZSH/oh-my-zsh.sh`.
if [[ ! -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]]; then
  info "Installing oh-my-zsh..."
  # --keep-zshrc is REQUIRED. Without it the installer moves ~/.zshrc aside to
  # ~/.zshrc.pre-oh-my-zsh and writes its own template -- and it explicitly tests for
  # symlinks ([ -f ] || [ -h ]), so it happily clobbers the one stow just created in
  # step 5. --unattended sets OVERWRITE_CONFIRMATION=no, so it does this with no prompt.
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc || true
  # Belt and braces: if an older run (or a future installer change) still displaced the
  # symlink, restore it rather than leaving the user with stock oh-my-zsh config.
  if [[ ! -L "$HOME/.zshrc" ]]; then
    echo "  ~/.zshrc is not a symlink after oh-my-zsh install — re-stowing zsh"
    stow -t "$HOME" -R zsh 2>&1 | sed 's/^/    /' || true
  fi
else
  ok "oh-my-zsh present"
fi

# 6b. oh-my-zsh plugin shims
# oh-my-zsh resolves `plugins=(...)` ONLY from $ZSH/plugins and $ZSH_CUSTOM/plugins --
# it never looks in brew's share/ dir. The brew formulas provide the source, but each
# plugin still needs a $ZSH_CUSTOM/plugins/<name>/<name>.plugin.zsh entrypoint pointing
# at it. Without these two shims, autosuggestions and syntax highlighting silently do
# not load. Uses `brew --prefix` so this works on both Apple Silicon and Intel.
# Only run if oh-my-zsh actually installed -- otherwise the mkdir below would create
# ~/.oh-my-zsh/custom/... and permanently wedge step 6's guard (see note there).
# `brew --prefix` is guarded because under `set -e` a failed command substitution in an
# assignment aborts the whole script (rc 127), which would strand a half-stowed machine.
if [[ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]]; then
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
BREW_PREFIX="$(brew --prefix 2>/dev/null || echo /opt/homebrew)"
for plug in zsh-autosuggestions zsh-syntax-highlighting; do
  src="$BREW_PREFIX/share/$plug/$plug.zsh"
  dest_dir="$ZSH_CUSTOM/plugins/$plug"
  if [[ -f "$src" ]]; then
    mkdir -p "$dest_dir"
    ln -sfn "$src" "$dest_dir/$plug.plugin.zsh"
    ok "omz shim: $plug"
  else
    echo "  skip $plug — $src not found (is the brew formula installed?)"
  fi
done
else
  echo "  skip omz shims — oh-my-zsh not installed"
fi
# NOTE: history-substring-search is oh-my-zsh's OWN builtin plugin, so it needs no shim
# and no brew formula. See the Brewfile comment in the shell section.

# 7. tmux plugin manager
if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
  info "Installing tpm (tmux plugin manager)..."
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm || true
else
  ok "tpm present"
fi
echo "  → inside tmux, press prefix+I to install plugins"

# 8. git-lfs, gh auth hint
git lfs install 2>/dev/null || true

# 9. nvim lazy.nvim bootstrap — just opening nvim triggers it
info "Neovim plugins will auto-install on first nvim launch (lazy.nvim)"

# 10. Secrets
if [[ ! -f "$DOTFILES_DIR/zsh/.zshenv.local" && ! -f "$HOME/.zshenv.local" ]]; then
  info "Creating zsh/.zshenv.local from example (fill in your keys)..."
  cp "$DOTFILES_DIR/zsh/.zshenv.local.example" "$DOTFILES_DIR/zsh/.zshenv.local"
  chmod 600 "$DOTFILES_DIR/zsh/.zshenv.local"
  echo "  → edit $DOTFILES_DIR/zsh/.zshenv.local and add ZOTGPT_API_KEY etc."
  # ensure HOME link exists (stow already ran before this, so link manually to avoid drift on re-clone)
  if [[ ! -e "$HOME/.zshenv.local" ]]; then
    ln -sf "$DOTFILES_DIR/zsh/.zshenv.local" "$HOME/.zshenv.local" 2>/dev/null || true
  fi
fi
# drift fix: if repo has .zshenv.local but HOME does not (e.g., after git pull that added the file), link it
if [[ -f "$DOTFILES_DIR/zsh/.zshenv.local" && ! -e "$HOME/.zshenv.local" ]]; then
  ln -sf "$DOTFILES_DIR/zsh/.zshenv.local" "$HOME/.zshenv.local" 2>/dev/null || true
fi

ok "Done. Restart shell or: exec zsh"
echo ""
echo "Next steps:"
echo "  gh auth login"
echo "  nvim  # let lazy.nvim install"
echo "  tmux  # prefix+I"
