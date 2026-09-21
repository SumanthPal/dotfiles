[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

[[ -d "$HOME/.foundry/bin" ]] && export PATH="$PATH:$HOME/.foundry/bin"   # foundry not installed here

# Local secrets — sourced for ALL zsh invocations (interactive or not), not committed
if [[ -f "$HOME/.zshenv.local" ]]; then
  source "$HOME/.zshenv.local"
elif [[ -f "$HOME/dotfiles/zsh/.zshenv.local" ]]; then
  source "$HOME/dotfiles/zsh/.zshenv.local"
fi

# herdr panes don't render kitty graphics: make pi fall back to text indicators
# instead of blank reserved rows. Raw Ghostty tabs keep full inline images.
[[ -n "$HERDR_ENV" ]] && export PI_IMAGE_PROTOCOL=none
