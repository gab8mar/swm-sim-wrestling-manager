extends SceneTree
## Prueba integral del MVP: simulación continua de 12 semanas sin errores (Fases 1-4).

const DBManagerScript := preload("res://data/db_manager.gd")
const TEST_DB := "e:/SWM/builds/test_mvp_12w.db"

var _failures: int = 0


func _init() -> void:
	_cleanup()
	print("=== INICIO PRUEBA INTEGRAL MVP (12 SEMANAS) ===")

	var db := DBManagerScript.new()
	root.add_child(db)
	_assert(db.open(TEST_DB), "Base de datos de prueba abierta")
	var seed_res: Dictionary = SeedGenerator.seed_universe(db, 2026, false)
	_assert(seed_res.get("ok", false), "Universo base sembrado")

	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	# 1. Empresa del jugador + 2 marcas (N:M) + títulos
	var created: Dictionary = db.create_company_with_brand({
		"name": "Lucha Revolución MVP",
		"country": "México",
		"tier": "NATIONAL",
		"budget": 95000,
		"prestige": 50,
		"gym_status": "RENTED",
		"gym_monthly_cost": 1200,
		"is_player": 1,
	}, "Furia Estelar", "Viernes")
	var comp_id: int = int(created["company_id"])
	var main_brand_id: int = int(created["brand_id"])
	var dev_brand_id: int = BrandManager.create_brand(db, comp_id, "Cantera Revolución", "Martes", true)
	_assert(comp_id > 0 and main_brand_id > 0 and dev_brand_id > 0, "Empresa y 2 marcas creadas")

	# Fichar 6 agentes libres / talento para el elenco inicial
	var market: Array = BrandManager.get_market_wrestlers(db, comp_id)
	var roster_ids: Array[int] = []
	for m in market:
		if bool(m.get("is_free_agent", false)) and roster_ids.size() < 6:
			var s_res: Dictionary = EconomyManager.sign_or_poach_wrestler(db, comp_id, main_brand_id, int(m["id"]), rng)
			if s_res.get("ok", false):
				roster_ids.append(int(m["id"]))
	_assert(roster_ids.size() >= 6, "6 luchadores fichados al elenco inicial")

	# Asignación N:M de 2 luchadores a ambas marcas
	_assert(BrandManager.set_wrestler_brands(db, roster_ids[0], [main_brand_id, dev_brand_id]), "Asignación N:M en 2 marcas")
	_assert(db.get_wrestler_brand_ids(roster_ids[0]).size() == 2, "Verificación N:M (2 marcas activas)")

	# Robo de talento rival costeable para una empresa Nacional ($95,000)
	var rival_target: Dictionary = {}
	for m in market:
		if not bool(m.get("is_free_agent", true)) and int(m.get("salary", 0)) <= 2000 and int(m.get("loyalty", 50)) < 75:
			rival_target = m
			break
	_assert(not rival_target.is_empty(), "Objetivo rival costeable encontrado")
	if not rival_target.is_empty():
		var poach_res: Dictionary = EconomyManager.sign_or_poach_wrestler(db, comp_id, main_brand_id, int(rival_target["id"]), rng)
		_assert(poach_res.get("ok", false), "Robo de talento ejecutado con prima")
		roster_ids.append(int(rival_target["id"]))

	# Prueba determinista de liquidación de demanda
	var law_id: int = db.insert_row("lawsuits", {
		"company_id": comp_id,
		"reason": "Demanda contractual de prueba",
		"settlement_cost": 3000,
		"legal_fees_per_week": 300,
		"status": "OPEN",
	})
	var settle_res: Dictionary = EconomyManager.settle_lawsuit(db, law_id)
	_assert(settle_res.get("ok", false), "Indemnización de demanda liquidada correctamente")

	# Títulos
	var world_title: int = BrandManager.create_title(db, main_brand_id, "Campeonato Mundial Revolución", "WORLD", roster_ids[0])
	var mid_title: int = BrandManager.create_title(db, main_brand_id, "Campeonato Nacional Revolución", "MIDCARD", roster_ids[2])
	_assert(world_title > 0 and mid_title > 0, "Títulos WORLD y MIDCARD creados")

	# 2. Contratar los 6 roles de staff
	var booker_id: int = -1
	for role_dict in StaffOffice.STAFF_ROLES:
		var r_code: String = str(role_dict["code"])
		var s_id: int = StaffOffice.hire_staff(db, comp_id, "Staff " + r_code, r_code, 14, 300)
		_assert(s_id > 0, "Staff rol '%s' contratado" % r_code)
		if r_code == "BOOKER":
			booker_id = s_id

	# 3. Rivalidad delegada al booker y promesa
	var riv_id: int = StaffOffice.create_rivalry(db, main_brand_id, roster_ids[0], roster_ids[1], 6, world_title, booker_id)
	_assert(riv_id > 0, "Rivalidad titular delegada al Booker creada")
	var prom_id: int = DramaManager.create_promise(db, roster_ids[0], "MAIN_EVENT", 6)
	_assert(prom_id > 0, "Promesa MAIN_EVENT creada")

	# 4. Tryout de 4 prospectos, 3 meses (12 semanas)
	var try_res: Dictionary = TryoutManager.start_tryout(db, comp_id, dev_brand_id, 4, 3, rng)
	_assert(try_res.get("ok", false), "Tryout iniciado (4 prospectos, 12 semanas)")

	# 5. Simular 12 semanas consecutivas
	var rent_weeks := 0
	for w in range(1, 13):
		var week_res: Dictionary = AIAndWorld.advance_full_week(db, comp_id, main_brand_id, [], rng)
		_assert(week_res.get("ok", false), "Semana %d simulada sin error" % w)
		var matches: Array = week_res.get("match_results", [])
		_assert(not matches.is_empty(), "Semana %d generó combates (%d)" % [w, matches.size()])
		if not matches.is_empty():
			var pbp: Array = matches[0].get("play_by_play", [])
			_assert(pbp.size() >= 6, "Semana %d play-by-play completo (%d jugadas)" % [w, pbp.size()])
		var rep: Dictionary = week_res.get("assistant_report", {})
		_assert(rep.has("summary_lines") and rep.has("pending_items") and rep.has("alerts"), "Semana %d reporte de asistente completo" % w)
		for ev in week_res.get("events", []):
			if str(ev).contains("Renta mensual de gimnasio"):
				rent_weeks += 1

	_assert(rent_weeks == 3, "Renta mensual cobrada 3 veces en 12 semanas (got %d)" % rent_weeks)

	var history_rows: Array = db.query("SELECT COUNT(*) AS c FROM shows_history WHERE brand_id = ?;", [main_brand_id])
	_assert(int(history_rows[0]["c"]) == 12, "12 registros en shows_history para la marca del jugador")

	# 6. Cierre de tryout tras 12 semanas y decisión de prospectos
	var tryouts_done: Array = db.query("SELECT weeks_remaining FROM tryouts WHERE brand_id = ?;", [dev_brand_id])
	_assert(int(tryouts_done[0]["weeks_remaining"]) == 0, "Tryout alcanzó weeks_remaining == 0 en semana 12")

	var prospects: Array = TryoutManager.get_company_prospects(db, comp_id)
	_assert(prospects.size() == 4, "4 prospectos listos para decisión")
	_assert(TryoutManager.hire_prospect(db, int(prospects[0]["id"]), main_brand_id, "LOWCARD", 200), "Prospecto contratado al elenco")
	_assert(TryoutManager.release_prospect(db, int(prospects[1]["id"])), "Prospecto liberado al mercado")

	# 7. Compra de gimnasio propio
	var buy_res: Dictionary = EconomyManager.buy_gym(db, comp_id)
	_assert(buy_res.get("ok", false), "Compra de gimnasio propio completada")
	var comp_after: Dictionary = db.get_by_id("companies", comp_id)
	_assert(str(comp_after["gym_status"]) == "OWNED", "gym_status actualizado a OWNED")

	# 8. Validación de carga de todas las escenas UI
	for path in [
		"res://ui/Main.tscn",
		"res://ui/CompanyCreator.tscn",
		"res://ui/WrestlerCreator.tscn",
		"res://ui/ManagementView.tscn",
		"res://ui/ShowAndAssistantView.tscn",
	]:
		var packed := ResourceLoader.load(path)
		_assert(packed is PackedScene, "Escena '%s' carga como PackedScene" % path)
		if packed is PackedScene:
			var inst: Node = packed.instantiate()
			_assert(inst != null, "Escena '%s' instancia sin error" % path)
			inst.free()

	db.close()
	_cleanup()

	if _failures == 0:
		print("=== PRUEBA INTEGRAL MVP (12 SEMANAS) EXITOSA ===")
		quit(0)
	else:
		push_error("=== FALLARON %d ASERCIONES EN PRUEBA 12 SEMANAS ===" % _failures)
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [OK] %s" % msg)
	else:
		_failures += 1
		push_error("  [FAIL] %s" % msg)


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_DB):
		DirAccess.remove_absolute(TEST_DB)
