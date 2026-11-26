#!/usr/bin/env bash
# Pick a project folder and switch to its session, creating it if needed. ` then o.
# Lists ~/projects/* first, then zoxide's frecent dirs. $1 is the client to switch.
client="$1"

dir=$(
  {
    find "$HOME/projects" -mindepth 1 -maxdepth 1 -type d ! -name '.*'
    zoxide query -l 2>/dev/null
  } | awk '!seen[$0]++' | sed "s|^$HOME|~|" |
    fzf --reverse --no-info --prompt='project> ' --scheme=path \
      --color='bg:-1,bg+:#283457,fg:#a9b1d6,fg+:#c0caf5,hl:#7aa2f7,hl+:#7dcfff,prompt:#7aa2f7,pointer:#7aa2f7'
) || exit 0
dir="${dir/#\~/$HOME}"

# tmux session names can't contain . or :
name=$(basename "$dir" | tr '.:' '__')

tmux has-session -t "=$name" 2>/dev/null || tmux new-session -d -s "$name" -c "$dir"
tmux switch-client -c "$client" -t "=$name"
