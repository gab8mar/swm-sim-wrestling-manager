class_name MatchSimulator
extends RefCounted
## Motor de Simulación Opción B: play-by-play narrativo, gatekeeper de fuerza e interferencias.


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
	var rivalry_heat: int = int(rivalry.get("heat", 0)) if not rivalry.is_empty() else 0

	var score_a: float = _combat_power(wrestler_a) + rng.randf_range(-10.0, 12.0)
	var score_b: float = _combat_power(wrestler_b) + rng.randf_range(-10.0, 12.0)

	var play_by_play: Array = []

	# 1. Choque inicial
	play_by_play.append({
		"text": "¡Suena la campana! %s y %s chocan en el centro del cuadrilátero con toma de réferi." % [name_a, name_b],
		"attacker": "BOTH",
		"effect": "clash",
		"hurt_side": "NONE",
	})

	# 2. Secuencia inicial de golpes / estilo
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

	# 3. Validación de fuerza (gatekeeper de carga)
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

	# 4. Movimiento personal del oponente
	var sec_is_a: bool = not first_a
	var s_atk: Dictionary = wrestler_a if sec_is_a else wrestler_b
	var s_def: Dictionary = wrestler_b if sec_is_a else wrestler_a
	play_by_play.append({
		"text": "%s responde conectando su movimiento personal: ¡%s sobre %s!" % [
			str(s_atk.get("gimmick_name", "")),
			str(s_atk.get("signature_move", "Suplex Alemán")),
			str(s_def.get("gimmick_name", ""))
		],
		"attacker": "A" if sec_is_a else "B",
		"effect": "heavy",
		"hurt_side": "B" if sec_is_a else "A",
	})

	# 5. Interferencia en rivalidad (babyface vs heel)
	var has_interference: bool = false
	var interference_note: String = ""
	var roles_clash: bool = (str(wrestler_a.get("role", "")) != str(wrestler_b.get("role", "")))
	if not rivalry.is_empty() and (roles_clash or rng.randf() < 0.55):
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

	# 6. Contraataque dramático
	play_by_play.append({
		"text": "Ambos luchadores intercambian golpes al límite de sus fuerzas; ¡el público se pone de pie!",
		"attacker": "BOTH",
		"effect": "clash",
		"hurt_side": "NONE",
	})

	# Determinar ganador tras la secuencia
	var a_wins: bool = score_a >= score_b
	var winner: Dictionary = wrestler_a if a_wins else wrestler_b
	var loser: Dictionary = wrestler_b if a_wins else wrestler_a
	var w_tag: String = "A" if a_wins else "B"
	var l_tag: String = "B" if a_wins else "A"

	# 7. Remate (con validación de fuerza para remate de impacto)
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

	# 8. Conteo de 3
	play_by_play.append({
		"text": "¡Uno... Dos... TRES! Victoria para %s." % str(winner["gimmick_name"]),
		"attacker": w_tag,
		"effect": "pin",
		"hurt_side": l_tag,
	})

	# Cálculo de calidad del combate (rating 0-100)
	var avg_ring: float = (float(wrestler_a.get("in_ring", 50)) + float(wrestler_b.get("in_ring", 50))) * 0.5
	var avg_pop: float = (float(wrestler_a.get("popularity", 30)) + float(wrestler_b.get("popularity", 30))) * 0.5
	var avg_cha: float = (float(wrestler_a.get("charisma", 50)) + float(wrestler_b.get("charisma", 50))) * 0.5
	var staff_bonus: float = (ref_skill - 8.0) * 0.6 + (light_skill - 8.0) * 0.5
	var rivalry_bonus: float = float(rivalry_heat) * 0.12
	var title_bonus: float = 6.0 if not title.is_empty() else 0.0
	var rating: int = clampi(
		int(round(avg_ring * 0.50 + avg_pop * 0.25 + avg_cha * 0.15 + staff_bonus + rivalry_bonus + title_bonus + rng.randf_range(-4.0, 6.0))),
		20,
		99
	)

	# Pequeña probabilidad de lesión (4%)
	var injured_id: int = -1
	var injury_weeks: int = 0
	if rng.randf() < 0.04:
		injured_id = int(loser.get("id", -1))
		injury_weeks = rng.randi_range(2, 5)
		play_by_play.append({
			"text": "Parte médico: %s sale cojeando del ring (%d semanas de baja estimadas)." % [str(loser["gimmick_name"]), injury_weeks],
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
		"is_main_event": bool(context.get("is_main_event", false)),
	}


static func apply_match_progression(db: Node, match_result: Dictionary, title: Dictionary = {}, trainer_skill: float = 0.0) -> Dictionary:
	if db == null or not db.is_open():
		return {}
	var winner_id: int = int(match_result.get("winner_id", 0))
	var loser_id: int = int(match_result.get("loser_id", 0))
	var winner: Dictionary = db.get_by_id("wrestlers", winner_id)
	var loser: Dictionary = db.get_by_id("wrestlers", loser_id)
	if winner.is_empty() or loser.is_empty():
		return {}

	# Regla RFD: Victoria 1v1 = +1 punto; Título Mundial = +4, Midcard = +3, Lowcard = +2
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
		if old_holder != winner_id:
			title_changed = true
			db.update_row("titles", int(title["id"]), {"current_holder_id": winner_id})

	var trainer_bonus: int = 1 if trainer_skill >= 14.0 else 0
	var main_stat := _primary_stat_for_style(str(winner.get("fighting_style", "Técnico")))
	var cur_stat_val: int = int(winner.get(main_stat, 50))
	var new_stat_val: int = clampi(cur_stat_val + stat_points + trainer_bonus, 10, 99)

	var pop_gain: int = 2 if int(match_result.get("rating", 50)) >= 72 else 1
	if not title.is_empty():
		pop_gain += 1

	db.update_row("wrestlers", winner_id, {
		main_stat: new_stat_val,
		"popularity": clampi(int(winner.get("popularity", 30)) + pop_gain, 1, 99),
		"momentum": clampi(int(winner.get("momentum", 50)) + 6, 0, 100),
		"happiness": clampi(int(winner.get("happiness", 75)) + 3, 0, 100),
	})

	var loser_update := {
		"momentum": clampi(int(loser.get("momentum", 50)) - 4, 0, 100),
	}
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
	}


static func _combat_power(w: Dictionary) -> float:
	return (
		float(w.get("in_ring", 50)) * 0.35
		+ float(w.get("strength", 50)) * 0.25
		+ float(w.get("speed", 50)) * 0.20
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
