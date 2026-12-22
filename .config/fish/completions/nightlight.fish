# nightlight (~/.config/src/nightlight.m, built by dotfiles-setup): Night Shift.
# nn wraps it, so it gets these too.
set -l cmds on off status toggle temp schedule help
complete -c nightlight -f
complete -c nightlight -n "not __fish_seen_subcommand_from $cmds" -a on -d 'Switch on until the next scheduled change'
complete -c nightlight -n "not __fish_seen_subcommand_from $cmds" -a off -d 'Switch off until the next scheduled change'
complete -c nightlight -n "not __fish_seen_subcommand_from $cmds" -a status -d 'Show whether it is on'
complete -c nightlight -n "not __fish_seen_subcommand_from $cmds" -a toggle -d 'Toggle on or off'
complete -c nightlight -n "not __fish_seen_subcommand_from $cmds" -a temp -d 'Show or set the warmth'
complete -c nightlight -n "not __fish_seen_subcommand_from $cmds" -a schedule -d 'Show or set the schedule'
complete -c nightlight -n "not __fish_seen_subcommand_from $cmds" -a help -d 'Print help'
complete -c nightlight -n "__fish_seen_subcommand_from temp" -a '0 25 50 75 100 3500K 4500K 6000K' -d 'Warmth (0-100) or kelvin'
complete -c nightlight -n "__fish_seen_subcommand_from schedule" -a start -d 'Sunset to sunrise'
complete -c nightlight -n "__fish_seen_subcommand_from schedule" -a stop -d 'Stop the schedule'
