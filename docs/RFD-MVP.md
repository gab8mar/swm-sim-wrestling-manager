# RFD-001: SWM (Sim Wrestling Manager) — Arquitectura y Especificación del MVP

- **Estado:** Aprobado para desarrollo (MVP v0.1.0)
- **Plataformas objetivo:** Windows 10 (64-bit, sin GPU dedicada) y Android (APK, gama media/modesta)
- **Motor:** Godot 4.x (Renderer: `Compatibility`)
- **Idioma:** Español (con claves preparadas para futura localización i18n)
- **Persistencia y Mods:** SQLite (`godot-sqlite`) + Exportación/Importación en JSON/ZIP
- **Estilo visual:** Interfaz dark-mode minimalista (estilo gestión limpia) + modelos 2D por capas (*paper-doll*)

## 1. Visión y Propósito
Construir un simulador de gestión de lucha libre inspirado en *Football Manager*, *TEW 2010* y el *Modo Universo* de *SvR 2011*, enfocado en la **tensión financiera, progresión lenta multi-generacional (de local a mundial), gestión de egos/promesas y booking dinámico**, evitando que el juego se sienta como una hoja de cálculo pasiva.

## 2. Arquitectura Técnica y Esquema de Datos Compartido
La base de datos (`swm_core.db`) está diseñada para ser **100% reutilizable** en el futuro proyecto independiente de Combate 3D (MVP 1v1).

### Entidades principales (Tablas SQLite / Esquema JSON)
- `companies`: `id`, `name`, `country`, `tier` (`LOCAL`, `PROVINCIAL`, `NATIONAL`, `INTERNATIONAL`, `WORLD`), `budget`, `prestige`, `gym_status` (`RENTED`, `OWNED`), `gym_monthly_cost`, `is_player`.
- `brands`: `id`, `company_id`, `name`, `show_day`, `is_developmental` (filial/tryout).
- `titles`: `id`, `brand_id`, `name`, `tier` (`LOWCARD`, `MIDCARD`, `WORLD`), `current_holder_id`.
- `wrestlers`: `id`, `real_name`, `gimmick_name`, `country`, `age`, `retirement_age`, `role` (`BABYFACE`, `HEEL`, `TWEENER`), `status` (`MAIN_EVENT`, `MIDCARD`, `LOWCARD`, `TRYOUT`, `INJURED`, `RETIRED`), `is_regen`, `regen_of_id`, `contract_type` (`PER_APPEARANCE`, `FIXED`), `salary`, `happiness`, `popularity`, `momentum`, `strength`, `speed`, `charisma`, `in_ring`, `weight`, `fighting_style`, `signature_move`, `finisher_move`, `appearance_json` (capas 2D), `injury_weeks`.
- `wrestler_brands` (Relación N:M): `wrestler_id`, `brand_id` (permite asignar un mismo luchador a más de una marca).
- `staff`: `id`, `company_id`, `name`, `role` (`BOOKER`, `TRAINER`, `REFEREE`, `DOCTOR`, `LIGHTING`, `CLEANING`), `skill_level` (1-20), `salary`.
- `rivalries`: `id`, `brand_id`, `wrestler_a_id`, `wrestler_b_id`, `assigned_booker_id` (null si lo bookea el jugador), `title_id` (nullable), `heat` (0-100), `duration_weeks`, `weeks_elapsed`, `is_active`.
- `promises`: `id`, `wrestler_id`, `type` (`TITLE_PUSH`, `MAIN_EVENT`, `PAY_RAISE`), `deadline_weeks`, `status` (`PENDING`, `KEPT`, `BROKEN`).
- `tryouts`: `id`, `brand_id`, `prospect_count` (1-20), `duration_months`, `cost_paid`, `weeks_remaining`.
- `lawsuits`: `id`, `company_id`, `reason`, `settlement_cost`, `legal_fees_per_week`, `status` (`OPEN`, `SETTLED`, `WON`, `LOST`).
- `shows_history`: `id`, `brand_id`, `date_week`, `tickets_sold`, `ticket_revenue`, `payroll_cost`, `rating`, `events_log_json`.

## 3. Sistemas Core Incluidos en el MVP
1. **Territorios Temáticos al iniciar partida:**
   - *México:* Predominan enmascarados / *high-flyers*.
   - *Europa:* Predominan *heels* altos, fuertes y técnicos.
   - *EE. UU.:* Predominan *brawlers* y showmen.
   - *Japón:* Predomina *strong style* y resistencia.
   *(Todos los territorios tienen variedad, solo varía la probabilidad ponderada de generación y regens).*
2. **Finanzas, Gimnasio y Venta de Boletos:**
   - Al inicio se paga **por lucha (*per-appearance*)**; solo puedes convocar al show a quienes puedas pagar.
   - **Gimnasio:** Costo mensual de renta fijo hasta reunir el capital para comprar un gimnasio propio.
   - **Venta de boletos:** Calculada por la popularidad del elenco en cartelera, donde el **Main Event** aporta el mayor multiplicador.
   - **Robo de talento y juicios:** Fichar desde otra empresa exige prima de fichaje + salario mayor. Si se rompe contrato o hay demanda: pagar indemnización o ir a juicio (gastos legales semanales, baja probabilidad de ganar).
3. **Marcas y Shows:**
   - Creación de múltiples marcas dentro de la empresa, cada una con su propio show, títulos y luchadores asignados (permitiendo **doble o múltiple marca** por luchador).
4. **Tryouts y Modelos 2D Modulares (*Paper-Doll*):**
   - Costo base + escalable según cantidad de prospectos (1-20) y duración (base 3 meses).
   - Incluye prospectos nuevos de cero y *regens* de retirados.
   - Personalización 2D por capas: piel, ojos, nariz, boca, cabello (estilo/largo/color), contextura, tatuajes, cicatrices, atuendo y **toggle de máscara**.
   - Se pueden usar en marcas filiales/shows de tryout y al finalizar el periodo se contratan o se liberan (pudiendo ser fichados por empresas IA).
5. **Simulación de Combates — Opción B:**
   - Feed de **texto narrativo dinámico** (play-by-play con interferencias, ataques por la espalda, fallos de fuerza al intentar levantar a un rival más pesado) acompañado de **retratos 2D animados** chocando y cambiando expresión/estado.
6. **Progresión Dinámica y Decadencia:**
   - Ganar 1v1 = `+1` punto. Portar Título Mundial = `+4`, Midcard = `+3`, Lowcard = `+2` por ciclo/defensa.
   - Fuerza como atributo gatekeeper para llaves de carga y remates.
   - Decadencia gradual de atributos físicos al acercarse a la edad de retiro.
7. **Asistente Semanal Proactivo y Oficina del Booker:**
   - **Resumen semanal:** Resultados del show anterior, finanzas y pendientes (lesiones, contratos, tryouts, promesas).
   - **Inteligencia de alertas:** Avisa si un campeón *midcard* está listo para el Título Mundial o *Main Event*; alerta si las ventas son bajas y sugiere fichar una estrella + con quién ponerla en rivalidad; reporta **descontento, promesas rotas y percepción de favoritismos/injusticias** en el vestuario.
   - **Oficina:** Elegir si el jugador bookea todo o delegar rivalidades específicas (con o sin título) a uno o varios bookers contratados.
8. **Modo Creación Pre-Partida:**
   - Editor para crear empresas (en cualquier tier: indie, provincial, nacional, internacional, mundial) y luchadores (incluyendo estilo, movimiento personal y remate de una lista base) antes de iniciar una partida.

## 4. Criterios de Aceptación del MVP
- Crear empresa en un país, asignar marcas/títulos, contratar/convocar luchadores, ejecutar un tryout y simular al menos 12 semanas seguidas sin errores.
- Visualizar retratos 2D modulares chocando en simulación Opción B y leer reportes semanales coherentes del asistente.
- Exportar e instalar un build funcional en **Windows 10 (`.exe`)** y en **Android (`.apk`)** manteniendo fluidez en hardware sin GPU dedicada.
