# Decisiones

Cada decisión: qué se decidió, por qué, y qué la reabriría.

## D1 · Inicio vía hook `post-boot` de Omarchy
- **Qué:** `~/.config/omarchy/hooks/post-boot.d/50-winsounds`.
- **Por qué:** es el mecanismo oficial, vive en `~/.config` y sobrevive a `omarchy update`.
- **Se reabre si:** la Fase 0 muestra que el evento no existe en la versión instalada (en ese caso, `exec-once` en un archivo de configuración de Hyprland del usuario).

## D2 · Apagado vía servicio de usuario systemd con `ExecStop`
- **Qué:** `winsounds-shutdown.service`, ordenado `After=` PipeWire/WirePlumber para que se detenga antes que el audio.
- **Por qué:** cubre el menú, la terminal y el botón de encendido (apagado ordenado) sin tocar archivos de Omarchy.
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
