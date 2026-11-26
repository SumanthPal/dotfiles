# Bash reads this file for login shells and ignores .profile when it exists, so source
# .profile explicitly to keep shared setup in one place.
[[ -f "$HOME/.profile" ]] && . "$HOME/.profile"
