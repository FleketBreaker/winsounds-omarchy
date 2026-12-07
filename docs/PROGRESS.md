# Progreso

Bitácora de traspaso entre sesiones. La entrada más reciente va arriba.
Formato: fecha · fase · qué se hizo · qué sigue · bloqueos.

---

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
