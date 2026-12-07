#!/bin/bash
set -eu
umask 077

if (( $# != 0 || EUID == 0 )); then
    printf 'Ejecutá ./install.sh como usuario de Omarchy, sin argumentos ni sudo.\n' >&2
    exit 1
fi

for tool in bash install cmp curl sha256sum timeout flock mktemp mv rm systemctl busctl \
    systemd-inhibit gdbus pw-play pactl wpctl; do
    command -v "$tool" >/dev/null || { printf 'Falta el comando %s.\n' "$tool" >&2; exit 1; }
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

# Plugin de la barra: se reemplaza entero para no dejar archivos viejos.
plugin_id=fleketbreaker.winsounds
plugin_dir=${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$plugin_id
# La barra ya cargada conserva el código anterior aunque se recarguen los
# plugins; si el panel cambió, hay que reiniciarla (D12).
plugin_updated=0
if [[ -e $plugin_dir || -L $plugin_dir ]]; then
    if ! diff -rq plugin "$plugin_dir" >/dev/null 2>&1; then plugin_updated=1; fi
    rm -rf -- "$plugin_dir"
fi
install -D -m 644 -t "$plugin_dir" plugin/manifest.json plugin/BarWidget.qml
install -D -m 644 -t "$plugin_dir/i18n" plugin/i18n/*.json
bar_ready=0
if command -v omarchy-shell >/dev/null && command -v omarchy >/dev/null &&
    omarchy-shell shell rescanPlugins >/dev/null &&
    omarchy plugin enable "$plugin_id" --section right >/dev/null; then
    bar_ready=1
    if (( plugin_updated )) && ! omarchy-restart-shell >/dev/null; then
        printf 'Para ver el panel actualizado, ejecutá: omarchy restart shell\n' >&2
    fi
fi

systemctl --user --root=/ enable "$unit"
busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager Reload
busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager "$operation" ss "$unit" replace
if ! "$program" fetch; then
    printf 'Quedó instalado. Ejecutá winsounds fetch para reintentar las descargas pendientes.\n' >&2
    exit 1
fi
printf 'Winsounds instalado. Para comprobarlo, ejecutá winsounds doctor.\n'
if (( ! bar_ready )); then
    printf 'No se pudo agregar el ícono a la barra. Ejecutá:\n  omarchy-shell shell rescanPlugins\n  omarchy plugin enable %s --section right\n' "$plugin_id" >&2
fi
