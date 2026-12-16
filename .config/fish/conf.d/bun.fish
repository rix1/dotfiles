# The bun installer appends this to config.fish; it lives here instead, and
# only where bun is installed in ~/.bun. Absent when bun comes from Homebrew.
if test -d $HOME/.bun/bin
    set --export BUN_INSTALL $HOME/.bun
    fish_add_path --global $BUN_INSTALL/bin
end
