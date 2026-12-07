#!/bin/bash
set -eu
umask 077

if (( $# != 0 || EUID == 0 )); then
    printf 'Run ./install.sh as your Omarchy user, without arguments or sudo.\n' >&2
    exit 1
fi

for tool in bash install cmp curl sha256sum timeout flock mktemp mv rm systemctl busctl \
    systemd-inhibit gdbus pw-play pactl wpctl; do
    command -v "$tool" >/dev/null || { printf 'Missing command: %s\n' "$tool" >&2; exit 1; }
done

if [[ ${BASH_SOURCE[0]} == */* ]]; then cd -- "${BASH_SOURCE[0]%/*}"; fi
config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/winsounds
data_dir=${XDG_DATA_HOME:-$HOME/.local/share}/winsounds
state_dir=${XDG_STATE_HOME:-$HOME/.local/state}/winsounds
program=$HOME/.local/bin/winsounds
unit=winsounds-shutdown.service
unit_dir=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
operation=StartUnit
if [[ -f $unit_dir/$unit ]] && ! cmp -s "systemd/$unit" "$unit_dir/$unit"; then
    operation=RestartUnit
fi

install -d -- "$config_dir" "$data_dir" "$state_dir"
install -D -m 755 bin/winsounds "$program"
install -D -m 755 hooks/post-boot.d/50-winsounds "$HOME/.config/omarchy/hooks/post-boot.d/50-winsounds"
install -D -m 644 "systemd/$unit" "$unit_dir/$unit"
install -m 644 catalog/catalog.tsv "$data_dir/catalog.tsv"
[[ -e $config_dir/config ]] || "$program" on

# Plugin de la barra. Tres casos (D13):
# - se ejecuta desde la carpeta del plugin (botón "Set up" o marketplace): no se copia;
# - la carpeta del plugin es un clon de git (omarchy plugin add): la maneja
#   omarchy plugin update y no se toca;
# - se ejecuta desde un clon del repo: se copian los archivos que usa el plugin.
plugin_id=fleketbreaker.winsounds
plugin_dir=${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$plugin_id
plugin_files=(manifest.json BarWidget.qml i18n/en.json i18n/es.json LICENSE README.md
    install.sh uninstall.sh bin/winsounds hooks/post-boot.d/50-winsounds
    "systemd/$unit" catalog/catalog.tsv)
[[ -f preview.png ]] && plugin_files+=(preview.png)
plugin_copy=1
if [[ -d $plugin_dir && $(pwd -P) == "$(cd -- "$plugin_dir" && pwd -P)" ]]; then
    plugin_copy=0
elif [[ -e $plugin_dir/.git ]]; then
    plugin_copy=0
    printf 'The bar plugin was added with git; update it with: omarchy plugin update %s\n' "$plugin_id"
fi
plugin_updated=0
bar_ready=1
if (( plugin_copy )); then
    # La barra ya cargada conserva el código anterior aunque se recarguen los
    # plugins; si el panel cambió, hay que reiniciarla (D12).
    if [[ -e $plugin_dir || -L $plugin_dir ]]; then
        for file in manifest.json BarWidget.qml i18n/en.json i18n/es.json; do
            cmp -s -- "$file" "$plugin_dir/$file" || plugin_updated=1
        done
        rm -rf -- "$plugin_dir"
    fi
    for file in "${plugin_files[@]}"; do
        mode=644
        [[ -x $file ]] && mode=755
        install -D -m "$mode" -- "$file" "$plugin_dir/$file"
    done
    bar_ready=0
    if command -v omarchy-shell >/dev/null && command -v omarchy >/dev/null &&
        omarchy-shell shell rescanPlugins >/dev/null &&
        omarchy plugin enable "$plugin_id" --section right >/dev/null; then
        bar_ready=1
        if (( plugin_updated )) && ! omarchy-restart-shell >/dev/null; then
            printf 'To see the updated panel, run: omarchy restart shell\n' >&2
        fi
    fi
fi

systemctl --user --root=/ enable "$unit"
busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager Reload
busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager "$operation" ss "$unit" replace
if ! "$program" fetch; then
    printf 'Installed, but some downloads failed. Run winsounds fetch to retry.\n' >&2
    exit 1
fi
printf 'Winsounds installed. To check it, run: winsounds doctor\n'
if (( ! bar_ready )); then
    printf 'Could not add the bar icon. Run:\n  omarchy-shell shell rescanPlugins\n  omarchy plugin enable %s --section right\n' "$plugin_id" >&2
fi
