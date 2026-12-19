class_name GameCatalog
extends RefCounted
## Catálogo estático de territorios, niveles, salarios, estipulaciones y Paper-Doll 2D v3.

const COUNTRIES: Array[String] = ["Chile", "Argentina", "México", "EE. UU.", "Europa", "Japón", "Mundial"]

const COMPANY_TIERS: Array[Dictionary] = [
	{
		"code": "LOCAL",
		"label": "Local (1★)",
		"budget": 18000,
		"prestige": 15,
		"gym_monthly_cost": 900,
		"stars": 1,
		"difficulty": 1,
		"salary_min": 50,
		"salary_max": 250,
	},
	{
		"code": "PROVINCIAL",
		"label": "Indie / Regional (2★)",
		"budget": 85000,
		"prestige": 34,
		"gym_monthly_cost": 2200,
		"stars": 2,
		"difficulty": 2,
		"salary_min": 300,
		"salary_max": 900,
	},
	{
		"code": "NATIONAL",
		"label": "Nacional / TV (3★)",
		"budget": 450000,
		"prestige": 58,
		"gym_monthly_cost": 5500,
		"stars": 3,
		"difficulty": 3,
		"salary_min": 1200,
		"salary_max": 4500,
	},
	{
		"code": "INTERNATIONAL",
		"label": "Internacional (4★)",
		"budget": 2500000,
		"prestige": 78,
		"gym_monthly_cost": 12000,
		"stars": 4,
		"difficulty": 4,
		"salary_min": 5000,
		"salary_max": 18000,
	},
	{
		"code": "WORLD",
		"label": "Mundial (5★)",
		"budget": 12000000,
		"prestige": 95,
		"gym_monthly_cost": 25000,
		"stars": 5,
		"difficulty": 5,
		"salary_min": 20000,
		"salary_max": 125000,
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

# Capas 2D Paper-Doll v3
const BODY_OPTIONS: Array[String] = ["light", "athletic", "heavy", "giant"]
const BODY_LABELS := {
	"light": "Ligero / High-Flyer",
	"athletic": "Atlético",
	"heavy": "Pesado / Brawler",
	"giant": "Gigante / Powerhouse",
}

const EYE_OPTIONS: Array[String] = ["classic", "intense", "narrow", "wide", "fierce"]
const NOSE_OPTIONS: Array[String] = ["straight", "broad", "sharp", "hooked"]
const MOUTH_OPTIONS: Array[String] = ["neutral", "smirk", "shout", "grit", "frown"]
const HAIR_OPTIONS: Array[String] = ["none", "short", "long", "mohawk", "dreads", "mane"]
const BEARD_OPTIONS: Array[String] = ["none", "stubble", "goatee", "full_beard", "mustache"]
const FACEPAINT_OPTIONS: Array[String] = ["none", "warrior", "skull", "lightning", "clown"]
const TATTOO_OPTIONS: Array[String] = ["none", "tribal", "sleeve", "chest", "full_torso"]
const SCAR_OPTIONS: Array[String] = ["none", "eye", "cheek", "forehead", "cross"]
const MASK_OPTIONS: Array[String] = ["wings", "stripes", "flames", "domino", "bicolor", "tribal"]

const OUTFIT_TIERS := {
	"indie": ["indie_tee", "indie_track", "indie_trunks"],
	"pro": ["pro_bicolor", "pro_geo", "pro_vest"],
	"star": ["star_jacket", "star_pauldrons", "star_cape"],
}

const OUTFIT_OPTIONS: Array[String] = [
	"indie_tee",
	"indie_track",
	"indie_trunks",
	"pro_bicolor",
	"pro_geo",
	"pro_vest",
	"star_jacket",
	"star_pauldrons",
	"star_cape",
]

const OUTFIT_LABELS := {
	"indie_tee": "Indie: Camiseta básica",
	"indie_track": "Indie: Pantalón deportivo",
	"indie_trunks": "Indie: Trusa lisa",
	"pro_bicolor": "Pro (3★): Trusa bicolor",
	"pro_geo": "Pro (3★): Diseño geométrico",
	"pro_vest": "Pro (3★): Chaleco táctico",
	"star_jacket": "Estelar (4-5★): Chaqueta neón",
	"star_pauldrons": "Estelar (4-5★): Hombreras doradas",
	"star_cape": "Estelar (4-5★): Capa de campeón",
}

const SKIN_COLORS: Array[Dictionary] = [
	{"name": "Clara", "hex": "#f2c9ac"},
	{"name": "Media", "hex": "#dfb08c"},
	{"name": "Bronceada", "hex": "#c68b59"},
	{"name": "Morena", "hex": "#9b643b"},
	{"name": "Oscura", "hex": "#6a4126"},
]

const HAIR_COLORS: Array[Dictionary] = [
	{"name": "Negro", "hex": "#171717"},
	{"name": "Castaño", "hex": "#5c3a21"},
	{"name": "Rubio", "hex": "#e2b857"},
	{"name": "Pelirrojo", "hex": "#b8432b"},
	{"name": "Platino", "hex": "#cbd5e1"},
	{"name": "Azul Eléctrico", "hex": "#2563eb"},
	{"name": "Verde Neón", "hex": "#22c55e"},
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
	{"name": "Negro Obsidiana", "hex": "#262626"},
	{"name": "Amarillo Nirvana", "hex": "#ffe600"},
	{"name": "Esmeralda", "hex": "#059669"},
	{"name": "Púrpura", "hex": "#7c3aed"},
	{"name": "Blanco Titanio", "hex": "#e2e8f0"},
]

const OUTFIT_SECONDARY_COLORS: Array[Dictionary] = [
	{"name": "Dorado", "hex": "#ffe600"},
	{"name": "Plata", "hex": "#cbd5e1"},
	{"name": "Cian Neón", "hex": "#38bdf8"},
	{"name": "Rojo Fuego", "hex": "#ef4444"},
	{"name": "Negro", "hex": "#111111"},
	{"name": "Blanco", "hex": "#f8fafc"},
]

const MASK_COLORS: Array[Dictionary] = [
	{"name": "Rojo Lucha", "hex": "#ef4444"},
	{"name": "Azul Rey", "hex": "#2563eb"},
	{"name": "Dorado Azteca", "hex": "#eab308"},
	{"name": "Verde Jade", "hex": "#10b981"},
	{"name": "Negro Sombra", "hex": "#1f2937"},
	{"name": "Plata", "hex": "#cbd5e1"},
	{"name": "Púrpura", "hex": "#7c3aed"},
]

const MASK_SECONDARY_COLORS: Array[Dictionary] = [
	{"name": "Oro Brillante", "hex": "#ffe600"},
	{"name": "Blanco Puro", "hex": "#f8fafc"},
	{"name": "Negro Carbón", "hex": "#111111"},
	{"name": "Cian", "hex": "#38bdf8"},
	{"name": "Carmesí", "hex": "#dc2626"},
]

const PAINT_COLORS: Array[Dictionary] = [
	{"name": "Blanco Espectral", "hex": "#f8fafc"},
	{"name": "Amarillo SWM", "hex": "#ffe600"},
	{"name": "Rojo Sangre", "hex": "#dc2626"},
	{"name": "Azul Eléctrico", "hex": "#38bdf8"},
	{"name": "Verde Tóxico", "hex": "#22c55e"},
]


static func get_tier_defaults(tier_code: String) -> Dictionary:
	for item in COMPANY_TIERS:
		if item["code"] == tier_code:
			return item.duplicate(true)
	return COMPANY_TIERS[0].duplicate(true)


static func calculate_wrestler_salary(tier_code: String, popularity: int, avg_stats: float) -> int:
	var t_info: Dictionary = get_tier_defaults(tier_code)
	var s_min: int = int(t_info.get("salary_min", 50))
	var s_max: int = int(t_info.get("salary_max", 250))
	var quality: float = clampf((float(popularity) * 0.60 + avg_stats * 0.40) / 100.0, 0.0, 1.0)
	var curved: float = pow(quality, 1.35)
	return clampi(int(round(lerpf(float(s_min), float(s_max), curved))), s_min, s_max)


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
		"body": "athletic",
		"skin_color": "#dfb08c",
		"tattoos": "none",
		"scars": "none",
		"facepaint": "none",
		"paint_color": "#f8fafc",
		"outfit": "indie_trunks",
		"outfit_color": "#1d4ed8",
		"outfit_secondary_color": "#ffe600",
		"eyes": "classic",
		"eye_color": "#4a2c18",
		"nose": "straight",
		"mouth": "neutral",
		"beard": "none",
		"hair": "short",
		"hair_color": "#171717",
		"has_mask": false,
		"mask": "wings",
		"mask_color": "#ef4444",
		"mask_secondary_color": "#ffe600",
	}


static func random_appearance(country: String, rng: RandomNumberGenerator, tier_stars: int = 1) -> Dictionary:
	var mask_prob: float = 0.10
	match country:
		"México":
			mask_prob = 0.65
		"Chile":
			mask_prob = 0.25
		"Argentina":
			mask_prob = 0.15
		"Japón":
			mask_prob = 0.18
		"EE. UU.":
			mask_prob = 0.08
		"Europa":
			mask_prob = 0.07
		"Mundial":
			mask_prob = 0.16

	var skin_idx: int = rng.randi_range(0, SKIN_COLORS.size() - 1)
	if country in ["México", "Chile"]:
		skin_idx = rng.randi_range(1, 3)
	elif country in ["Europa", "Argentina", "Japón"]:
		skin_idx = rng.randi_range(0, 2)

	var outfit_pool: Array = OUTFIT_TIERS["indie"]
	if tier_stars == 3:
		outfit_pool = OUTFIT_TIERS["pro"]
	elif tier_stars >= 4:
		outfit_pool = OUTFIT_TIERS["star"]

	var has_mask := rng.randf() < mask_prob
	var facepaint := "none"
	if not has_mask and rng.randf() < (0.18 if tier_stars >= 3 else 0.08):
		facepaint = FACEPAINT_OPTIONS[rng.randi_range(1, FACEPAINT_OPTIONS.size() - 1)]

	return {
		"body": BODY_OPTIONS[rng.randi_range(0, BODY_OPTIONS.size() - 1)],
		"skin_color": SKIN_COLORS[skin_idx]["hex"],
		"tattoos": TATTOO_OPTIONS[rng.randi_range(1, TATTOO_OPTIONS.size() - 1)] if rng.randf() < 0.48 else "none",
		"scars": SCAR_OPTIONS[rng.randi_range(1, SCAR_OPTIONS.size() - 1)] if rng.randf() < 0.28 else "none",
		"facepaint": facepaint,
		"paint_color": PAINT_COLORS[rng.randi_range(0, PAINT_COLORS.size() - 1)]["hex"],
		"outfit": outfit_pool[rng.randi_range(0, outfit_pool.size() - 1)],
		"outfit_color": OUTFIT_COLORS[rng.randi_range(0, OUTFIT_COLORS.size() - 1)]["hex"],
		"outfit_secondary_color": OUTFIT_SECONDARY_COLORS[rng.randi_range(0, OUTFIT_SECONDARY_COLORS.size() - 1)]["hex"],
		"eyes": EYE_OPTIONS[rng.randi_range(0, EYE_OPTIONS.size() - 1)],
		"eye_color": EYE_COLORS[rng.randi_range(0, EYE_COLORS.size() - 1)]["hex"],
		"nose": NOSE_OPTIONS[rng.randi_range(0, NOSE_OPTIONS.size() - 1)],
		"mouth": MOUTH_OPTIONS[rng.randi_range(0, MOUTH_OPTIONS.size() - 1)],
		"beard": BEARD_OPTIONS[rng.randi_range(0, BEARD_OPTIONS.size() - 1)],
		"hair": HAIR_OPTIONS[rng.randi_range(0, HAIR_OPTIONS.size() - 1)],
		"hair_color": HAIR_COLORS[rng.randi_range(0, HAIR_COLORS.size() - 1)]["hex"],
		"has_mask": has_mask,
		"mask": MASK_OPTIONS[rng.randi_range(0, MASK_OPTIONS.size() - 1)],
		"mask_color": MASK_COLORS[rng.randi_range(0, MASK_COLORS.size() - 1)]["hex"],
		"mask_secondary_color": MASK_SECONDARY_COLORS[rng.randi_range(0, MASK_SECONDARY_COLORS.size() - 1)]["hex"],
	}
