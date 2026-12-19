class_name EconomyManager
extends RefCounted
## Motor financiero: pagos por lucha, gimnasio, boletos, robo de talento y juicios.

const VENUE_TIERS := {
	"LOCAL": {"capacity": 400, "ticket_price": 12, "tv_bonus": 0, "label": "Local / Bodega"},
	"PROVINCIAL": {"capacity": 1400, "ticket_price": 22, "tv_bonus": 0, "label": "Arena Regional"},
	"NATIONAL": {"capacity": 6500, "ticket_price": 38, "tv_bonus": 35000, "label": "Coliseo Nacional"},
	"INTERNATIONAL": {"capacity": 18000, "ticket_price": 55, "tv_bonus": 160000, "label": "Estadio Internacional"},
	"WORLD": {"capacity": 48000, "ticket_price": 85, "tv_bonus": 1100000, "label": "Megadomo Mundial"},
}


static func get_gym_purchase_cost(company: Dictionary) -> int:
	var monthly: int = int(company.get("gym_monthly_cost", 1000))
	return maxi(25000, monthly * 36)


static func buy_gym(db: Node, company_id: int) -> Dictionary:
	if db == null or not db.is_open():
		return {"ok": false, "reason": "Base de datos cerrada."}
	var company: Dictionary = db.get_by_id("companies", company_id)
	if company.is_empty():
		return {"ok": false, "reason": "Empresa no encontrada."}
	if str(company.get("gym_status", "RENTED")) == "OWNED":
		return {"ok": false, "reason": "La empresa ya posee gimnasio propio."}
	var cost: int = get_gym_purchase_cost(company)
	var budget: int = int(company.get("budget", 0))
	if budget < cost:
		return {"ok": false, "reason": "Presupuesto insuficiente ($%d requeridos)." % cost}
	var ok: bool = db.update_row("companies", company_id, {
		"budget": budget - cost,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
	})
	return {"ok": ok, "cost": cost, "new_budget": budget - cost}


static func charge_monthly_gym_rent(db: Node, company_id: int, week: int) -> Dictionary:
	if db == null or not db.is_open():
		return {"charged": false, "cost": 0}
	if week <= 0 or week % 4 != 0:
		return {"charged": false, "cost": 0}
	var company: Dictionary = db.get_by_id("companies", company_id)
	if company.is_empty() or str(company.get("gym_status", "RENTED")) != "RENTED":
		return {"charged": false, "cost": 0}
	var cost: int = int(company.get("gym_monthly_cost", 0))
	if cost <= 0:
		return {"charged": false, "cost": 0}
	var new_budget: int = int(company.get("budget", 0)) - cost
	db.update_row("companies", company_id, {"budget": new_budget})
	return {"charged": true, "cost": cost, "new_budget": new_budget}


static func can_afford_payroll(db: Node, company_id: int, wrestler_ids: Array) -> Dictionary:
	if db == null or not db.is_open():
		return {"ok": false, "total_cost": 0, "budget": 0}
	var company: Dictionary = db.get_by_id("companies", company_id)
	if company.is_empty():
		return {"ok": false, "total_cost": 0, "budget": 0}
	var budget: int = int(company.get("budget", 0))
	var seen := {}
	var total_cost: int = 0
	for w_id in wrestler_ids:
		var wid: int = int(w_id)
		if wid <= 0 or seen.has(wid):
			continue
		seen[wid] = true
		var w: Dictionary = db.get_by_id("wrestlers", wid)
		if not w.is_empty() and str(w.get("contract_type", "PER_APPEARANCE")) == "PER_APPEARANCE":
			total_cost += int(w.get("salary", 0))
	return {
		"ok": budget >= total_cost,
		"total_cost": total_cost,
		"budget": budget,
	}


static func charge_weekly_staff_and_fixed(db: Node, company_id: int) -> Dictionary:
	if db == null or not db.is_open():
		return {"staff_cost": 0, "fixed_cost": 0, "total": 0}
	var staff_rows: Array = db.query("SELECT COALESCE(SUM(salary), 0) AS total FROM staff WHERE company_id = ?;", [company_id])
	var staff_cost: int = int(staff_rows[0].get("total", 0)) if not staff_rows.is_empty() else 0

	var fixed_rows: Array = db.query(
		"SELECT COALESCE(SUM(DISTINCT_SAL), 0) AS total FROM ("
		+ "SELECT DISTINCT w.id, w.salary AS DISTINCT_SAL FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? AND w.contract_type = 'FIXED' AND w.status != 'RETIRED'"
		+ ");",
		[company_id]
	)
	var fixed_cost: int = int(fixed_rows[0].get("total", 0)) if not fixed_rows.is_empty() else 0
	var total: int = staff_cost + fixed_cost
	if total > 0:
		var company: Dictionary = db.get_by_id("companies", company_id)
		if not company.is_empty():
			db.update_row("companies", company_id, {"budget": int(company.get("budget", 0)) - total})
	return {"staff_cost": staff_cost, "fixed_cost": fixed_cost, "total": total}


static func get_tier_venue(tier: String) -> Dictionary:
	return VENUE_TIERS.get(tier, VENUE_TIERS["LOCAL"]).duplicate(true)


static func calculate_ticket_sales(company: Dictionary, card_matches: Array, wrestlers_by_id: Dictionary) -> Dictionary:
	var tier: String = str(company.get("tier", "LOCAL"))
	var venue: Dictionary = get_tier_venue(tier)
	var capacity: int = int(venue["capacity"])
	var ticket_price: int = int(venue["ticket_price"])
	var prestige: float = float(company.get("prestige", 15))

	if card_matches.is_empty():
		return {
			"tickets_sold": 0,
			"capacity": capacity,
			"fill_rate": 0.0,
			"ticket_price": ticket_price,
			"revenue": 0,
			"draw_score": 0.0,
		}

	var weighted_sum: float = 0.0
	var total_weight: float = 0.0
	for i in range(card_matches.size()):
		var m: Dictionary = card_matches[i]
		var w_a: Dictionary = wrestlers_by_id.get(int(m.get("wrestler_a_id", 0)), {})
		var w_b: Dictionary = wrestlers_by_id.get(int(m.get("wrestler_b_id", 0)), {})
		var avg_pop: float = (float(w_a.get("popularity", 20)) + float(w_b.get("popularity", 20))) * 0.5
		var is_main: bool = bool(m.get("is_main_event", i == card_matches.size() - 1))
		var has_title: bool = int(m.get("title_id", -1)) > 0
		var weight: float = 2.5 if is_main else 1.0
		if has_title:
			weight += 0.5
		weighted_sum += avg_pop * weight
		total_weight += weight

	var draw_score: float = (weighted_sum / maxf(total_weight, 1.0)) * 0.72 + prestige * 0.28
	var fill_rate: float = clampf(draw_score / 95.0, 0.15, 1.0)
	var tickets_sold: int = int(round(float(capacity) * fill_rate))
	var ticket_revenue: int = tickets_sold * ticket_price
	var tv_bonus: int = int(venue.get("tv_bonus", 0))
	var revenue: int = ticket_revenue + tv_bonus
	return {
		"tickets_sold": tickets_sold,
		"capacity": capacity,
		"fill_rate": fill_rate,
		"ticket_price": ticket_price,
		"ticket_revenue": ticket_revenue,
		"tv_bonus": tv_bonus,
		"revenue": revenue,
		"draw_score": draw_score,
	}


static func estimate_poach_cost(wrestler: Dictionary) -> Dictionary:
	var salary: int = maxi(150, int(wrestler.get("salary", 250)))
	var signing_bonus: int = maxi(1000, salary * 4)
	var new_salary: int = int(round(float(salary) * 1.25))
	var pop: int = int(wrestler.get("popularity", 30))
	var lawsuit_chance: float = clampf(0.25 + float(pop) / 180.0, 0.25, 0.75)
	var settlement_cost: int = maxi(3000, signing_bonus * 2)
	return {
		"signing_bonus": signing_bonus,
		"new_salary": new_salary,
		"lawsuit_chance": lawsuit_chance,
		"settlement_cost": settlement_cost,
	}


static func sign_or_poach_wrestler(db: Node, company_id: int, target_brand_id: int, wrestler_id: int, rng: RandomNumberGenerator = null, offered_bonus: int = -1, offered_salary: int = -1) -> Dictionary:
	if db == null or not db.is_open():
		return {"ok": false, "reason": "Base de datos cerrada."}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var company: Dictionary = db.get_by_id("companies", company_id)
	var wrestler: Dictionary = db.get_by_id("wrestlers", wrestler_id)
	var brand: Dictionary = db.get_by_id("brands", target_brand_id)
	if company.is_empty() or wrestler.is_empty() or brand.is_empty():
		return {"ok": false, "reason": "Datos inválidos de empresa, marca o luchador."}
	if int(brand.get("company_id", 0)) != company_id:
		return {"ok": false, "reason": "La marca destino no pertenece a la empresa."}

	var owners: Array = db.query(
		"SELECT DISTINCT c.id AS company_id, c.name AS company_name FROM wrestler_brands wb "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "INNER JOIN companies c ON c.id = b.company_id "
		+ "WHERE wb.wrestler_id = ?;",
		[wrestler_id]
	)
	var is_poach: bool = false
	var rival_company_name: String = ""
	for o in owners:
		if int(o["company_id"]) == company_id:
			return {"ok": false, "reason": "El luchador ya pertenece a esta empresa."}
		is_poach = true
		rival_company_name = str(o["company_name"])

	var budget: int = int(company.get("budget", 0))
	var bonus_paid: int = 0
	var current_salary: int = maxi(150, int(wrestler.get("salary", 200)))
	var new_salary: int = offered_salary if offered_salary > 0 else current_salary
	var lawsuit_id: int = -1

	if is_poach:
		var est: Dictionary = estimate_poach_cost(wrestler)
		bonus_paid = offered_bonus if offered_bonus >= 0 else int(est["signing_bonus"])
		if offered_salary <= 0:
			new_salary = int(est["new_salary"])

		# Regla de Lealtad: alta lealtad rechaza ofertas salvo aumento muy superior
		var loyalty: int = int(wrestler.get("loyalty", 50))
		if loyalty >= 75 and new_salary < int(round(float(current_salary) * 1.5)):
			return {
				"ok": false,
				"rejected_loyalty": true,
				"reason": "%s rechazó la oferta por alta lealtad (%d/100) hacia %s. Ofrece al menos $%d/lucha." % [
					str(wrestler["gimmick_name"]), loyalty, rival_company_name, int(round(float(current_salary) * 1.5))
				],
			}

	if not db.begin_transaction():
		return {"ok": false, "reason": "No se pudo iniciar transacción."}

	if is_poach:
		var est2: Dictionary = estimate_poach_cost(wrestler)
		if budget < bonus_paid:
			db.rollback()
			return {"ok": false, "reason": "Presupuesto insuficiente para prima de robo ($%d)." % bonus_paid}
		db.update_row("companies", company_id, {"budget": budget - bonus_paid})
		db.execute("DELETE FROM wrestler_brands WHERE wrestler_id = ?;", [wrestler_id])
		db.execute("UPDATE titles SET current_holder_id = NULL WHERE current_holder_id = ?;", [wrestler_id])

		if rng.randf() < float(est2["lawsuit_chance"]):
			var settlement: int = int(est2["settlement_cost"])
			var legal_fee: int = maxi(400, int(round(float(settlement) * 0.08)))
			lawsuit_id = db.insert_row("lawsuits", {
				"company_id": company_id,
				"reason": "Demanda de %s por robo contractual de %s" % [rival_company_name, str(wrestler["gimmick_name"])],
				"settlement_cost": settlement,
				"legal_fees_per_week": legal_fee,
				"status": "OPEN",
			})

	var new_status: String = str(wrestler.get("status", "MIDCARD"))
	if new_status == "TRYOUT":
		new_status = "LOWCARD"

	db.update_row("wrestlers", wrestler_id, {
		"salary": new_salary,
		"status": new_status,
		"wants_change": 0,
	})
	db.execute("INSERT OR IGNORE INTO wrestler_brands (wrestler_id, brand_id) VALUES (?, ?);", [wrestler_id, target_brand_id])

	if not db.commit():
		db.rollback()
		return {"ok": false, "reason": "Error al confirmar fichaje."}

	return {
		"ok": true,
		"is_poach": is_poach,
		"bonus_paid": bonus_paid,
		"new_salary": new_salary,
		"lawsuit_id": lawsuit_id,
	}


static func settle_lawsuit(db: Node, lawsuit_id: int) -> Dictionary:
	if db == null or not db.is_open():
		return {"ok": false, "reason": "Base de datos cerrada."}
	var law: Dictionary = db.get_by_id("lawsuits", lawsuit_id)
	if law.is_empty() or str(law.get("status", "")) != "OPEN":
		return {"ok": false, "reason": "La demanda no está abierta."}
	var company_id: int = int(law["company_id"])
	var company: Dictionary = db.get_by_id("companies", company_id)
	var cost: int = int(law["settlement_cost"])
	var budget: int = int(company.get("budget", 0))
	if budget < cost:
		return {"ok": false, "reason": "Sin presupuesto para indemnización ($%d)." % cost}
	db.update_row("companies", company_id, {"budget": budget - cost})
	db.update_row("lawsuits", lawsuit_id, {"status": "SETTLED"})
	return {"ok": true, "cost": cost, "new_budget": budget - cost}


static func advance_lawsuits_week(db: Node, company_id: int, rng: RandomNumberGenerator = null) -> Array:
	if db == null or not db.is_open():
		return []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var open_laws: Array = db.query("SELECT * FROM lawsuits WHERE company_id = ? AND status = 'OPEN' ORDER BY id ASC;", [company_id])
	var events: Array = []
	for law in open_laws:
		var l_id: int = int(law["id"])
		var fee: int = int(law["legal_fees_per_week"])
		var comp: Dictionary = db.get_by_id("companies", company_id)
		var budget: int = int(comp.get("budget", 0)) - fee
		db.update_row("companies", company_id, {"budget": budget})

		# 25% de probabilidad semanal de fallo judicial (30% ganar, 70% perder)
		if rng.randf() < 0.25:
			if rng.randf() < 0.30:
				db.update_row("lawsuits", l_id, {"status": "WON"})
				events.append("Juicio ganado (%s). Costo legal semanal: $%d." % [str(law["reason"]), fee])
			else:
				var penalty: int = int(law["settlement_cost"])
				budget -= penalty
				db.update_row("companies", company_id, {"budget": budget})
				db.update_row("lawsuits", l_id, {"status": "LOST"})
				events.append("Juicio perdido (%s): pagas $%d + $%d de honorarios." % [str(law["reason"]), penalty, fee])
		else:
			events.append("Juicio en curso (%s): -$%d en gastos legales." % [str(law["reason"]), fee])
	return events
