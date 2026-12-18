class_name GameCatalog
extends RefCounted
## Catálogo estático de territorios, niveles, estipulaciones, movimientos y opciones 2D (Paper-Doll).

const COUNTRIES: Array[String] = ["México", "Europa", "EE. UU.", "Japón"]

const COMPANY_TIERS: Array[Dictionary] = [
	{
		"code": "LOCAL",
		"label": "Local (Indie)",
		"budget": 15000,
		"prestige": 15,
		"gym_monthly_cost": 1000,
		"stars": 1,
		"difficulty": 1,
	},
	{
		"code": "PROVINCIAL",
		"label": "Provincial (Regional)",
		"budget": 45000,
		"prestige": 30,
		"gym_monthly_cost": 2200,
		"stars": 2,
		"difficulty": 2,
	},
	{
		"code": "NATIONAL",
		"label": "Nacional",
		"budget": 180000,
		"prestige": 55,
		"gym_monthly_cost": 5000,
		"stars": 3,
		"difficulty": 3,
	},
	{
		"code": "INTERNATIONAL",
		"label": "Internacional",
		"budget": 550000,
		"prestige": 75,
		"gym_monthly_cost": 9500,
		"stars": 4,
		"difficulty": 4,
	},
	{
		"code": "WORLD",
		"label": "Mundial",
		"budget": 1500000,
		"prestige": 92,
		"gym_monthly_cost": 18000,
		"stars": 5,
		"difficulty": 5,
	},
]

const TITLE_TIERS: Array[Dictionary] = [
	{"code": "WORLD", "label": "Título Mundial"},
	{"code": "MIDCARD", "label": "Título Midcard"},
	{"code": "LOWCARD", "label": "Título Lowcard"},
]

const SHOW_CATEGORIES: Array[Dictionary] = [
	{"code": "MAIN", "label": "Show Principal"},
	{"code": "SECONDARY", "label": "Show Secundario"},
	{"code": "DEVELOPMENTAL", "label": "Show Filial"},
]

const BRAND_COLORS: Array[Dictionary] = [
	{"name": "Amarillo SWM", "hex": "#FFE600"},
	{"name": "Rojo Carmesí", "hex": "#EF4444"},
	{"name": "Azul Eléctrico", "hex": "#38BDF8"},
	{"name": "Verde Esmeralda", "hex": "#22C55E"},
	{"name": "Púrpura", "hex": "#A855F7"},
	{"name": "Naranja", "hex": "#F97316"},
]

const STIPULATIONS: Array[String] = [
	"1v1",
	"Tag Team",
	"Triple Threat",
	"Fatal 4-Way",
	"Ladder",
	"TLC",
	"Cage",
	"Last Man Standing",
	"Submission",
	"Hell in a Cell",
	"Royal Rumble",
]

const RING_TYPES: Array[String] = [
	"Ring Clásico 4 Lados",
	"Ring Hexagonal",
	"Jaula de Acero",
	"Celda Infernal",
	"Sin Cuerdas (UWF)",
]

const ARENAS: Array[String] = [
	"Gimnasio Local",
	"Salón Indie",
	"Coliseo Nacional",
	"Estadio Mundial PPV",
]

const MODALITIES: Array[String] = [
	"Normal (Pin / Rendición)",
	"Sin Descalificación",
	"Solo por Rendición",
	"Eliminación",
	"Batalla Real (Sobre la 3ra cuerda)",
]

const WRESTLER_ROLES: Array[Dictionary] = [
	{"code": "BABYFACE", "label": "Técnico (Babyface)"},
	{"code": "HEEL", "label": "Rudo (Heel)"},
	{"code": "TWEENER", "label": "Neutro (Tweener)"},
]

const WRESTLER_STATUSES: Array[Dictionary] = [
	{"code": "MAIN_EVENT", "label": "Main Event"},
	{"code": "MIDCARD", "label": "Midcard"},
	{"code": "LOWCARD", "label": "Lowcard"},
	{"code": "TRYOUT", "label": "Tryout / Prospecto"},
	{"code": "INJURED", "label": "Lesionado"},
	{"code": "RETIRED", "label": "Retirado"},
]

const FIGHTING_STYLES: Array[String] = [
	"High-Flyer",
	"Técnico",
	"Brawler",
	"Strong Style",
	"Powerhouse",
	"Showman",
]

const SHOW_DAYS: Array[String] = [
	"Lunes",
	"Martes",
	"Miércoles",
	"Jueves",
	"Viernes",
	"Sábado",
	"Domingo",
]

const SIGNATURE_MOVES: Array[String] = [
	"Tope Suicida",
	"Hurricanrana Invertida",
	"Suplex Alemán",
	"Llave al Brazo Cruzado",
	"Lazo al Cuello Relámpago",
	"Quebradora Espalda con Rodilla",
	"Patada Enziguri",
	"Plancha Cruzada desde Tercera",
	"Desnucadora Giratoria",
	"Rompecaras con Impulso",
	"Ante-brazo Europeo",
	"Súplex de Bandera",
	"Barrida Rusa de Pierna",
	"Codazo Biónico",
]

const FINISHER_MOVES: Array[String] = [
	"Estrella Fugaz 450",
	"Mística del Cielo",
	"Bomba Titánica",
	"Martinete Imperial",
	"Lariat de Acero",
	"Candado del Infierno",
	"Rompecráneos Final",
	"Driver del Sol Naciente",
	"Lanza Devastadora",
	"Tornado DDT Supremo",
	"Guillotina Nocturna",
	"Torre de Poder",
	"Rodillazo Relámpago",
	"Vuelo del Fénix",
]

# Capas 2D Paper-Doll
const BODY_OPTIONS: Array[String] = ["standard", "heavy", "lean"]
const TATTOO_OPTIONS: Array[String] = ["none", "tribal", "sleeve", "chest"]
const SCAR_OPTIONS: Array[String] = ["none", "eye", "cheek", "forehead"]
const OUTFIT_OPTIONS: Array[String] = ["singlet", "trunks", "jacket"]
const EYE_OPTIONS: Array[String] = ["intense", "classic", "narrow"]
const NOSE_OPTIONS: Array[String] = ["straight", "broad", "sharp"]
const MOUTH_OPTIONS: Array[String] = ["neutral", "smirk", "shout"]
const HAIR_OPTIONS: Array[String] = ["none", "short", "long", "mohawk"]
const MASK_OPTIONS: Array[String] = ["lucha_classic", "lucha_flame", "lucha_tech"]

const SKIN_COLORS: Array[Dictionary] = [
	{"name": "Clara", "hex": "#f2c9ac"},
	{"name": "Media", "hex": "#dfb08c"},
	{"name": "Bronceada", "hex": "#c68b59"},
	{"name": "Morena", "hex": "#9b643b"},
	{"name": "Oscura", "hex": "#6a4126"},
]

const HAIR_COLORS: Array[Dictionary] = [
	{"name": "Negro", "hex": "#1e293b"},
	{"name": "Castaño", "hex": "#5c3a21"},
	{"name": "Rubio", "hex": "#e2b857"},
	{"name": "Pelirrojo", "hex": "#b8432b"},
	{"name": "Platino", "hex": "#cbd5e1"},
	{"name": "Azul Eléctrico", "hex": "#2563eb"},
]

const EYE_COLORS: Array[Dictionary] = [
	{"name": "Café", "hex": "#4a2c18"},
	{"name": "Azul", "hex": "#38bdf8"},
	{"name": "Verde", "hex": "#22c55e"},
	{"name": "Ámbar", "hex": "#f59e0b"},
	{"name": "Gris", "hex": "#94a3b8"},
]

const OUTFIT_COLORS: Array[Dictionary] = [
	{"name": "Azul Cobalto", "hex": "#1d4ed8"},
	{"name": "Rojo Carmesí", "hex": "#dc2626"},
	{"name": "Negro Obsidiana", "hex": "#334155"},
	{"name": "Dorado", "hex": "#d97706"},
	{"name": "Esmeralda", "hex": "#059669"},
	{"name": "Púrpura", "hex": "#7c3aed"},
	{"name": "Blanco Titanio", "hex": "#e2e8f0"},
]

const MASK_COLORS: Array[Dictionary] = [
	{"name": "Rojo Lucha", "hex": "#ef4444"},
	{"name": "Azul Rey", "hex": "#2563eb"},
	{"name": "Dorado Azteca", "hex": "#eab308"},
	{"name": "Verde Jade", "hex": "#10b981"},
	{"name": "Negro Sombra", "hex": "#1f2937"},
	{"name": "Plata", "hex": "#cbd5e1"},
]


static func get_tier_defaults(tier_code: String) -> Dictionary:
	for item in COMPANY_TIERS:
		if item["code"] == tier_code:
			return item.duplicate(true)
	return COMPANY_TIERS[0].duplicate(true)


static func get_tier_label(tier_code: String) -> String:
	for item in COMPANY_TIERS:
		if item["code"] == tier_code:
			return item["label"]
	return tier_code


static func format_stars(filled: int, total: int = 5) -> String:
	var s := ""
	for i in range(total):
		s += "★" if i < filled else "☆"
	return s


static func get_category_label(cat_code: String) -> String:
	for c in SHOW_CATEGORIES:
		if c["code"] == cat_code:
			return c["label"]
	return "Show Principal"


static func get_role_label(role_code: String) -> String:
	for item in WRESTLER_ROLES:
		if item["code"] == role_code:
			return item["label"]
	return role_code


static func get_status_label(status_code: String) -> String:
	for item in WRESTLER_STATUSES:
		if item["code"] == status_code:
			return item["label"]
	return status_code


static func default_appearance() -> Dictionary:
	return {
		"body": "standard",
		"skin_color": "#dfb08c",
		"tattoos": "none",
		"scars": "none",
		"outfit": "trunks",
		"outfit_color": "#1d4ed8",
		"eyes": "classic",
		"eye_color": "#4a2c18",
		"nose": "straight",
		"mouth": "neutral",
		"hair": "short",
		"hair_color": "#1e293b",
		"has_mask": false,
		"mask": "lucha_classic",
		"mask_color": "#ef4444",
	}


static func random_appearance(country: String, rng: RandomNumberGenerator) -> Dictionary:
	var mask_prob: float = 0.12
	match country:
		"México":
			mask_prob = 0.65
		"Japón":
			mask_prob = 0.18
		"EE. UU.":
			mask_prob = 0.08
		"Europa":
			mask_prob = 0.06

	var skin_idx: int = rng.randi_range(0, SKIN_COLORS.size() - 1)
	if country == "México":
		skin_idx = rng.randi_range(1, 3)
	elif country == "Europa":
		skin_idx = rng.randi_range(0, 2)
	elif country == "Japón":
		skin_idx = rng.randi_range(0, 2)

	return {
		"body": BODY_OPTIONS[rng.randi_range(0, BODY_OPTIONS.size() - 1)],
		"skin_color": SKIN_COLORS[skin_idx]["hex"],
		"tattoos": TATTOO_OPTIONS[rng.randi_range(0, TATTOO_OPTIONS.size() - 1)] if rng.randf() < 0.4 else "none",
		"scars": SCAR_OPTIONS[rng.randi_range(0, SCAR_OPTIONS.size() - 1)] if rng.randf() < 0.25 else "none",
		"outfit": OUTFIT_OPTIONS[rng.randi_range(0, OUTFIT_OPTIONS.size() - 1)],
		"outfit_color": OUTFIT_COLORS[rng.randi_range(0, OUTFIT_COLORS.size() - 1)]["hex"],
		"eyes": EYE_OPTIONS[rng.randi_range(0, EYE_OPTIONS.size() - 1)],
		"eye_color": EYE_COLORS[rng.randi_range(0, EYE_COLORS.size() - 1)]["hex"],
		"nose": NOSE_OPTIONS[rng.randi_range(0, NOSE_OPTIONS.size() - 1)],
		"mouth": MOUTH_OPTIONS[rng.randi_range(0, MOUTH_OPTIONS.size() - 1)],
		"hair": HAIR_OPTIONS[rng.randi_range(0, HAIR_OPTIONS.size() - 1)],
		"hair_color": HAIR_COLORS[rng.randi_range(0, HAIR_COLORS.size() - 1)]["hex"],
		"has_mask": rng.randf() < mask_prob,
		"mask": MASK_OPTIONS[rng.randi_range(0, MASK_OPTIONS.size() - 1)],
		"mask_color": MASK_COLORS[rng.randi_range(0, MASK_COLORS.size() - 1)]["hex"],
	}
