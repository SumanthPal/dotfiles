#!/bin/sh
# Record an agent's state on its own tmux pane so the status line can read it.
# Called from agent hooks: agent-state.sh <working|done|idle|input|off> [agent-name]
[ -n "$TMUX_PANE" ] || exit 0
state=$1
agent=${2:-claude}
if [ "$state" = off ]; then
  tmux set -pu -t "$TMUX_PANE" @agent_state \; set -pu -t "$TMUX_PANE" @agent \; set -pu -t "$TMUX_PANE" @agent_status
elif [ "$state" = working ] || [ "$state" = idle ]; then
  # Reset completion memory at startup/new work, even if the entire run
  # finishes between status polls. Explicit idle also clears aborted work.
  tmux set -p -t "$TMUX_PANE" @agent_state "$state" \; set -p -t "$TMUX_PANE" @agent "$agent" \; set -pu -t "$TMUX_PANE" @agent_status
else
  tmux set -p -t "$TMUX_PANE" @agent_state "$state" \; set -p -t "$TMUX_PANE" @agent "$agent"
fi
# Redraw now instead of waiting for status-interval.
tmux refresh-client -S 2>/dev/null
exit 0
