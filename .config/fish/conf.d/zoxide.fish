# zoxide (brew) replaces jethrokuan/z: `z foo` jumps to the best match.
type -q zoxide; or return
zoxide init fish | source

# zi: pick from the directories zoxide knows, most used first, in television
# (the zoxide channel) instead of zoxide's own zi, which needs fzf.
# `zi foo` starts with foo typed in.
function zi --description 'Pick a directory zoxide knows and cd there'
    set -l dir (tv zoxide --inline --no-status-bar --input "$argv")
    test -n "$dir"; and cd $dir
end
