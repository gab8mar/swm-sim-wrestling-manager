class_name AIAndWorld
extends RefCounted
## Orquestador semanal del universo: cartelera automática (hasta 7 combates), simulación e IA.


static func generate_auto_card(db: Node, brand_id: int, budget: int) -> Array:
	if db == null or not db.is_open():
		return []
	var brand: Dictionary = db.get_by_id("brands", brand_id)
	if brand.is_empty():
		return []
	var company_id: int = int(brand["company_id"])
	var max_matches: int = clampi(int(brand.get("match_count", 4)), 3, 7)

	var avail: Array = db.query(
		"SELECT w.* FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "WHERE wb.brand_id = ? AND w.status NOT IN ('INJURED', 'RETIRED') "
		+ "ORDER BY w.popularity DESC, w.id ASC;",
		[brand_id]
	)
	if avail.size() < 2:
		avail = db.query(
			"SELECT DISTINCT w.* FROM wrestlers w "
			+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
			+ "INNER JOIN brands b ON b.id = wb.brand_id "
			+ "WHERE b.company_id = ? AND w.status NOT IN ('INJURED', 'RETIRED') "
			+ "ORDER BY w.popularity DESC, w.id ASC;",
			[company_id]
		)

	var by_id := {}
	for w in avail:
		by_id[int(w["id"])] = w

	var matches: Array = []
	var used_ids := {}
	var cost_acc: int = 0

	var rivs: Array = db.query("SELECT * FROM rivalries WHERE brand_id = ? AND is_active = 1 ORDER BY heat DESC;", [brand_id])
	for r in rivs:
		if matches.size() >= max_matches:
			break
		var a_id: int = int(r["wrestler_a_id"])
		var b_id: int = int(r["wrestler_b_id"])
		if used_ids.has(a_id) or used_ids.has(b_id):
			continue
		if not by_id.has(a_id) or not by_id.has(b_id):
			continue
		var pair_cost: int = _appearance_cost(by_id[a_id]) + _appearance_cost(by_id[b_id])
		if cost_acc + pair_cost > budget and not matches.is_empty():
			continue
		used_ids[a_id] = true
		used_ids[b_id] = true
		cost_acc += pair_cost
		matches.append({
			"wrestler_a_id": a_id,
			"wrestler_b_id": b_id,
			"rivalry_id": int(r["id"]),
			"title_id": int(r["title_id"]) if r.get("title_id") != null else -1,
			"stipulation": "1v1",
			"ring_type": GameCatalog.RING_TYPES[0],
			"arena": GameCatalog.ARENAS[2],
			"modality": GameCatalog.MODALITIES[0],
			"booked_winner_id": -1,
			"is_main_event": false,
		})

	var pool: Array = []
	for w in avail:
		if not used_ids.has(int(w["id"])):
			pool.append(w)

	var titles: Array = BrandManager.get_brand_titles(db, brand_id)
	var world_title_id: int = -1
	for t in titles:
		if str(t["tier"]) == "WORLD":
			world_title_id = int(t["id"])
			break

	var idx: int = 0
	while matches.size() < max_matches and idx + 1 < pool.size():
		var wa: Dictionary = pool[idx]
		var wb: Dictionary = pool[idx + 1]
		idx += 2
		var pair_cost: int = _appearance_cost(wa) + _appearance_cost(wb)
		if cost_acc + pair_cost > budget and not matches.is_empty():
			break
		cost_acc += pair_cost
		matches.append({
			"wrestler_a_id": int(wa["id"]),
			"wrestler_b_id": int(wb["id"]),
			"rivalry_id": -1,
			"title_id": -1,
			"stipulation": "1v1",
			"ring_type": GameCatalog.RING_TYPES[0],
			"arena": GameCatalog.ARENAS[2],
			"modality": GameCatalog.MODALITIES[0],
			"booked_winner_id": -1,
			"is_main_event": false,
		})

	if not matches.is_empty():
		var last_idx: int = matches.size() - 1
		matches[last_idx]["is_main_event"] = true
		if int(matches[last_idx]["title_id"]) <= 0 and world_title_id > 0:
			matches[last_idx]["title_id"] = world_title_id

	return matches


static func simulate_ai_companies_week(db: Node, week: int, rng: RandomNumberGenerator = null) -> Array:
	if db == null or not db.is_open():
		return []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var events: Array = []
	var ai_comps: Array = db.query("SELECT * FROM companies WHERE is_player = 0 ORDER BY id ASC;")
	for c in ai_comps:
		var c_id: int = int(c["id"])
		var brands: Array = db.query("SELECT * FROM brands WHERE company_id = ? AND is_developmental = 0 LIMIT 1;", [c_id])
		if brands.is_empty():
			continue
		var brand: Dictionary = brands[0]
		var b_id: int = int(brand["id"])
		var card: Array = generate_auto_card(db, b_id, maxi(int(c["budget"]), 2000))
		if not card.is_empty():
			var roster: Array = BrandManager.get_company_wrestlers(db, c_id)
			var w_map := {}
			for w in roster:
				w_map[int(w["id"])] = w
			var sales: Dictionary = EconomyManager.calculate_ticket_sales(c, card, w_map)
			var payroll: int = 0
			for m in card:
				var wa: Dictionary = w_map.get(int(m["wrestler_a_id"]), {})
				var wb: Dictionary = w_map.get(int(m["wrestler_b_id"]), {})
				payroll += _appearance_cost(wa) + _appearance_cost(wb)
				var res: Dictionary = MatchSimulator.simulate_match(wa, wb, {"is_main_event": m["is_main_event"]}, rng)
				MatchSimulator.apply_match_progression(db, res, {}, 0.0, week, c_id)
			var net: int = int(sales["revenue"]) - payroll
			db.update_row("companies", c_id, {"budget": maxi(500, int(c["budget"]) + net)})
			db.insert_row("shows_history", {
				"brand_id": b_id,
				"date_week": week,
				"tickets_sold": int(sales["tickets_sold"]),
				"ticket_revenue": int(sales["revenue"]),
				"payroll_cost": payroll,
				"rating": rng.randi_range(45, 82),
				"events_log_json": "[]",
			})

		if rng.randf() < 0.08 and int(c["budget"]) > 3500:
			var free_agents: Array = db.query(
				"SELECT w.id, w.gimmick_name FROM wrestlers w "
				+ "LEFT JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
				+ "WHERE wb.brand_id IS NULL AND w.status NOT IN ('RETIRED', 'TRYOUT') LIMIT 1;"
			)
			if not free_agents.is_empty():
				var fa: Dictionary = free_agents[0]
				EconomyManager.sign_or_poach_wrestler(db, c_id, b_id, int(fa["id"]), rng)
				events.append("Mercado IA: %s fichó a %s." % [str(c["name"]), str(fa["gimmick_name"])])

	return events


static func advance_full_week(db: Node, player_company_id: int, player_brand_id: int, custom_card: Array = [], rng: RandomNumberGenerator = null) -> Dictionary:
	if db == null or not db.is_open():
		return {"ok": false, "reason": "Base de datos cerrada."}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var current_week: int = int(db.get_db_meta("current_week", "1"))
	var company: Dictionary = db.get_by_id("companies", player_company_id)
	if company.is_empty():
		return {"ok": false, "reason": "Empresa del jugador no encontrada."}

	var card: Array = custom_card.duplicate(true)
	if card.is_empty():
		card = generate_auto_card(db, player_brand_id, int(company["budget"]))

	var booked_ids: Array = []
	for m in card:
		booked_ids.append(int(m["wrestler_a_id"]))
		booked_ids.append(int(m["wrestler_b_id"]))

	var pay_check: Dictionary = EconomyManager.can_afford_payroll(db, player_company_id, booked_ids)
	if not bool(pay_check["ok"]) and not card.is_empty():
		return {
			"ok": false,
			"reason": "Presupuesto insuficiente ($%d) para convocar esta cartelera ($%d requeridos)." % [
				int(pay_check["budget"]), int(pay_check["total_cost"])
			],
		}

	var roster: Array = BrandManager.get_company_wrestlers(db, player_company_id)
	var w_map := {}
	for w in roster:
		w_map[int(w["id"])] = w

	var ref_skill: float = StaffOffice.get_role_bonus(db, player_company_id, "REFEREE")
	var light_skill: float = StaffOffice.get_role_bonus(db, player_company_id, "LIGHTING")
	var trainer_skill: float = StaffOffice.get_role_bonus(db, player_company_id, "TRAINER")
	var doctor_skill: float = StaffOffice.get_role_bonus(db, player_company_id, "DOCTOR")
	var cleaning_skill: float = StaffOffice.get_role_bonus(db, player_company_id, "CLEANING")

	var match_results: Array = []
	var events_log: Array = []
	var main_event_ids: Array = []
	var title_match_ids: Array = []
	var rating_sum: int = 0

	for i in range(card.size()):
		var m: Dictionary = card[i]
		var w_a: Dictionary = db.get_by_id("wrestlers", int(m["wrestler_a_id"]))
		var w_b: Dictionary = db.get_by_id("wrestlers", int(m["wrestler_b_id"]))
		if w_a.is_empty() or w_b.is_empty():
			continue

		var riv: Dictionary = {}
		if int(m.get("rivalry_id", -1)) > 0:
			riv = db.get_by_id("rivalries", int(m["rivalry_id"]))
		var title: Dictionary = {}
		if int(m.get("title_id", -1)) > 0:
			title = db.get_by_id("titles", int(m["title_id"]))
			title_match_ids.append(int(w_a["id"]))
			title_match_ids.append(int(w_b["id"]))

		var is_me: bool = bool(m.get("is_main_event", i == card.size() - 1))
		if is_me:
			main_event_ids.append(int(w_a["id"]))
			main_event_ids.append(int(w_b["id"]))

		var m_res: Dictionary = MatchSimulator.simulate_match(w_a, w_b, {
			"referee_skill": ref_skill if ref_skill > 0.0 else 8.0,
			"lighting_skill": light_skill if light_skill > 0.0 else 8.0,
			"rivalry": riv,
			"title": title,
			"stipulation": str(m.get("stipulation", "1v1")),
			"ring_type": str(m.get("ring_type", GameCatalog.RING_TYPES[0])),
			"arena": str(m.get("arena", GameCatalog.ARENAS[2])),
			"modality": str(m.get("modality", GameCatalog.MODALITIES[0])),
			"booked_winner_id": int(m.get("booked_winner_id", -1)),
			"is_main_event": is_me,
		}, rng)

		var prog: Dictionary = MatchSimulator.apply_match_progression(db, m_res, title, trainer_skill, current_week, player_company_id)
		m_res["progression"] = prog
		match_results.append(m_res)
		rating_sum += int(m_res["rating"])
		var line := "%s venció a %s (%s, %d/100)" % [
			str(m_res["winner_name"]), str(m_res["loser_name"]), str(m_res.get("stipulation", "1v1")), int(m_res["rating"])
		]
		if prog.get("title_changed", false):
			line += " [¡NUEVO CAMPEÓN!]"
		if prog.get("rivalry_closed", false):
			line += " [¡RIVALIDAD CERRADA EN CELDA!]"
		events_log.append(line)

	var sales: Dictionary = EconomyManager.calculate_ticket_sales(company, card, w_map)
	var payroll_appearance: int = int(pay_check["total_cost"])
	var staff_fixed: Dictionary = EconomyManager.charge_weekly_staff_and_fixed(db, player_company_id)
	var total_payroll: int = payroll_appearance + int(staff_fixed["total"])

	var latest_comp: Dictionary = db.get_by_id("companies", player_company_id)
	var post_show_budget: int = int(latest_comp["budget"]) + int(sales["revenue"]) - payroll_appearance
	var avg_rating: int = int(round(float(rating_sum) / maxf(float(match_results.size()), 1.0)))
	var prestige_delta: int = 1 if avg_rating >= 70 else 0
	db.update_row("companies", player_company_id, {
		"budget": post_show_budget,
		"prestige": clampi(int(latest_comp["prestige"]) + prestige_delta, 1, 100),
	})

	db.insert_row("shows_history", {
		"brand_id": player_brand_id,
		"date_week": current_week,
		"tickets_sold": int(sales["tickets_sold"]),
		"ticket_revenue": int(sales["revenue"]),
		"payroll_cost": total_payroll,
		"rating": avg_rating,
		"events_log_json": JSON.stringify(events_log),
	})

	var week_events: Array = []
	var gym_res: Dictionary = EconomyManager.charge_monthly_gym_rent(db, player_company_id, current_week)
	if gym_res.get("charged", false):
		week_events.append("Renta mensual de gimnasio cobrada: -$%d." % int(gym_res["cost"]))
	week_events.append_array(EconomyManager.advance_lawsuits_week(db, player_company_id, rng))
	week_events.append_array(TryoutManager.advance_tryouts_week(db, player_company_id))
	week_events.append_array(DramaManager.advance_injuries(db, player_company_id, doctor_skill))
	week_events.append_array(DramaManager.advance_rivalries(db, player_company_id, rng))
	week_events.append_array(DramaManager.advance_promises(db, player_company_id, main_event_ids))
	week_events.append_array(RequestManager.evaluate_requests(db, player_company_id, current_week, booked_ids, main_event_ids, title_match_ids))
	week_events.append_array(RequestManager.generate_weekly_requests(db, player_company_id, current_week + 1, rng))
	week_events.append_array(DramaManager.evaluate_locker_room(db, player_company_id, booked_ids, cleaning_skill))
	week_events.append_array(DramaManager.apply_weekly_aging_and_decay(db, current_week, rng))
	week_events.append_array(simulate_ai_companies_week(db, current_week, rng))

	var show_summary := {
		"tickets_sold": int(sales["tickets_sold"]),
		"ticket_revenue": int(sales["revenue"]),
		"fill_rate": float(sales["fill_rate"]),
		"payroll_cost": total_payroll,
		"rating": avg_rating,
	}
	var report: Dictionary = WeeklyAssistant.build_report(db, player_company_id, current_week, show_summary, week_events)

	db.set_db_meta("current_week", str(current_week + 1))
	if not db.active_save_path.is_empty():
		SaveManager.update_save_meta(db, db.active_save_path)

	return {
		"ok": true,
		"week": current_week,
		"show_summary": show_summary,
		"match_results": match_results,
		"events": week_events,
		"assistant_report": report,
	}


static func _appearance_cost(w: Dictionary) -> int:
	if w.is_empty():
		return 0
	if str(w.get("contract_type", "PER_APPEARANCE")) == "PER_APPEARANCE":
		return int(w.get("salary", 0))
	return 0
