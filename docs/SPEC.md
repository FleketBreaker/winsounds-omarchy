# Especificación — sonidos históricos de Windows en Omarchy

## Objetivo
En cada inicio de sesión gráfica de Omarchy, elegir una versión de Windows (3.1 → 7), reproducir su sonido de inicio y, al apagar o reiniciar, reproducir el sonido de cierre de esa MISMA versión. Solución pequeña, en bash, mantenible y que sobreviva a `omarchy update`.

Las reglas duras están en `AGENTS.md` y aplican a todas las fases.

## Fuentes iniciales
- https://techheart.life/articles/omarchy-customization (referencia; NO copiar su enfoque de parchear el menú)
- https://github.com/MCPlayer2015/all-windows-sounds (sin licencia; solo aviso de copyright de Microsoft)
- https://www.winhistory.de/more/winstart/winstart_en.htm (no cubre Neptune, Whistler ni Longhorn; agrupa Vista/7/8/10)

## Fase 0 — Reconocimiento (solo lectura)
- Versión de Omarchy instalada y cómo funciona el dispatcher de hooks: leer `omarchy-hook` (o equivalente) y la documentación de hooks incluida en Omarchy. Confirmar que existe el evento `post-boot` y si usa archivo plano y/o `post-boot.d/`. Confirmar si existe algún hook de pre-shutdown (no se espera que exista).
- Stack de audio: confirmar que PipeWire/WirePlumber corren como servicios de usuario (`systemctl --user status pipewire wireplumber pipewire-pulse`).
- Reproductores disponibles y formatos que soportan.
- Leer las 3 fuentes.
- Entregable: un resumen corto de hallazgos en `docs/PROGRESS.md` y cualquier supuesto que haya resultado falso.

## Fase 1 — Catálogo (`catalog/catalog.tsv` + `catalog/CATALOG.md`)
Alcance: Windows 3.1, 95, NT 4.0, 98/98 SE, NT 5.0 betas, 2000 (Beta 3 y RTM), Me, Neptune, Whistler, XP, Longhorn, Vista, 7, y esquemas alternativos relevantes (Plus!, OEM, Ultimate Extras) solo si tienen sonidos de inicio o cierre.
Buscar más allá de las 3 fuentes (Internet Archive, BetaArchive, guidebookgallery, etc.), pero cada entrada necesita al menos una URL de origen concreta.

Columnas: `id | nombre | año | build | tier (rtm|beta|alt|unofficial|fanmade) | startup_file | startup_provenance | shutdown_file | shutdown_provenance | source_urls | sha256_startup | sha256_shutdown | status (ok|partial|not_found) | notas | name_en`

`name_en` es el nombre en inglés que muestran `winsounds list` y el panel (Fase 5). `nombre` conserva el nombre en español del catálogo.

Valores de provenance: `original` | `reused:<id>` | `logoff_as_shutdown` | `unofficial` | `fanmade` | `fallback:<id>` | `none`.

- Detectar reutilizaciones comparando sha256 entre versiones (por ejemplo, ¿Windows 7 reutiliza el startup de Vista? winhistory los agrupa y all-windows-sounds los separa; resolverlo con checksums, no por suposición).
- Cuando las fuentes se contradigan, registrar el conflicto en `notas`.
- Distinguir "shutdown" de "logoff" cuando la versión tenga ambos.
- `fanmade` y `unofficial` quedan fuera de la rotación por defecto. `vista-glass`, `vista-pearl` y `vista-tinker` se admiten solo como selección fija y usan el inicio de Vista.

**CHECKPOINT: al terminar la Fase 1, detenerse y pedir revisión de `CATALOG.md` antes de seguir.**

## Fase 2 — Implementación
Instalación en el sistema:
- `~/.local/bin/winsounds` → un único script bash con subcomandos.
- `~/.local/share/winsounds/{catalog.tsv,sounds/<id>/}` → datos.
- `~/.config/winsounds/config` → configuración `CLAVE=valor`: `ENABLED=1`, `VOLUME=0.7`, `MODE=random|fixed`, `FIXED_ID=`, `TIERS="rtm beta alt"`, `SHUTDOWN_FALLBACK=family|silent`, `PLAY_ON_LOGOUT=0`.
- `~/.local/state/winsounds/{current,last}` → estado.

Subcomandos: `startup`, `shutdown`, `list`, `preview <id> [startup|shutdown]`, `set random|<id>`, `on`, `off`, `volume <0-1>`, `status`, `menu` (opcional, solo si existe `omarchy-launch-walker`), `fetch` (descarga y verifica sha256), `doctor`.

Lógica:
- `startup`: si está deshabilitado, salir en silencio. Elegir la versión (fija o al azar entre las habilitadas con startup disponible, sin repetir `last` cuando haya más de una opción y excluyendo de la selección al azar las entradas reservadas para selección fija), escribir `current` y `last`, reproducir sin bloquear la sesión.
- `shutdown`: leer `current`. Si falta, usar `last`; si también falta, salir en silencio. Si no hay shutdown auténtico, aplicar `SHUTDOWN_FALLBACK`: `family` usa el shutdown de la versión más cercana de la misma familia y lo indica en el log; `silent` no reproduce nada. Reproducción bloqueante con un timeout máximo de 6 s.
- Un archivo inexistente o corrupto nunca debe romper el inicio ni el apagado: loguear y salir con 0.

Integración:
- Inicio: `~/.config/omarchy/hooks/post-boot.d/50-winsounds` que llame a `winsounds startup` (adaptar a lo confirmado en la Fase 0). Si el hook no existiera en la versión instalada, usar `exec-once` en un archivo de configuración de Hyprland del usuario y documentarlo.
- Apagado: `winsounds-shutdown.service` escucha `PrepareForShutdown` con una demora acotada de logind. Reproduce mientras la salida de audio sigue disponible y libera la demora al terminar. Se mantiene vinculado a `graphical-session.target` y ordenado después de PipeWire/WirePlumber.
- `ExecStop` queda como respaldo. Si ya se reprodujo el cierre temprano, omite el duplicado. En otros casos comprueba `systemctl list-jobs` (poweroff/reboot/halt.target); en logout solo suena si `PLAY_ON_LOGOUT=1`. `WINSOUNDS_FORCE=1` permite probar el cierre sin apagar.

## Fase 3 — Validación (sin apagar el equipo)
- `shellcheck` si está disponible; si no, `bash -n`.
- `winsounds doctor`: reproductores, catálogo, archivos y checksums, permisos, unidad habilitada, hook instalado.
- Probar `preview` para cada entrada con status `ok`.
- Simular el inicio disparando el hook manualmente con el dispatcher de Omarchy, y verificar que se escribe `current`.
- Simular el apagado: `WINSOUNDS_FORCE=1 winsounds shutdown`, y además `systemctl --user stop winsounds-shutdown.service` seguido de `start` (verificar que el ExecStop suena y que el audio sigue disponible en ese momento).
- Probar la aleatoriedad: 20 ejecuciones de la selección (sin audio, con `--dry-run`) sin dos iguales seguidas.
- Reportar qué NO se pudo validar sin un apagado real (el orden de detención de PipeWire en el shutdown real) y dejar instrucciones para la prueba manual.

## Fase 4 — Entrega
- `install.sh` idempotente, `uninstall.sh` que deje todo como estaba (hook, unidad, binario, datos opcionales con confirmación).
- `README.md`: instalación, uso, configuración, reversión, limitaciones conocidas (botón de encendido, apagados forzados, apagado por TTY, tiempo extra de apagado).
- `catalog/CATALOG.md` final con fuentes y huecos.

Trabajar fase por fase, con commits chicos, y al final de cada fase dejar un resumen de 5 líneas como máximo en `docs/PROGRESS.md`.

## Fase 5 — Interfaz gráfica: plugin de omarchy-shell
Objetivo: un ícono en la barra de Omarchy que, al hacer clic, abra un panel desplegable con:
- La lista de versiones (las de la rotación y las fijas), con botones para escuchar el inicio y el cierre de cada una.
- Elegir una versión fija o volver a "aleatorio", marcando cuál está activa.
- Un botón "Sorpresa" que reproduce el inicio de una versión al azar, sin cambiar la sesión ni la rotación.
- Interruptor encendido/apagado y control de volumen.
- Qué versión sonó en esta sesión.

Reglas:
- Referencias, solo lectura: la documentación de omarchy-shell instalada (`$OMARCHY_PATH/shell/README.md`, `shell/plugins/README.md`; esta instalación no trae `docs/omarchy-shell.md`) y el widget `omarchy.audio` (`shell/plugins/panels/audio/Panel.qml`). No se modifica nada de Omarchy.
- El plugin vive en `plugin/` con `manifest.json` de tipo `bar-widget` e id `fleketbreaker.winsounds`.
- `install.sh` lo copia a `~/.config/omarchy/plugins/fleketbreaker.winsounds/`, corre `omarchy-shell shell rescanPlugins` y `omarchy plugin enable fleketbreaker.winsounds --section right`. `uninstall.sh` lo deshabilita y lo borra.
- Diseño solo con tokens del tema: `Commons.Color`, `Style.spacing`/`Style.space`, `Style.font`, `BarWidget` de `qs.Ui`, los estados de `[controls]` (`Style.hoverFillFor`, `Style.selectedFillFor`, etc.) y `Style.duration` en animaciones. Sin colores ni tamaños fijos.
- Ícono: glifo genérico de la fuente Nerd Font de la barra (ventana o cuadrícula 2×2). Nunca el logo de Microsoft.
- El panel no reimplementa lógica: llama a `winsounds`. Se agregan `list --json`, `status --json` y `surprise`.
- Textos del plugin en `i18n/` (`es.json` y `en.json`), siempre con `Text.PlainText`.

**CHECKPOINT: cuando el ícono esté en la barra, detenerse y pedir al dueño que lo mire y lo pruebe antes de cerrar la fase.**

## Fase 6 — Preparar la publicación en el marketplace de Omarchy
Referencia: https://plugins.omarchy.org/publish.html. `omarchy plugin add <git-url>` clona el repo entero en `~/.config/omarchy/plugins/<id>/` y solo habilita el plugin.

1. Reestructurar el repo: `manifest.json`, `README.md` y `LICENSE` en la raíz, junto con el punto de entrada `BarWidget.qml` e `i18n/`. `install.sh` sigue funcionando desde un clon del repo y también desde la carpeta del plugin.
2. Estado "Set up" en el panel: si falta la integración (comando, hook de inicio, servicio de cierre, catálogo o audios) o quedó desactualizada respecto del plugin, un botón ejecuta el `install.sh` del plugin. Se documenta también la vía por terminal.
3. `LICENSE` MIT para el código. `README.md` en inglés: instalación, uso, dependencias, desinstalación y aviso de que los audios no se incluyen, pertenecen a Microsoft, se descargan de fuentes de terceros y que el proyecto no es oficial ni está afiliado a Microsoft.
4. `manifest.json` con `author`, `description` y `license`; `preview.png` en la raíz con una captura del panel.
5. Validaciones de la página: `omarchy plugin validate`, `qmllint -I "$OMARCHY_PATH/shell"`, `omarchy-shell shell rescanPlugins && omarchy plugin list --json`. Gitleaks sobre todo el historial. Sin symlinks en el repo.
6. No hacer público el repo ni enviar la postulación: detenerse y mostrar el resultado al dueño.
