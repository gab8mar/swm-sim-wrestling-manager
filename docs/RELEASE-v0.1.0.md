# SWM (Sim Wrestling Manager) — Notas de Release v0.1.0 (MVP)

## Novedades del MVP v0.1.0
- **Persistencia SQLite compartida (`godot-sqlite` v4.9):** esquema completo (`companies`, `brands`, `titles`, `wrestlers`, `wrestler_brands`, `staff`, `rivalries`, `promises`, `tryouts`, `lawsuits`, `shows_history`) y serialización JSON para mods y futuro proyecto 3D.
- **Universo base (4 territorios):** México, Europa, EE. UU. y Japón con 8 empresas IA en los 5 tiers (`LOCAL`, `PROVINCIAL`, `NATIONAL`, `INTERNATIONAL`, `WORLD`), leyendas retiradas y agentes libres.
- **Modo Creación Pre-Partida y Paper-Doll 2D:** creador de empresas y luchadores con 10 capas modulares SVG y toggle de máscara.
- **Gestión, Finanzas y Oficina:** pago por lucha (*per-appearance*), venta de boletos ponderada por el Main Event, renta y compra de gimnasio, marcas múltiples con asignación N:M, robo de talento y demandas, tryouts configurables (1–20 prospectos con *regens*), staff de 6 roles y Oficina del Booker para delegar rivalidades.
- **Simulación Opción B, Drama y Asistente Semanal:** combates con texto narrativo dinámico + retratos 2D chocando (tweens), progresión (`+1` victoria, `+4/+3/+2` por título), gatekeeper de fuerza, interferencias, decadencia por edad, promesas estilo *Football Manager* y recomendaciones proactivas semanales.

## Cómo generar los binarios (`SWM-v0.1.0-win64.exe` y `SWM-v0.1.0-android.apk`)
1. Descarga las plantillas oficiales de exportación de **Godot 4.7.2-stable** (`Godot_v4.7.2-stable_export_templates.tpz`) y extráelas en `E:\portable\godot\editor_data\export_templates\4.7.2.stable\`.
2. Para Android, asegúrate de tener configurado OpenJDK 17 + Android SDK en los ajustes del editor de Godot (en `E:`).
3. Ejecuta desde `E:\SWM`:
   ```powershell
   .\scripts\export_release.ps1 -UploadToGitHub
   ```
   Esto generará `builds/SWM-v0.1.0-win64.exe` y `builds/SWM-v0.1.0-android.apk` usando [export_presets.cfg](../export_presets.cfg) y los adjuntará al Release `v0.1.0` en GitHub.
