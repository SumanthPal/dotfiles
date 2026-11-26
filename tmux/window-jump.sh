#!/usr/bin/env bash
# Fuzzy-pick any window in any session and jump to it. ` then j.
# $1 is the client to switch; a popup can't tell which client opened it.
client="$1"

target=$(
  tmux list-windows -a -F \
    $'=#{session_name}:#{window_index}\t#{session_name}\t#{window_index}: #{window_name}\t#{b:pane_current_path}#{?window_active,  ●,}' |
    awk -F'\t' -v OFS='\t' '{ printf "%s\t%-14s\t%-28s\t%s\n", $1, $2, $3, $4 }' |
    fzf --delimiter=$'\t' --with-nth=2.. \
      --reverse --no-info --prompt='window> ' \
      --color='bg:-1,bg+:#283457,fg:#a9b1d6,fg+:#c0caf5,hl:#7aa2f7,hl+:#7dcfff,prompt:#7aa2f7,pointer:#7aa2f7'
) || exit 0

tmux switch-client -c "$client" -t "${target%%$'\t'*}"
