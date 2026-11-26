eval "$(/opt/homebrew/bin/brew shellenv)"

# User bins (~/.grok/bin, ~/.bun/bin, ~/.local/bin) are prepended in .zshrc.

# OrbStack integration
source ~/.orbstack/shell/init.zsh 2>/dev/null || :
