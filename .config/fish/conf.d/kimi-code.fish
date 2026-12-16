# The kimi-code installer appends this to config.fish with a hard-coded home
# path; it lives here instead, and only where kimi-code is installed.
test -d $HOME/.kimi-code/bin; and fish_add_path --global $HOME/.kimi-code/bin
