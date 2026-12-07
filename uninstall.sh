#!/bin/bash
set -eu

if (( EUID == 0 || $# > 1 )) || [[ ${1-} != '' && ${1-} != --purge ]]; then
    printf 'Run ./uninstall.sh [--purge] as your Omarchy user, without sudo.\n' >&2
    exit 1
fi

for tool in systemctl busctl sleep rm find; do
    command -v "$tool" >/dev/null || { printf 'Missing command: %s\n' "$tool" >&2; exit 1; }
done

config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/winsounds
data_dir=${XDG_DATA_HOME:-$HOME/.local/share}/winsounds
state_dir=${XDG_STATE_HOME:-$HOME/.local/state}/winsounds
unit=winsounds-shutdown.service
unit_dir=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user

if [[ -f $unit_dir/$unit ]]; then
    busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager StopUnit ss "$unit" replace
    for ((attempt=0; attempt<12; attempt++)); do
        active=$(busctl --user get-property org.freedesktop.systemd1 \
            /org/freedesktop/systemd1/unit/winsounds_2dshutdown_2eservice \
            org.freedesktop.systemd1.Unit ActiveState 2>/dev/null) || active=
        [[ -z $active || $active == 's "inactive"' || $active == 's "failed"' ]] && break
        sleep 1
    done
    if [[ -n $active && $active != 's "inactive"' && $active != 's "failed"' ]]; then
        printf 'The shutdown service is still running; nothing else was removed.\n' >&2
        exit 1
    fi
    systemctl --user --root=/ disable "$unit"
    rm -- "$unit_dir/$unit"
    busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager Reload
fi

plugin_id=fleketbreaker.winsounds
plugin_dir=${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$plugin_id
if [[ -e $plugin_dir || -L $plugin_dir ]]; then
    if command -v omarchy >/dev/null && ! omarchy plugin disable "$plugin_id" >/dev/null; then
        printf 'Could not remove the bar icon. Run: omarchy plugin disable %s\n' "$plugin_id" >&2
    fi
    find "$plugin_dir" -depth -delete
    if command -v omarchy-shell >/dev/null; then omarchy-shell shell rescanPlugins >/dev/null || :; fi
fi

for path in "$HOME/.local/bin/winsounds" "$HOME/.config/omarchy/hooks/post-boot.d/50-winsounds"; do
    if [[ -e $path || -L $path ]]; then rm -- "$path"; fi
done

if [[ ${1-} == --purge ]]; then
    printf 'Delete this Winsounds data? [y/N]\n%s\n%s\n%s\n' "$config_dir" "$data_dir" "$state_dir"
    IFS= read -r answer || answer=
    if [[ $answer == [yYsS] ]]; then
        for path in "$config_dir" "$data_dir" "$state_dir"; do
            if [[ -e $path || -L $path ]]; then find "$path" -depth -delete; fi
        done
        printf 'Winsounds and its data were removed.\n'
        exit 0
    fi
fi

printf 'Winsounds uninstalled. Sounds, catalog and settings were kept.\n'
