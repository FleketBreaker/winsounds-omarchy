# AGENTS.md — winsounds-omarchy

Leé este archivo completo al empezar cualquier sesión. Después leé, en este orden:
1. `docs/PROGRESS.md` → en qué fase estamos y qué sigue.
2. `docs/DECISIONS.md` → decisiones ya tomadas (no las reabras sin motivo).
3. `docs/SPEC.md` → especificación completa por fases.

## Qué es este proyecto
Sistema para Omarchy (Arch + Hyprland) que, en cada inicio de sesión gráfica, elige una versión histórica de Windows (3.1 → 7, incluyendo betas como NT 5.0, Neptune, Whistler y Longhorn), reproduce su sonido de inicio y, al apagar o reiniciar, reproduce el sonido de cierre de esa misma versión.

## Reglas duras (no negociables)
1. NO modificar nada en `~/.local/share/omarchy/`, `/usr/share/omarchy/` ni `/etc`. NO poner wrappers que tapen comandos `omarchy-*` en el PATH. NO parchear `omarchy-menu`.
2. NO ejecutar nunca: `systemctl poweroff|reboot|halt|suspend`, `loginctl terminate-*`, `hyprctl dispatch exit`, `omarchy-cmd-shutdown`, `omarchy-cmd-reboot` ni nada equivalente. Toda la validación se hace sin apagar.
3. NO inventar sonidos, builds ni atribuciones. Sin una fuente verificable, la entrada lleva `status=not_found`. "No encontrado" es un resultado válido; uno inventado no lo es.
4. Sin dependencias nuevas. Usar solo lo que ya trae Omarchy y comprobarlo con `command -v` antes de usarlo.
5. Los archivos de audio NUNCA se commitean (no tienen licencia redistribuible). Viven en `~/.local/share/winsounds/sounds/`. El repo guarda el catálogo (con URL de origen y sha256), los scripts y la documentación.
6. No commitear secretos, tokens ni rutas personales fuera de `$HOME`.

## Protocolo de sesión (obligatorio)
- **Al empezar:** leer los archivos de arriba y correr `git pull`.
- **Publicación de este repositorio:** hacé commit y push a `main` de los cambios de la tarea sin pedir autorización adicional. Revisá lo preparado y ejecutá Gitleaks sobre los cambios y el historial antes de publicar. Usá un push normal.
- **Durante:** commits chicos y descriptivos (`feat:`, `fix:`, `docs:`, `catalog:`, `test:`).
- **Al terminar una fase o la sesión:** actualizar `docs/PROGRESS.md` (qué se hizo, qué falta, bloqueos, próximos pasos concretos). Si se tomó una decisión de diseño, agregarla a `docs/DECISIONS.md` con su motivo. Después hacer `git push`.
- La próxima sesión tiene que poder seguir leyendo solo el repo, sin el chat anterior.

## Estructura
```
manifest.json, BarWidget.qml, i18n/   # plugin de omarchy-shell (raíz: requisito del marketplace)
README.md (inglés), LICENSE (MIT), preview.png
bin/winsounds                 # script único con subcomandos
catalog/catalog.tsv           # catálogo histórico (sin audios)
catalog/CATALOG.md            # versión legible, con fuentes y huecos
hooks/post-boot.d/50-winsounds
systemd/winsounds-shutdown.service
install.sh / uninstall.sh     # funcionan desde un clon o desde la carpeta del plugin
tests/
docs/SPEC.md | PROGRESS.md | DECISIONS.md
```
