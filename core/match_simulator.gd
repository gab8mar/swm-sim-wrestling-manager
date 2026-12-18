class_name MatchSimulator
extends RefCounted
## Motor de Simulación Opción B: estipulaciones especiales, ganador pactado (✓/✗), progresión y regla pop=0.


static func simulate_match(wrestler_a: Dictionary, wrestler_b: Dictionary, context: Dictionary = {}, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var name_a: String = str(wrestler_a.get("gimmick_name", "Luchador A"))
	var name_b: String = str(wrestler_b.get("gimmick_name", "Luchador B"))
	var id_a: int = int(wrestler_a.get("id", 0))
	var id_b: int = int(wrestler_b.get("id", 0))

	var ref_skill: float = float(context.get("referee_skill", 8.0))
	var light_skill: float = float(context.get("lighting_skill", 8.0))
	var rivalry: Dictionary = context.get("rivalry", {})
	var title: Dictionary = context.get("title", {})
	var stipulation: String = str(context.get("stipulation", "1v1"))
	var ring_type: String = str(context.get("ring_type", "Ring Clásico 4 Lados"))
	var arena: String = str(context.get("arena", "Coliseo Nacional"))
	var modality: String = str(context.get("modality", "Normal (Pin / Rendición)"))
	var booked_winner_id: int = int(context.get("booked_winner_id", -1))
	var rivalry_heat: int = int(rivalry.get("heat", 0)) if not rivalry.is_empty() else 0

	var score_a: float = _combat_power(wrestler_a) + rng.randf_range(-10.0, 12.0)
	var score_b: float = _combat_power(wrestler_b) + rng.randf_range(-10.0, 12.0)

	var play_by_play: Array = []

	# 1. Presentación con estipulación, ring y arena
	play_by_play.append({
		"text": "[%s | %s | %s] ¡Suena la campana! %s y %s chocan en una lucha %s." % [
			arena, ring_type, modality, name_a, name_b, stipulation
		],
		"attacker": "BOTH",
		"effect": "clash",
		"hurt_side": "NONE",
	})

	# 2. Secuencia inicial
	var first_a: bool = rng.randf() < 0.52
	var f_atk: String = name_a if first_a else name_b
	var f_def: String = name_b if first_a else name_a
	var f_side: String = "B" if first_a else "A"
	play_by_play.append({
		"text": "%s toma la iniciativa con una ráfaga de antebrazos y derriba a %s." % [f_atk, f_def],
		"attacker": "A" if first_a else "B",
		"effect": "hit",
		"hurt_side": f_side,
	})

	# 3. Validación de fuerza (gatekeeper)
	var lifter: Dictionary = wrestler_a if first_a else wrestler_b
	var target: Dictionary = wrestler_b if first_a else wrestler_a
	var lifter_tag: String = "A" if first_a else "B"
	var target_tag: String = "B" if first_a else "A"
	var lifter_name: String = str(lifter.get("gimmick_name", "Atacante"))
	var target_name: String = str(target.get("gimmick_name", "Rival"))
	var can_lift: bool = float(lifter.get("strength", 50)) * 1.45 >= float(target.get("weight", 90))
	if can_lift:
		play_by_play.append({
			"text": "%s demuestra su potencia (%d FUE) levantando los %d kg de %s en un súplex brutal." % [
				lifter_name, int(lifter.get("strength", 50)), int(target.get("weight", 90)), target_name
			],
			"attacker": lifter_tag,
			"effect": "heavy",
			"hurt_side": target_tag,
		})
	else:
		play_by_play.append({
			"text": "¡Fallo de fuerza! %s intenta cargar los %d kg de %s, pero sus rodillas ceden y recibe un rodillazo." % [
				lifter_name, int(target.get("weight", 90)), target_name
			],
			"attacker": target_tag,
			"effect": "fail_lift",
			"hurt_side": lifter_tag,
		})
		if first_a:
			score_a -= 6.0
		else:
			score_b -= 6.0

	# 4. Movimiento personal y sabor de estipulación
	var sec_is_a: bool = not first_a
	var s_atk: Dictionary = wrestler_a if sec_is_a else wrestler_b
	var s_def: Dictionary = wrestler_b if sec_is_a else wrestler_a
	var stip_detail := ""
	if stipulation in ["Ladder", "TLC"]:
		stip_detail = " tras impactar sobre una escalera metálica"
	elif stipulation in ["Cage", "Hell in a Cell"]:
		stip_detail = " estrellándolo contra la malla de acero"
	elif stipulation == "Royal Rumble":
		stip_detail = " dejándolo al borde de la tercera cuerda"
	play_by_play.append({
		"text": "%s responde conectando su movimiento personal: ¡%s sobre %s%s!" % [
			str(s_atk.get("gimmick_name", "")),
			str(s_atk.get("signature_move", "Suplex Alemán")),
			str(s_def.get("gimmick_name", "")),
			stip_detail
		],
		"attacker": "A" if sec_is_a else "B",
		"effect": "heavy",
		"hurt_side": "B" if sec_is_a else "A",
	})

	# 5. Interferencia en rivalidad (no ocurre dentro de Hell in a Cell cerrada salvo sorpresa)
	var has_interference: bool = false
	var interference_note: String = ""
	var roles_clash: bool = (str(wrestler_a.get("role", "")) != str(wrestler_b.get("role", "")))
	if not rivalry.is_empty() and stipulation != "Hell in a Cell" and (roles_clash or rng.randf() < 0.55):
		has_interference = true
		var heel_is_a: bool = str(wrestler_a.get("role", "")) == "HEEL"
		var victim: String = name_b if heel_is_a else name_a
		var perp: String = name_a if heel_is_a else name_b
		var victim_side: String = "B" if heel_is_a else "A"
		play_by_play.append({
			"text": "¡CAOS EN RINGSIDE! Un aliado rudo distrae al árbitro y %s ataca por la espalda a %s." % [perp, victim],
			"attacker": "A" if heel_is_a else "B",
			"effect": "interference",
			"hurt_side": victim_side,
		})
		interference_note = "Interferencia en rivalidad a favor de %s" % perp
		if heel_is_a:
			score_a += 5.0
		else:
			score_b += 5.0

	# 6. Clímax dramático
	play_by_play.append({
		"text": "Ambos luchadores intercambian golpes al límite de sus fuerzas; ¡el público se pone de pie!",
		"attacker": "BOTH",
		"effect": "clash",
		"hurt_side": "NONE",
	})

	# Respetar ganador elegido por el jugador (✓ / ✗) si es válido
	var a_wins: bool = score_a >= score_b
	if booked_winner_id == id_a:
		a_wins = true
	elif booked_winner_id == id_b:
		a_wins = false

	var winner: Dictionary = wrestler_a if a_wins else wrestler_b
	var loser: Dictionary = wrestler_b if a_wins else wrestler_a
	var w_tag: String = "A" if a_wins else "B"
	var l_tag: String = "B" if a_wins else "A"

	# 7. Remate
	var win_can_finish: bool = float(winner.get("strength", 50)) * 1.45 >= float(loser.get("weight", 90))
	if win_can_finish or str(winner.get("fighting_style", "")) in ["High-Flyer", "Técnico"]:
		play_by_play.append({
			"text": "¡MOMENTO DECISIVO! %s ejecuta su remate '%s' y deja tendido a %s." % [
				str(winner["gimmick_name"]), str(winner.get("finisher_move", "Remate Final")), str(loser["gimmick_name"])
			],
			"attacker": w_tag,
			"effect": "finisher",
			"hurt_side": l_tag,
		})
	else:
		play_by_play.append({
			"text": "%s sorprende con un paquetito rápido tras revertir el intento de carga sobre %s." % [
				str(winner["gimmick_name"]), str(loser["gimmick_name"])
			],
			"attacker": w_tag,
			"effect": "hit",
			"hurt_side": l_tag,
		})

	# 8. Definición según estipulación
	var finish_line := "¡Uno... Dos... TRES! Victoria para %s." % str(winner["gimmick_name"])
	if stipulation == "Royal Rumble":
		finish_line = "¡POR ENCIMA DE LA TERCERA CUERDA! %s gana el Royal Rumble y obtiene oportunidad titular estelar." % str(winner["gimmick_name"])
	elif stipulation == "Hell in a Cell":
		finish_line = "¡Uno... Dos... TRES dentro de la Celda Infernal! %s pone fin definitivo a esta rivalidad." % str(winner["gimmick_name"])
	elif stipulation in ["Submission", "Last Man Standing"]:
		finish_line = "¡El rival no responde! Victoria contundente para %s en %s." % [str(winner["gimmick_name"]), stipulation]

	play_by_play.append({
		"text": finish_line,
		"attacker": w_tag,
		"effect": "pin",
		"hurt_side": l_tag,
	})

	# Calidad del combate (0-100)
	var avg_ring: float = (float(wrestler_a.get("in_ring", 50)) + float(wrestler_b.get("in_ring", 50))) * 0.5
	var avg_pop: float = (float(wrestler_a.get("popularity", 30)) + float(wrestler_b.get("popularity", 30))) * 0.5
	var avg_cha: float = (float(wrestler_a.get("charisma", 50)) + float(wrestler_b.get("charisma", 50))) * 0.5
	var staff_bonus: float = (ref_skill - 8.0) * 0.6 + (light_skill - 8.0) * 0.5
	var rivalry_bonus: float = float(rivalry_heat) * 0.12
	var title_bonus: float = 6.0 if not title.is_empty() else 0.0
	var stip_bonus: float = 0.0
	if stipulation == "Hell in a Cell":
		stip_bonus = 10.0
	elif stipulation in ["Royal Rumble", "TLC", "Ladder", "Cage"]:
		stip_bonus = 6.0

	var rating: int = clampi(
		int(round(avg_ring * 0.48 + avg_pop * 0.24 + avg_cha * 0.15 + staff_bonus + rivalry_bonus + title_bonus + stip_bonus + rng.randf_range(-4.0, 6.0))),
		20,
		99
	)

	var injured_id: int = -1
	var injury_weeks: int = 0
	var inj_prob: float = 0.07 if stipulation in ["Hell in a Cell", "TLC", "Cage", "Ladder"] else 0.04
	if rng.randf() < inj_prob:
		injured_id = int(loser.get("id", -1))
		injury_weeks = rng.randi_range(2, 5)
		play_by_play.append({
			"text": "Parte médico: %s sale lastimado del ring (%d semanas de baja estimadas)." % [str(loser["gimmick_name"]), injury_weeks],
			"attacker": "NONE",
			"effect": "hit",
			"hurt_side": l_tag,
		})

	return {
		"wrestler_a_id": id_a,
		"wrestler_b_id": id_b,
		"wrestler_a_name": name_a,
		"wrestler_b_name": name_b,
		"winner_id": int(winner.get("id", 0)),
		"loser_id": int(loser.get("id", 0)),
		"winner_name": str(winner["gimmick_name"]),
		"loser_name": str(loser["gimmick_name"]),
		"rating": rating,
		"play_by_play": play_by_play,
		"has_interference": has_interference,
		"interference_note": interference_note,
		"injured_id": injured_id,
		"injury_weeks": injury_weeks,
		"title_id": int(title.get("id", -1)) if not title.is_empty() else -1,
		"title_name": str(title.get("name", "")) if not title.is_empty() else "",
		"rivalry_id": int(rivalry.get("id", -1)) if not rivalry.is_empty() else -1,
		"stipulation": stipulation,
		"ring_type": ring_type,
		"arena": arena,
		"modality": modality,
		"is_main_event": bool(context.get("is_main_event", false)),
	}


static func apply_match_progression(db: Node, match_result: Dictionary, title: Dictionary = {}, trainer_skill: float = 0.0, current_week: int = 1, company_id: int = -1) -> Dictionary:
	if db == null or not db.is_open():
		return {}
	var winner_id: int = int(match_result.get("winner_id", 0))
	var loser_id: int = int(match_result.get("loser_id", 0))
	var winner: Dictionary = db.get_by_id("wrestlers", winner_id)
	var loser: Dictionary = db.get_by_id("wrestlers", loser_id)
	if winner.is_empty() or loser.is_empty():
		return {}

	var stipulation: String = str(match_result.get("stipulation", "1v1"))

	# Victoria 1v1 = +1 punto; Título Mundial = +4, Midcard = +3, Lowcard = +2
	var stat_points: int = 1
	var title_changed: bool = false
	if not title.is_empty():
		var t_tier: String = str(title.get("tier", "LOWCARD"))
		match t_tier:
			"WORLD":
				stat_points += 4
			"MIDCARD":
				stat_points += 3
			_:
				stat_points += 2
		var old_holder: int = int(title["current_holder_id"]) if title.get("current_holder_id") != null else -1
		var resolved_comp_id: int = company_id
		if resolved_comp_id <= 0:
			var b: Dictionary = db.get_by_id("brands", int(title.get("brand_id", 0)))
			resolved_comp_id = int(b.get("company_id", 1))
		if old_holder != winner_id:
			title_changed = true
			db.update_row("titles", int(title["id"]), {"current_holder_id": winner_id})
			TeamManager.record_title_change(db, int(title["id"]), winner_id, resolved_comp_id, current_week)
		else:
			TeamManager.record_title_defense(db, int(title["id"]), winner_id)

	# Hell in a Cell cierra definitivamente la rivalidad activa
	var rivalry_closed: bool = false
	var riv_id: int = int(match_result.get("rivalry_id", -1))
	if stipulation == "Hell in a Cell" and riv_id > 0:
		db.update_row("rivalries", riv_id, {"is_active": 0, "heat": 100})
		rivalry_closed = true

	var trainer_bonus: int = 1 if trainer_skill >= 14.0 else 0
	var main_stat := _primary_stat_for_style(str(winner.get("fighting_style", "Técnico")))
	var cur_stat_val: int = int(winner.get(main_stat, 50))
	var new_stat_val: int = clampi(cur_stat_val + stat_points + trainer_bonus, 10, 99)

	var pop_gain: int = 2 if int(match_result.get("rating", 50)) >= 70 else 1
	if not title.is_empty():
		pop_gain += 2
	if stipulation == "Royal Rumble":
		pop_gain += 10

	var winner_update := {
		main_stat: new_stat_val,
		"popularity": clampi(int(winner.get("popularity", 30)) + pop_gain, 0, 99),
		"momentum": clampi(int(winner.get("momentum", 50)) + 6, 0, 100),
		"happiness": clampi(int(winner.get("happiness", 75)) + 3, 0, 100),
		"wins": int(winner.get("wins", 0)) + 1,
	}
	if stipulation == "Royal Rumble":
		winner_update["has_rumble_shot"] = 1
	db.update_row("wrestlers", winner_id, winner_update)

	# Impacto de derrota y regla crítica de popularidad 0
	var loser_pop: int = int(loser.get("popularity", 30))
	var loser_update := {
		"momentum": clampi(int(loser.get("momentum", 50)) - 5, 0, 100),
		"losses": int(loser.get("losses", 0)) + 1,
	}
	var stat_penalized: bool = false
	if loser_pop <= 0:
		loser_update["popularity"] = 0
		stat_penalized = true
		for st in ["strength", "speed", "in_ring", "agility", "jumping"]:
			loser_update[st] = maxi(10, int(loser.get(st, 50)) - 1)
	else:
		var pop_loss: int = 3 if not title.is_empty() else 2
		loser_update["popularity"] = maxi(0, loser_pop - pop_loss)

	var injured_id: int = int(match_result.get("injured_id", -1))
	if injured_id == loser_id and int(match_result.get("injury_weeks", 0)) > 0:
		loser_update["status"] = "INJURED"
		loser_update["injury_weeks"] = int(match_result.get("injury_weeks", 2))
	db.update_row("wrestlers", loser_id, loser_update)

	return {
		"winner_id": winner_id,
		"stat_boosted": main_stat,
		"points_added": stat_points + trainer_bonus,
		"title_changed": title_changed,
		"rivalry_closed": rivalry_closed,
		"rumble_shot_awarded": stipulation == "Royal Rumble",
		"loser_stat_penalized": stat_penalized,
	}


static func _combat_power(w: Dictionary) -> float:
	return (
		float(w.get("in_ring", 50)) * 0.30
		+ float(w.get("strength", 50)) * 0.22
		+ float(w.get("speed", 50)) * 0.18
		+ float(w.get("agility", 50)) * 0.10
		+ float(w.get("momentum", 50)) * 0.20
	)


static func _primary_stat_for_style(style: String) -> String:
	match style:
		"High-Flyer":
			return "speed"
		"Powerhouse", "Brawler":
			return "strength"
		"Showman":
			return "charisma"
		_:
			return "in_ring"
