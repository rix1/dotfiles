
# alias l='ls -hltr'
# alias ll="ls -haltr"
#
alias l='eza -lh --no-user --no-permissions --sort=modified --git --git-ignore'
alias ll='eza -lh --all --no-user --no-permissions --sort=modified --git'

alias gcmsg='git commit -m'

alias cat=bat

alias pp=pnpm

alias wip='git add . && git commit -m "wip"'

alias tree='eza -T'
alias dserve='deno run --allow-net=:3000 --allow-read=. jsr:@std/http/file-server --port 3000 .'

alias md=glow
