# Shared bash login config. .bash_profile sources this, so put common setup HERE only.
# (Bash reads .bash_profile and ignores .profile entirely when both exist, so keeping
# duplicate content in both files meant .profile was dead code.)

# rustup is installed via brew, but brew's rustup does not create ~/.cargo/env until
# `rustup default stable` has been run — so this must be guarded or fresh machines error.
[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"
