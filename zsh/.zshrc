# 1. Completions
# fpath must be extended BEFORE oh-my-zsh loads (it runs compinit itself, see
# oh-my-zsh.sh). A manual compinit here used to run a second, redundant pass and missed
# completions from omz-loaded plugins; omz now owns the single compinit call.
fpath=($HOME/.local/share/zsh-completion/completions $fpath)
fpath=($HOME/.grok/completions/zsh $fpath)
ZSH_THEME="robbyrussell"

# 2. Path & Environment (Consolidated)
typeset -U path  # Prevents PATH from getting duplicate entries
# Prepend only dirs that exist. Last entry lands at the front.
# Result: ~/.grok/bin, ~/.bun/bin, ~/.local/bin, then brew/system.
# ~/.cargo/bin comes from .zshenv and ends up behind these.
# Secrets live in .zshenv (sourced for every zsh, including non-interactive).
for _p in "$HOME/.local/bin" "$HOME/.bun/bin" "$HOME/.grok/bin"; do
  [[ -d "$_p" ]] && path=("$_p" $path)
done
unset _p
# Drop entries whose directories are gone (stale /etc/paths.d, unmounted cryptex).
path=(${^path}(N-/))
export PATH
export ZSH="$HOME/.oh-my-zsh"
export BUN_INSTALL="$HOME/.bun"
# 3. Zsh Options
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT AUTO_CD
setopt APPEND_HISTORY SHARE_HISTORY HIST_EXPIRE_DUPS_FIRST 
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_VERIFY EXTENDED_HISTORY
HISTSIZE=10000
SAVEHIST=10000
export VISUAL="nvim"
# 4. Plugins (Removed 'z' since you use 'zoxide')
plugins=(
    git zsh-autosuggestions zsh-syntax-highlighting 
    history-substring-search sudo extract dirhistory macos
)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#8a8a8a,bold"
source $ZSH/oh-my-zsh.sh

# 5. Tool Initializations (Late loading improves speed)
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
command -v zoxide  >/dev/null && eval "$(zoxide init zsh)"
command -v thefuck >/dev/null && eval "$(thefuck --alias)"
command -v mcfly >/dev/null && eval "$(mcfly init zsh)"   # modern mcfly: no mcfly.zsh file ships
[ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"

# 6. Aliases
alias v='nvim'
alias cl="clear"
alias ..="cd .."
alias ...="cd ../.."
alias ~="cd ~"
alias rm='rm -i'
alias help="tldr"

# Git Aliases
alias gs="git status"
alias ga="git add ."
alias gc="git commit -m"
alias gp="git push"
alias gl="git log --oneline --graph --decorate"

# Modern Replacements
alias ls="eza --icons --group-directories-first"
alias ll="eza -la --icons --group-directories-first"
alias lt="eza -T --icons --git-ignore"
alias find="fd"
alias cat="bat"
alias lg="lazygit"
alias icat="kitten icat"

# 7. Custom Functions (The "Power User" stuff)

# Fast C++ Run
runcpp() {
    [[ -z "$1" ]] && { echo "Usage: runcpp filename.cpp"; return 1 }
    g++ -std=c++17 -O2 "$1" -o /tmp/a.out && /tmp/a.out
}

# Create and enter directory
mkcd() { mkdir -p "$1" && cd "$1"; }

# Simple FZF file opener (opens in nvim)
fo() {
  local file
  file=$(fd --type f | fzf --preview 'bat --color=always {}')
  [[ -n "$file" ]] && nvim "$file"
}





if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi
