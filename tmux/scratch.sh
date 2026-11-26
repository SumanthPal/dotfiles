#!/usr/bin/env bash
# Runs inside the ` t popup. Creates the scratch session once, then attaches.
# Options are set on the session by name; chaining them after new-session hits another session.
if ! tmux has-session -t '=scratch' 2>/dev/null; then
  tmux new-session -d -s scratch -c "$PWD"
  tmux set -t 'scratch:' status off
  # Exiting the shell closes the popup instead of switching to another session.
  tmux set -t 'scratch:' detach-on-destroy on
fi
TMUX= exec tmux attach-session -t '=scratch'
