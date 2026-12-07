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
Alcance: Windows 3.1, 3.11 WfW, NT 3.x, 95, NT 4.0, 98/98 SE, NT 5.0 betas, 2000 (Beta 3 y RTM), Me, Neptune, Whistler, XP, Longhorn, Vista, 7, y esquemas alternativos relevantes (Plus!, OEM, Ultimate Extras) solo si tienen sonidos de inicio o cierre.
Buscar más allá de las 3 fuentes (Internet Archive, BetaArchive, guidebookgallery, etc.), pero cada entrada necesita al menos una URL de origen concreta.

Columnas: `id | nombre | año | build | tier (rtm|beta|alt|unofficial|fanmade) | startup_file | startup_provenance | shutdown_file | shutdown_provenance | source_urls | sha256_startup | sha256_shutdown | status (ok|partial|not_found) | notas`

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
- `startup`: si está deshabilitado, salir en silencio. Elegir la versión (fija o al azar entre las habilitadas con startup disponible, sin repetir `last` cuando haya más de una opción y excluyendo de la selección al azar los tres esquemas de Vista reservados para selección fija), escribir `current` y `last`, reproducir sin bloquear la sesión.
- `shutdown`: leer `current`. Si falta, usar `last`; si también falta, salir en silencio. Si no hay shutdown auténtico, aplicar `SHUTDOWN_FALLBACK`: `family` usa el shutdown de la versión más cercana de la misma familia y lo indica en el log; `silent` no reproduce nada. Reproducción bloqueante con un timeout máximo de 6 s.
- Un archivo inexistente o corrupto nunca debe romper el inicio ni el apagado: loguear y salir con 0.

Integración:
- Inicio: `~/.config/omarchy/hooks/post-boot.d/50-winsounds` que llame a `winsounds startup` (adaptar a lo confirmado en la Fase 0). Si el hook no existiera en la versión instalada, usar `exec-once` en un archivo de configuración de Hyprland del usuario y documentarlo.
- Apagado: servicio de usuario `~/.config/systemd/user/winsounds-shutdown.service` con `Type=oneshot`, `RemainAfterExit=yes`, `ExecStart=/bin/true`, `ExecStop=%h/.local/bin/winsounds shutdown`, `After=pipewire.service pipewire-pulse.service wireplumber.service` (para que se detenga ANTES que el audio), `TimeoutStopSec=10`, `WantedBy=graphical-session.target` (o el target que corresponda según la Fase 0).
- En `shutdown`, distinguir apagado o reinicio de un simple logout consultando `systemctl list-jobs` (poweroff/reboot/halt.target). En logout solo suena si `PLAY_ON_LOGOUT=1`. Aceptar `WINSOUNDS_FORCE=1` para saltar este chequeo durante las pruebas.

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
