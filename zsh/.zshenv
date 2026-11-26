[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# Local secrets — sourced for ALL zsh invocations (interactive or not), not committed
if [[ -f "$HOME/.zshenv.local" ]]; then
  source "$HOME/.zshenv.local"
elif [[ -f "$HOME/dotfiles/zsh/.zshenv.local" ]]; then
  source "$HOME/dotfiles/zsh/.zshenv.local"
fi
