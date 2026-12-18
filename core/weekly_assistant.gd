class_name WeeklyAssistant
extends RefCounted
## Asistente semanal proactivo: resume resultados, pendientes y recomendaciones estratégicas.


static func build_report(db: Node, company_id: int, week: int, last_show_summary: Dictionary = {}, events: Array = []) -> Dictionary:
	var summary_lines: Array[String] = []
	var pending_items: Array[String] = []
	var alerts: Array[String] = []

	if db == null or not db.is_open():
		return {"week": week, "summary_lines": summary_lines, "pending_items": pending_items, "alerts": alerts}

	var company: Dictionary = db.get_by_id("companies", company_id)
	if company.is_empty():
		return {"week": week, "summary_lines": summary_lines, "pending_items": pending_items, "alerts": alerts}

	if not last_show_summary.is_empty():
		summary_lines.append("Show Semanal #%d: %d boletos vendidos ($%d) | Nómina: $%d | Rating: %d/100." % [
			week,
			int(last_show_summary.get("tickets_sold", 0)),
			int(last_show_summary.get("ticket_revenue", 0)),
			int(last_show_summary.get("payroll_cost", 0)),
			int(last_show_summary.get("rating", 0)),
		])
	for ev in events:
		summary_lines.append("• " + str(ev))

	# 1. Alerta: campeón midcard listo para Main Event / Título Mundial
	var mid_champs: Array = db.query(
		"SELECT w.*, t.name AS title_name FROM titles t "
		+ "INNER JOIN brands b ON b.id = t.brand_id "
		+ "INNER JOIN wrestlers w ON w.id = t.current_holder_id "
		+ "WHERE b.company_id = ? AND t.tier = 'MIDCARD' AND w.popularity >= 52;",
		[company_id]
	)
	for mc in mid_champs:
		if str(mc["status"]) != "MAIN_EVENT":
			alerts.append("Ascenso recomendado: %s (campeón de '%s', Pop %d) está listo para subir a Main Event y retar por el Título Mundial." % [
				str(mc["gimmick_name"]), str(mc["title_name"]), int(mc["popularity"])
			])

	# 2. Alerta: baja venta de boletos -> sugerir fichaje + rivalidad
	var fill_rate: float = float(last_show_summary.get("fill_rate", 1.0))
	if not last_show_summary.is_empty() and fill_rate < 0.45:
		var market: Array = BrandManager.get_market_wrestlers(db, company_id)
		var roster: Array = BrandManager.get_company_wrestlers(db, company_id)
		var star_name: String = str(market[0]["gimmick_name"]) if not market.is_empty() else "una figura del mercado"
		var anchor_name: String = str(roster[0]["gimmick_name"]) if not roster.is_empty() else "tu estelarista"
		alerts.append("Ventas bajas (%d%% de aforo): considera fichar a %s y programar una rivalidad directa frente a %s." % [
			int(round(fill_rate * 100.0)), star_name, anchor_name
		])

	# 3. Alerta: descontentos / moral baja
	var unhappy: Array = db.query(
		"SELECT DISTINCT w.gimmick_name, w.happiness, w.status FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? AND w.happiness < 50 AND w.status != 'RETIRED';",
		[company_id]
	)
	for u in unhappy:
		alerts.append("Descontento en vestuario: %s tiene moral %d/100 (revisa sus apariciones o promesas pendientes)." % [
			str(u["gimmick_name"]), int(u["happiness"])
		])

	# Pendientes accionables
	var open_reqs: int = RequestManager.count_open_requests(db, company_id)
	if open_reqs > 0:
		pending_items.append("Solicitudes del vestuario pendientes: %d (respóndelas desde la cartelera sin diálogos)." % open_reqs)

	var open_laws: Array = db.query("SELECT COUNT(*) AS c FROM lawsuits WHERE company_id = ? AND status = 'OPEN';", [company_id])
	if not open_laws.is_empty() and int(open_laws[0]["c"]) > 0:
		pending_items.append("Demandas abiertas: %d (puedes pagar indemnización en Gestión > Finanzas)." % int(open_laws[0]["c"]))

	var finished_tryouts: Array = db.query(
		"SELECT COUNT(*) AS c FROM tryouts t INNER JOIN brands b ON b.id = t.brand_id "
		+ "WHERE b.company_id = ? AND t.weeks_remaining = 0;",
		[company_id]
	)
	if not finished_tryouts.is_empty() and int(finished_tryouts[0]["c"]) > 0:
		pending_items.append("Tryouts finalizados listos para contratar o liberar prospectos.")

	var injured_cnt: Array = db.query(
		"SELECT COUNT(DISTINCT w.id) AS c FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? AND w.status = 'INJURED';",
		[company_id]
	)
	if not injured_cnt.is_empty() and int(injured_cnt[0]["c"]) > 0:
		pending_items.append("Luchadores lesionados actualmente: %d." % int(injured_cnt[0]["c"]))

	var pending_prom: Array = db.query(
		"SELECT COUNT(DISTINCT p.id) AS c FROM promises p "
		+ "INNER JOIN wrestlers w ON w.id = p.wrestler_id "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? AND p.status = 'PENDING' AND p.deadline_weeks <= 3;",
		[company_id]
	)
	if not pending_prom.is_empty() and int(pending_prom[0]["c"]) > 0:
		pending_items.append("Promesas próximas a vencer (<= 3 semanas): %d." % int(pending_prom[0]["c"]))

	if int(company.get("budget", 0)) < 3000:
		pending_items.append("Presupuesto crítico ($%d): controla tu nómina por lucha." % int(company.get("budget", 0)))

	if pending_items.is_empty():
		pending_items.append("Sin urgencias críticas esta semana.")

	return {
		"week": week,
		"summary_lines": summary_lines,
		"pending_items": pending_items,
		"alerts": alerts,
	}
