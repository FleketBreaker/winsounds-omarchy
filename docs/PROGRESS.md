# Progreso

Bitácora de traspaso entre sesiones. La entrada más reciente va arriba.
Formato: fecha · fase · qué se hizo · qué sigue · bloqueos.

---

## 2026-12-07 · Fase 6 cerrada: repo público y postulación enviada
- Repo reestructurado para el marketplace (D13): plugin, `README.md` y `catalog/CATALOG.md` en inglés, `LICENSE` MIT y `preview.png` en la raíz. `manifest.json` con `author`, `description` y `license`. `docs/` sigue en español.
- Panel con estado "Set up" (`winsounds setup-status` + `install.sh` del plugin) e IPC `setup`, probado en la barra real y en un HOME aislado.
- Las pautas de comunicación con el dueño pasaron a `CLAUDE.local.md` (ignorado por git). Por decisión del dueño, se quitaron también del historial de `main` con `git filter-branch` y push forzado; los ids de los commits anteriores cambiaron.
- Validaciones de la página, Gitleaks sobre todo el historial sin hallazgos. Repo público: https://github.com/FleketBreaker/winsounds-omarchy
- Postulación enviada: https://github.com/omacom/omarchy-plugin-marketplace/issues/17420 (Widgets; bar, media; se sugirió `audio`).
- Siguiente: seguir los comentarios del bot de validación y del Automated Security Baseline en el issue. Si piden cambios, corregir el repo y editar el mismo issue (no abrir otro). Para versiones nuevas ya publicadas, usar el formulario verify-plugin.yml.

## 2026-12-07 · Fase 5 cerrada
- Ajustes tras la revisión del dueño: el catálogo suma `name_en`, que usan `winsounds list` y el panel (D12). El año de 98/98 SE se ve completo, la sesión ocupa hasta dos líneas, Surprise quedó alineado y los nombres largos pasan a una segunda línea.
- Se revisó el panel completo en la barra real, con scroll hasta Tinker: todo en inglés y sin textos cortados. Pasan `tests/cli-json.sh`, `omarchy plugin validate`, `omarchy agent look plugin` y `winsounds doctor`.
- `install.sh` reinicia el shell solo si el panel instalado cambió, porque recargar los plugins no aplica el QML nuevo (D12). `omarchy plugin enable` no acepta `--yes` (D11).
- Esta instalación no trae `docs/omarchy-shell.md`; las referencias fueron `shell/README.md`, `shell/plugins/README.md` y `panels/audio/Panel.qml`.
- Siguiente: no hay fases pendientes en `SPEC.md`. Sin bloqueos.

## 2026-12-07 · Catálogo 3.x
- Windows 3.1 quedó como única edición 3.x, con TADA al inicio y CHIMES al cierre. Se retiraron `wfw311` y `nt3x`.
- Se reinstaló Winsounds y se confirmó con `winsounds list` y `winsounds doctor` el catálogo de 20 entradas.

## 2026-12-07 · Fase 4
- El reinicio real confirmó el cierre temprano de Workgroups 3.11 y que `ExecStop` evitó repetirlo. Queda solo como edición fija por su asignación histórica sin verificar.
- La comparación de muestras decodificadas confirmó `owin31.wav = TADA.WAV` y `owfw311.wav = CHIMES.WAV`. Windows 3.1 y NT 3.x ya tenían el orden correcto.
- Se entregaron instalador, desinstalador y guía. Se comprobó la instalación en la sesión, la conservación de ajustes al reinstalar y la desinstalación con y sin purga en un entorno aislado.
- El sistema instalado conserva la selección aleatoria sin Workgroups 3.11. El catálogo y los audios locales pasaron `winsounds doctor`.

## 2026-12-07 · Corrección tras el primer reinicio real
- El journal anterior registra reinicio a las 15:55:02, desconexión del audio Bluetooth a las 15:55:02.576 y entrada en `ExecStop` a las 15:55:03.520. Winsounds eligió Vista; WirePlumber y PipeWire empezaron a detenerse a las 15:55:04. La salida de audio ya había cambiado cuando se intentó reproducir.
- La unidad ahora usa el aviso temprano de logind con demora acotada. `ExecStop` queda como respaldo y la unidad registra aviso, detección, versión, salida, volumen, integridad del audio y resultado del reproductor.
- Se verificaron la unidad, la demora activa, la reacción a un aviso simulado con reproducción de PipeWire y la supresión del duplicado en `ExecStop`. Pendiente: segundo reinicio real desde el menú y lectura de `journalctl --user -b -1 -u winsounds-shutdown.service`.

## 2026-12-07 · Fase 3
- Pasaron `bash -n`, la verificación de la unidad y `winsounds doctor`. Se reprodujeron los 34 WAV de las 17 ediciones `ok` en PipeWire, con volumen cero en las pruebas masivas.
- El dispatcher de Omarchy guardó la sesión. El cierre forzado y `ExecStop` usaron esa versión, con PipeWire disponible. La unidad quedó habilitada y activa.
- Pasaron 20 selecciones sin repeticiones consecutivas, los tres esquemas de Vista en modo fijo y las pruebas de archivo corrupto, reparación, silencio y sustitución.
- En el próximo apagado o reinicio habitual, escuchá si suena el cierre de la versión elegida. Tras volver, consultá `journalctl --user -b -1 -u winsounds-shutdown.service` para confirmar la reproducción. Las pruebas de esta fase no verifican la detección ni el orden real de apagado.
- Siguiente: Fase 4, instalador, desinstalador y guía de uso.

## 2026-12-07 · Fase 2
- Con el catálogo aprobado en `379fc94`, se instalaron el comando, el hook oficial `post-boot`, la unidad de cierre y el catálogo con descargas verificadas.
- La configuración queda habilitada, con selección aleatoria y volumen 0,7. Los tres esquemas de Vista se mantienen disponibles en modo fijo.

## 2026-12-07 · Fase 1, revisión
- Se unificó Windows 98 y 98 SE con `o98.wav`. El clic de navegación `START.WAV` dura 46 ms.
- Windows Me reutiliza el audio de Windows 2000 RTM. Se documentó el recurso de arranque de Windows 7 dentro de `imageres.dll` y su atribución a la melodía de Vista.
- Glass, Pearl y Tinker quedan reservados para selección fija con el inicio de Vista. Neptune, Whistler y Longhorn conservan `not_found`.
- Siguiente: presentar el catálogo corregido y esperar la revisión antes de empezar la Fase 2.

## 2026-12-07 · Fase 1
- Catálogo listo para revisión en `catalog/CATALOG.md`. El TSV tiene 23 entradas, con 15 pares, 3 cierres sueltos y 5 entradas sin WAV verificado.
- Se descargaron y decodificaron los WAV catalogados y se verificaron sus SHA-256. Vista y 7 comparten el archivo de arranque seleccionado.
- Neptune, Whistler, Longhorn, Plus! 98 World Traveler y el tema OEM Samsung de XP quedan con fuentes y sin archivos verificados.
- Siguiente: esperar la revisión de `CATALOG.md` antes de empezar la Fase 2.

## 2026-12-07 · Fase 0
- Omarchy `4.6.0-1`: `default/hypr/autostart.lua` llama a `omarchy-hook post-boot` tras 2 s. El dispatcher ejecuta primero el archivo plano `post-boot` y luego los archivos de `post-boot.d/` con Bash, omitiendo `*.sample`. La guía y el código instalados no muestran un hook oficial previo al apagado o reinicio.
- `pipewire`, `wireplumber` y `pipewire-pulse` están activos como servicios de usuario. `graphical-session.target` también está activo. El orden efectivo al apagar y la detección de apagado frente a cierre de sesión quedan por validar.
- Formatos anunciados en el equipo: `pw-play` y `paplay` admiten WAV, MPEG-1/2 Audio, FLAC y Ogg. `aplay` admite WAV, VOC, RAW y AU. `ffplay` usa FFmpeg y `mpv` ofrece el lector libavformat para WAV, MP3, FLAC y Ogg.
- [TechHeart](https://techheart.life/articles/omarchy-customization) usa un wrapper y un parche del menú al ejecutarlo. [All Windows Sounds](https://github.com/MCPlayer2015/all-windows-sounds) separa NT 5.0, 2000 Beta 3, Vista y 7 y solo acredita a Microsoft. [Winhistory](https://www.winhistory.de/more/winstart/winstart_en.htm) ofrece WAV y MP3, agrupa Vista/7/8/10 y rotula varios cierres como logoff. No se verificó un par de sonidos para Neptune, Whistler o Longhorn en estas fuentes.
- Siguiente: construir el catálogo de la Fase 1, buscar fuentes para las betas, verificar reutilizaciones con SHA-256 y revisar `CATALOG.md` antes de implementar. Sin bloqueos para empezar el catálogo.

## 2026-12-07 · Setup
- Repo creado con `AGENTS.md`, `docs/SPEC.md`, `docs/DECISIONS.md` y `.gitignore`.
- Hallazgos previos (sin verificar en el equipo):
  - Omarchy ≥ 3.8 tiene hooks tipo carpeta (`~/.config/omarchy/hooks/<evento>.d/`), incluido `post-boot`.
  - No se conoce un hook oficial de pre-shutdown.
  - Neptune, Whistler y Longhorn no figuran en ninguna de las 3 fuentes iniciales.

**Siguiente:** Fase 0 (reconocimiento en el equipo real). Ver `docs/SPEC.md`.
**Bloqueos:** ninguno.
