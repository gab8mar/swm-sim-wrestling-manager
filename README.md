# SWM (Sim Wrestling Manager)

Simulador de gestión de lucha libre desarrollado en **Godot 4** (renderer `Compatibility`) con persistencia en **SQLite** (`godot-sqlite`), enfocado en Windows 10 (sin GPU dedicada) y Android (gama media).

## Requisitos
- **Godot Engine:** `4.7.x` (recomendado `4.7.2-stable`, compatible con `godot-sqlite` v4.9).
- **Renderer:** `GL Compatibility` (configurado para escritorio y móvil).
- **Plugin SQLite:** [`2shady4u/godot-sqlite`](https://github.com/2shady4u/godot-sqlite) (`v4.9`) integrado en `addons/godot-sqlite` (los binarios de Windows y Android están incluidos en el repositorio; los archivos `libgodot-cpp.ios.*.xcframework` >50 MB están excluidos en `.gitignore` y pueden restaurarse descargando `addons.zip` desde la release `v4.9` si se compila para iOS).

## Estructura del Proyecto
- `/core/`: simulación de combates, economía, IA de empresas, asistente semanal, promesas/juicios y gestor de eventos.
- `/data/`: esquema SQLite (`godot-sqlite`), semillas del universo ficticio base (México, Europa, EE. UU., Japón) y serializador JSON para mods.
- `/assets/paper_doll/`: sistema 2D por capas (*paper-doll*: cuerpo, piel, ojos, nariz, boca, cabello, tatuajes, cicatrices, atuendo, máscara).
- `/ui/`: pantallas oscuras minimalistas responsivas (escritorio Windows 10 y táctil Android).
- `/docs/`: documentación del proyecto ([RFD-MVP.md](docs/RFD-MVP.md) y [ROADMAP.md](docs/ROADMAP.md)).
- `/tests/`: pruebas unitarias y de integración headless.
- `/addons/`: plugins de Godot (`godot-sqlite`).
- `/builds/`: artefactos compilados (ignorados en Git).

## Estrategia de Ramas
- `main`: código estable listo para releases (`v0.1.0`, etc.).
- `develop`: rama de integración continua de las fases del MVP.
- `feature/<nombre-fase-o-modulo>`: una rama por cada fase o módulo, fusionada hacia `develop` con commits claros en español.

## Documentación
- [Especificación MVP (RFD-001)](docs/RFD-MVP.md)
- [Hoja de Ruta](docs/ROADMAP.md)
- [Notas de Release v0.1.0](docs/RELEASE-v0.1.0.md)

## Cómo ejecutar y probar localmente (Windows 10)
- **Abrir en Godot 4.7.2 portable:**
  ```powershell
  E:\portable\godot\Godot_v4.7.2-stable_win64.exe --path E:\SWM
  ```
- **Ejecutar pruebas automatizadas headless:**
  ```powershell
  E:\portable\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path E:\SWM --script res://tests/test_fase1.gd
  E:\portable\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path E:\SWM --script res://tests/test_mvp_12_weeks.gd
  ```
- **Exportar binarios (`win64.exe` y `android.apk`):** revisa [docs/RELEASE-v0.1.0.md](docs/RELEASE-v0.1.0.md) y usa [scripts/export_release.ps1](scripts/export_release.ps1) con [export_presets.cfg](export_presets.cfg).
