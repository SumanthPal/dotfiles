# Bash reads this file for login shells and ignores .profile when it exists, so source
# .profile explicitly to keep shared setup in one place.
[[ -f "$HOME/.profile" ]] && . "$HOME/.profile"

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
# Guarded: miniconda is NOT in the Brewfile and is absent on a fresh machine. Unguarded,
# the else-branch prepends a nonexistent /opt/miniconda3/bin to PATH on every login.
if [ -d "/opt/miniconda3" ]; then
    __conda_setup="$('/opt/miniconda3/bin/conda' 'shell.bash' 'hook' 2> /dev/null)"
    if [ $? -eq 0 ]; then
        eval "$__conda_setup"
    elif [ -f "/opt/miniconda3/etc/profile.d/conda.sh" ]; then
        . "/opt/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="/opt/miniconda3/bin:$PATH"
    fi
    unset __conda_setup
fi
# <<< conda initialize <<<
