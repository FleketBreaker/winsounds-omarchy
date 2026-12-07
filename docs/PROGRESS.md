# Progreso

Bitácora de traspaso entre sesiones. La entrada más reciente va arriba.
Formato: fecha · fase · qué se hizo · qué sigue · bloqueos.

---

## 2026-12-07 · Setup
- Repo creado con `AGENTS.md`, `docs/SPEC.md`, `docs/DECISIONS.md` y `.gitignore`.
- Hallazgos previos (sin verificar en el equipo):
  - Omarchy ≥ 3.8 tiene hooks tipo carpeta (`~/.config/omarchy/hooks/<evento>.d/`), incluido `post-boot`.
  - No se conoce un hook oficial de pre-shutdown.
  - Neptune, Whistler y Longhorn no figuran en ninguna de las 3 fuentes iniciales.

**Siguiente:** Fase 0 (reconocimiento en el equipo real). Ver `docs/SPEC.md`.
**Bloqueos:** ninguno.
