# Decisiones

Cada decisión: qué se decidió, por qué, y qué la reabriría.

## D1 · Inicio vía hook `post-boot` de Omarchy
- **Qué:** `~/.config/omarchy/hooks/post-boot.d/50-winsounds`.
- **Por qué:** es el mecanismo oficial, vive en `~/.config` y sobrevive a `omarchy update`.
- **Se reabre si:** la Fase 0 muestra que el evento no existe en la versión instalada (en ese caso, `exec-once` en un archivo de configuración de Hyprland del usuario).

## D2 · Apagado vía servicio de usuario systemd con `ExecStop` (respaldo desde D8)
- **Qué:** `winsounds-shutdown.service`, ordenado `After=` PipeWire/WirePlumber para que se detenga antes que el audio.
- **Por qué:** busca cubrir los apagados ordenados desde el menú, la terminal y el botón de encendido sin tocar archivos de Omarchy. El resultado durante un apagado real queda pendiente de validación.
- **Descartado:** parchear `omarchy-menu` / wrappers en el PATH (enfoque de techheart.life): viola la regla 1 y no cubre apagados fuera del menú.
- **Se reabre si:** en un apagado real PipeWire ya no está disponible cuando corre `ExecStop`.

## D3 · Audios fuera del repo
- **Qué:** el repo guarda el catálogo con URL y sha256; `winsounds fetch` descarga los audios localmente.
- **Por qué:** los audios son de Microsoft y no tienen licencia redistribuible.

## D4 · Sin inventar procedencias
- **Qué:** toda entrada del catálogo lleva una URL de origen; si falta, `status=not_found`.
- **Por qué:** el valor del catálogo depende de que sea confiable.

## D5 · URLs de los WAV y reutilizaciones
- **Qué:** `source_urls` contiene URLs separadas por punto y coma, con las descargas directas disponibles en orden de inicio y cierre, seguidas de las referencias históricas. El TSV conserva el hash de los bytes descargados. `reused:<id>` señala un WAV idéntico o el mismo audio decodificado; la guía distingue ambos casos. El cierre de Me conserva la atribución a Logoff en notas y apunta a 2000 RTM con `reused:win2000`.
- **Por qué:** la descarga puede comprobar integridad y la implementación puede identificar cuándo se usa un sonido de cierre de sesión. WAV con diferentes metadatos pueden contener las mismas muestras.

## D6 · Esquemas de Vista solo por selección fija
- **Qué:** Glass, Pearl y Tinker usan el inicio de Vista (`fallback:vista`) y su propio cierre cuando se eligen como versión fija.
- **Por qué:** permite escuchar cada esquema sin añadir tres apariciones del mismo arranque a la rotación aleatoria.

## D7 · Cierre auténtico y simulación
- **Qué:** en apagados se busca primero el cierre de la sesión y luego un cierre auténtico de la familia si se habilitó esa sustitución. Los sonidos catalogados como Logoff, incluido el de Me reutilizado de 2000, se usan para cierre de sesión solo con `PLAY_ON_LOGOUT=1`. El modo `startup --dry-run` guarda su última selección aparte.
- **Por qué:** evita usar por defecto un Logoff como apagado y permite comprobar la rotación sin cambiar la sesión cuyo sonido se debe reproducir al salir.

## D8 · Aviso temprano de logind
- **Qué:** el servicio de usuario escucha `PrepareForShutdown` con un inhibidor de demora de logind y reproduce antes de que se detengan los servicios del sistema. Libera la demora al terminar. Un marcador temporal evita repetir una reproducción completada en `ExecStop`.
- **Por qué:** en el primer reinicio Bluetooth se desconectó antes de `ExecStop`, aunque los procesos de PipeWire y WirePlumber seguían activos. El orden entre unidades del usuario no protege una salida que depende de un servicio del sistema.

## D9 · Workgroups 3.11 solo por selección fija (reemplazada por D10)
- **Qué:** conserva el par invertido que atribuye Winhistory y queda fuera de la rotación y de los cierres de sustitución de otras ediciones.
- **Por qué:** se verificó la identidad de los dos sonidos comparando PCM. Sigue pendiente verificar la asignación de eventos en los medios de Workgroups 3.11.

## D10 · Una sola entrada para la familia 3.x
- **Qué:** por decisión del dueño, queda `win31` con TADA al inicio y CHIMES al cierre. Se retiran `wfw311` y `nt3x` del catálogo y la selección. Una configuración fija guardada con alguno de esos IDs pasa a elegir `win31`.
- **Por qué:** las tres entradas usaban los mismos dos audios; mantener las tres repetía sonidos en la rotación.

## D11 · Plugin de barra sobre `BarWidget` con `KeyboardPanel`
- **Qué:** `plugin/BarWidget.qml` extiende `BarWidget` de `qs.Ui`, usa `BarIconButton` con el glifo `md-view_grid` (U+F0570) y un `KeyboardPanel` como el de `omarchy.audio`. Lee `winsounds list --json` y `status --json` al abrir y ejecuta `winsounds` para cada cambio. No usa timers: con el panel cerrado solo corre una consulta de estado al cargar. Expone IPC `open`/`close`/`toggle` en `fleketbreaker.winsounds`.
- **Por qué:** el pedido exige `BarWidget` y tokens del tema; `KeyboardPanel` da el mismo despliegue, cierre por clic afuera, Esc y cambio entre paneles que los widgets de Omarchy. Toda la lógica queda en el comando.
- **Reproducción cortable:** `preview` y `surprise` reemplazan el proceso por `timeout pw-play` (`exec`). Al terminar el proceso desde el panel, `timeout` reenvía la señal y el audio se corta. Hay una sola reproducción a la vez.
- **`surprise`:** elige al azar dentro de la rotación, evitando la edición de la sesión cuando hay otra, y no escribe estado.
- **Sin `--yes`:** `omarchy plugin enable` de Omarchy 4.6 rechaza esa opción; el instalador usa `omarchy plugin enable fleketbreaker.winsounds --section right`.
- **Se reabre si:** Omarchy cambia la API de `qs.Ui` o del manifiesto de plugins.

## D12 · Nombres en inglés y actualización del panel
- **Qué:** el TSV suma la columna final `name_en`, que usan `winsounds list` (texto y JSON) y el panel. `nombre` conserva el nombre en español y los ids no cambian. Si el panel instalado difiere del repo, `install.sh` ejecuta `omarchy-restart-shell`.
- **Por qué:** el dueño quiere la interfaz en inglés. En Omarchy 4.6, ni `omarchy-shell shell reloadPlugins` ni modificar el archivo hicieron que la barra en ejecución tomara el QML nuevo después de reemplazar la carpeta del plugin; solo el reinicio oficial del shell lo aplicó. Reinstalar sin cambios no reinicia nada.
- **Se reabre si:** Omarchy recarga el código de los plugins sin reiniciar el shell.

## D13 · Repo con forma de plugin y botón "Set up"
- **Qué:** `manifest.json`, `BarWidget.qml`, `i18n/`, `README.md`, `LICENSE` y `preview.png` están en la raíz. `omarchy plugin add` clona el repo entero en `~/.config/omarchy/plugins/fleketbreaker.winsounds/`, así que la carpeta del plugin trae el comando, el catálogo, el hook, la unidad y el instalador. El panel usa el `bin/winsounds` de esa carpeta y `winsounds setup-status` compara lo instalado con esa copia (comando, hook, unidad habilitada, catálogo y audios con SHA-256). Si algo falta o difiere, muestra "Set up", que ejecuta el `install.sh` de la carpeta del plugin.
- **`install.sh`:** desde la carpeta del plugin no copia el plugin ni reinicia la barra; si la carpeta del plugin es un clon de git no la pisa (la actualiza `omarchy plugin update`); desde un clon del repo copia los archivos del plugin y reinicia la barra solo si cambiaron el manifiesto, el QML o los textos. Los mensajes de los instaladores pasan a inglés, como el README.
- **Por qué:** el marketplace exige esos archivos en la raíz y solo instala el plugin; la integración necesita `~/.local/bin`, un hook y un servicio de usuario. Usar la copia del plugin evita que una actualización deje al panel hablando con un comando viejo.
- **qmllint:** el comando de la página no resuelve `qs.*` y da avisos de importación también en `omarchy.clock`. Con `qs` resoluble quedan solo avisos `missing-property` sobre tokens que Omarchy declara como `QtObject` (`Style.font`, `Style.spacing`, `bar`).
- **Se reabre si:** el marketplace pide otra estructura o instala integración por su cuenta.
