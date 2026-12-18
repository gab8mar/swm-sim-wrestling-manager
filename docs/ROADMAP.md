# SWM (Sim Wrestling Manager) — Hoja de Ruta de Desarrollo

## Fase 0: Fundación y Repositorio
- Inicialización del proyecto **Godot 4 (Compatibility renderer)**.
- Configuración de repositorio **privado en GitHub** y flujo de ramas (`main`, `develop`, `feature/*`).
- Integración de `godot-sqlite`, estructura de carpetas desacoplada (`/core`, `/data`, `/ui`, `/assets/paper_doll`, `/docs`) y migraciones de la base de datos SQLite.

## Fase 1: MVP Jugable — Núcleo de Datos y Creación
- **Base de datos y semillas (seeds):** Generador de universo ficticio base con 4 territorios temáticos (México, Europa, EE. UU., Japón) y empresas IA en distintos tiers.
- **Modo Creación Pre-Partida:** Formularios para crear luchadores (nombre real, gimmick, atributos, estilo, movimiento personal, remate, capas 2D) y empresas (país, nivel/tier, presupuesto, marca inicial).
- **Sistema de Modelos 2D (*Paper-Doll*):** Renderizador por capas en Godot (`TextureRect` / `Sprite2D` apilados) con colorización dinámica y opción de máscara.

## Fase 2: MVP Jugable — Gestión, Finanzas, Tryouts y Oficina
- **Capa Financiera:** Pago por lucha (*per-appearance*), venta de boletos ponderada por el Main Event, renta mensual del gimnasio y opción de compra de gimnasio propio.
- **Marcas y Títulos:** Creación de múltiples marcas/shows, títulos por tier y asignación N:M de luchadores a varias marcas.
- **Tryouts y Regens:** Convocatoria configurable (1-20 prospectos, duración base 3 meses), asignación a show filial/tryout y decisión final de contrato.
- **Staff y Oficina del Booker:** Contratación de bookers, entrenadores, árbitros, doctores, iluminación y limpieza. Delegación de rivalidades (con o sin título) a bookers específicos.

## Fase 3: MVP Jugable — Simulación (Opción B), Drama y Asistente
- **Motor de Simulación Opción B:** Play-by-play narrativo + animación ligera de retratos 2D chocando (desplazamiento, *hit-shake*, flash, estado herido).
- **Lógica de Atributos y Universo:** Crecimiento por victorias (`+1`) y títulos (`+4/+3/+2`), validación de fuerza para llaves/remates, decadencia por edad, interferencias de *heels*/*babyfaces* y duración variable de rivalidades.
- **Egos, Favoritismos, Promesas y Juicios:** Sistema de moral, percepción de injusticias/favoritismos, promesas estilo *Football Manager* y resolución de demandas (indemnización vs. juicio).
- **Asistente Semanal:** Generador de resúmenes y recomendaciones proactivas (ascenso de midcard a main event, alerta de ventas bajas + sugerencia de fichaje/rivalidad).

## Fase 4: Empaquetado y Release v0.1.0 (MVP)
- Optimización de UI táctil/responsiva para Android y ratón/teclado para Windows 10.
- Exportación de `SWM-v0.1.0-win64.exe` y `SWM-v0.1.0-android.apk`.
- Publicación de Release privado/público en GitHub Releases con notas de versión.

## Fase 5: Comunidad de Mods a Costo Cero (Post-MVP v0.2.0)
- Importador/exportador local de packs (`.json`/`.zip` con imágenes comprimidas).
- Navegador de comunidad dentro del juego consumiendo un `index.json` desde GitHub Pages / GitHub Releases.
- Migración opcional a Supabase + Cloudflare R2 (plan gratuito) para subida directa desde la app cuando crezca la comunidad.

## Fase 6: Progresión Avanzada y Profundidad Mundial (v0.3.0+)
- Contratos televisivos y acuerdos de distribución por región (`NATIONAL`, `INTERNATIONAL`, `WORLD`).
- Estadísticas históricas, Salón de la Fama y árbol genealógico de *regens*.
- Mejora de cinemáticas 2D y traducción completa al inglés.

## Fase 7: Conexión con el Proyecto Hermano (Combate 3D MVP)
- Validación de compatibilidad del esquema SQLite/JSON entre **SWM** y el futuro **Juego de Combate 3D (1v1)**, permitiendo importar cualquier luchador, roster o evento creado en SWM.
