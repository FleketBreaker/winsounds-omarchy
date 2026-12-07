# Winsounds para Omarchy

Al iniciar una sesión gráfica, Winsounds elige una edición histórica de Windows y reproduce su sonido de inicio. Al apagar o reiniciar normalmente, intenta reproducir el cierre de esa misma edición. El [catálogo](catalog/CATALOG.md) documenta los sonidos, sus fuentes y los casos pendientes de verificar.

## Instalación

Desde una terminal en la sesión de Omarchy, abrí la carpeta del proyecto y ejecutá, con tu usuario habitual:

```bash
./install.sh
winsounds doctor
```

El instalador configura el hook y el servicio de usuario, descarga los WAV y verifica sus SHA-256. Conserva tus ajustes y reutiliza las descargas válidas al ejecutarlo otra vez. Si una descarga queda pendiente, podés reintentar con `winsounds fetch`. Los audios se guardan en `~/.local/share/winsounds/sounds/`.

## Uso

| Acción | Comando |
| --- | --- |
| Ver las ediciones y sus identificadores | `winsounds list` |
| Escuchar el inicio o el cierre de una edición | `winsounds preview winxp startup` o `winsounds preview winxp shutdown` |
| Elegir siempre la misma edición | `winsounds set winxp` |
| Volver a la selección aleatoria | `winsounds set random` |
| Cambiar el volumen | `winsounds volume 0.5` |
| Desactivar o volver a activar los sonidos | `winsounds off` o `winsounds on` |
| Ver qué edición quedó elegida para la sesión | `winsounds status` |

La edición fija o aleatoria se elige en el próximo inicio de sesión. Workgroups 3.11, Glass, Pearl y Tinker están disponibles como edición fija y en la vista previa. Glass, Pearl y Tinker toman el inicio de Vista.

## Ajustes de cierre

El archivo `~/.config/winsounds/config` permite configurar `TIERS` para la rotación, `PLAY_ON_LOGOUT=1` para sonar también al cerrar sesión y `SHUTDOWN_FALLBACK=silent` para guardar silencio si falta un cierre auténtico. El valor predeterminado `family` busca un cierre de la misma familia.

El menú, la terminal y el botón de encendido pueden pasar por el apagado ordenado de logind. Winsounds aprovecha ese aviso para reproducir antes de que se desconecten las salidas de audio. Puede demorar unos segundos el apagado. Un corte de energía, un apagado forzado o un reinicio desde una TTY sin sesión gráfica activa pueden quedar sin sonido. La salida predeterminada, su volumen y su disponibilidad quedan registrados junto con el resultado:

```bash
journalctl --user -b -1 -u winsounds-shutdown.service
```

## Desinstalación

`./uninstall.sh` detiene el servicio y retira su unidad, el hook y el comando. Conserva las descargas, el catálogo local, los ajustes y el estado. `./uninstall.sh --purge` también ofrece borrar esos datos y pide confirmación antes de hacerlo.
