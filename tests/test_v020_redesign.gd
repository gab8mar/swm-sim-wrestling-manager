extends SceneTree
## Pruebas headless v0.2.0: migración v2, SaveManager, ✓/✗, Hell in a Cell, Royal Rumble, Pop=0, Solicitudes sin diálogos, Equipos y Escenas.

const DBManagerScript := preload("res://data/db_manager.gd")
const TEST_DB := "e:/SWM/builds/test_v020.db"
const TEST_SAVES_DIR := "e:/SWM/builds/test_saves"

var _failures: int = 0


func _init() -> void:
	_cleanup()
	print("=== INICIO PRUEBAS REDISEÑO v0.2.0 (SWM) ===")

	var db := DBManagerScript.new()
	root.add_child(db)
	_assert(db.open(TEST_DB), "Abrir DB v2")
	_assert(db.get_db_meta("schema_version") == "2", "schema_version == '2'")
	_assert(SeedGenerator.seed_universe(db, 2026, false).get("ok", false), "Universo sembrado con columnas v2")

	var rng := RandomNumberGenerator.new()
	rng.seed = 777

	# 1. SaveManager (has_saves falso -> crear save -> has_saves true)
	_assert(not SaveManager.has_saves(TEST_SAVES_DIR), "has_saves es falso cuando no hay partidas")
	var save_path := SaveManager.create_new_save(db, 1, "test_slot", TEST_SAVES_DIR)
	_assert(not save_path.is_empty() and FileAccess.file_exists(save_path), "create_new_save crea archivo .db")
	_assert(SaveManager.has_saves(TEST_SAVES_DIR), "has_saves es verdadero tras crear partida")
	_assert(SaveManager.load_save(db, save_path), "load_save carga la partida")

	var comp_id: int = db.active_company_id
	var brands: Array = BrandManager.get_company_brands(db, comp_id)
	var brand_id: int = int(brands[0]["id"])
	var roster: Array = BrandManager.get_company_wrestlers(db, comp_id)
	var w_a: Dictionary = roster[0]
	var w_b: Dictionary = roster[1]

	# 2. Selector ganador (✓/✗) + Hell in a Cell cierra rivalidad
	var riv_id: int = StaffOffice.create_rivalry(db, brand_id, int(w_a["id"]), int(w_b["id"]), 10)
	var riv: Dictionary = db.get_by_id("rivalries", riv_id)
	var hic_res: Dictionary = MatchSimulator.simulate_match(w_a, w_b, {
		"stipulation": "Hell in a Cell",
		"booked_winner_id": int(w_b["id"]),
		"rivalry": riv,
	}, rng)
	_assert(int(hic_res["winner_id"]) == int(w_b["id"]), "Selector ✓/✗ fuerza ganador pactado")
	var hic_prog: Dictionary = MatchSimulator.apply_match_progression(db, hic_res, {}, 0.0, 1, comp_id)
	_assert(bool(hic_prog.get("rivalry_closed", false)), "Hell in a Cell cierra rivalidad definitivamente")
	_assert(int(db.get_by_id("rivalries", riv_id)["is_active"]) == 0, "Rivalidad marcada is_active=0 en SQLite")

	# 3. Royal Rumble otorga oportunidad titular + regla crítica Pop=0
	db.update_row("wrestlers", int(w_b["id"]), {"popularity": 0, "strength": 60})
	var rr_res: Dictionary = MatchSimulator.simulate_match(w_a, db.get_by_id("wrestlers", int(w_b["id"])), {
		"stipulation": "Royal Rumble",
		"booked_winner_id": int(w_a["id"]),
	}, rng)
	var rr_prog: Dictionary = MatchSimulator.apply_match_progression(db, rr_res, {}, 0.0, 2, comp_id)
	_assert(bool(rr_prog.get("rumble_shot_awarded", false)), "Royal Rumble otorga oportunidad titular")
	_assert(int(db.get_by_id("wrestlers", int(w_a["id"]))["has_rumble_shot"]) == 1, "has_rumble_shot == 1 en ganador")
	_assert(bool(rr_prog.get("loser_stat_penalized", false)), "Regla Pop=0 penaliza stats al seguir perdiendo")
	_assert(int(db.get_by_id("wrestlers", int(w_b["id"]))["strength"]) == 59, "Fuerza bajó de 60 a 59 por derrota en Pop=0")

	# 4. Historial de títulos (title_reigns)
	var reigns: Array = TeamManager.get_company_title_history(db, comp_id)
	_assert(not reigns.is_empty(), "Historial de campeonatos (title_reigns) registrado")

	# 5. Solicitudes sin diálogos + Lealtad
	var req_id: int = db.insert_row("requests", {
		"company_id": comp_id,
		"wrestler_id": int(w_a["id"]),
		"type": "BOOK_IN_SHOW",
		"message": "Pide entrar en el show",
		"created_week": 1,
		"deadline_week": 3,
		"status": "OPEN",
	})
	_assert(req_id > 0, "Solicitud abierta creada")
	var loy_before: int = int(db.get_by_id("wrestlers", int(w_a["id"]))["loyalty"])
	RequestManager.evaluate_requests(db, comp_id, 1, [int(w_a["id"])], [], [])
	var req_after: Dictionary = db.get_by_id("requests", req_id)
	var loy_after: int = int(db.get_by_id("wrestlers", int(w_a["id"]))["loyalty"])
	_assert(str(req_after["status"]) == "FULFILLED" and loy_after > loy_before, "Incluir en show cumple solicitud y sube Lealtad")

	# Alta lealtad rechaza oferta baja de competidor
	var loyal_target: Dictionary = roster[2]
	db.update_row("wrestlers", int(loyal_target["id"]), {"loyalty": 90, "salary": 1000})
	var other_comps: Array = db.query("SELECT id FROM companies WHERE id != ? LIMIT 1;", [comp_id])
	var other_c_id: int = int(other_comps[0]["id"])
	var other_b_id: int = int(BrandManager.get_company_brands(db, other_c_id)[0]["id"])
	var poach_fail: Dictionary = EconomyManager.sign_or_poach_wrestler(db, other_c_id, other_b_id, int(loyal_target["id"]), rng, 2000, 1100)
	_assert(not poach_fail.get("ok", true) and bool(poach_fail.get("rejected_loyalty", false)), "Alta lealtad rechaza ofertas inferiores")

	# 6. Equipos y Calendario (máximo 7 combates)
	var team_id: int = TeamManager.create_team(db, comp_id, "Los Reyes del Ring", "HEEL", 80, [int(w_a["id"]), int(w_b["id"])])
	_assert(team_id > 0 and TeamManager.get_company_teams(db, comp_id).size() == 1, "TeamManager crea facción con integrantes")

	var new_show_id: int = BrandManager.create_brand(db, comp_id, "Show Miércoles", "Miércoles", false, "SECONDARY", "#38BDF8", "estrella", 9)
	var new_show: Dictionary = db.get_by_id("brands", new_show_id)
	_assert(int(new_show["match_count"]) == 7, "match_count limitado a máximo 7 combates")

	# 7. Escenas y assets v0.2.0
	for res_path in [
		"res://ui/MainMenu.tscn",
		"res://ui/NewGameSetup.tscn",
		"res://ui/GameDashboard.tscn",
		"res://ui/CreatorHub.tscn",
		"res://ui/swm_theme.tres",
		"res://assets/logo/swm_logo.png",
		"res://assets/rings/ring_1_local.svg",
		"res://assets/rings/ring_4_world.svg",
	]:
		var r := ResourceLoader.load(res_path)
		_assert(r != null, "Recurso '%s' carga correctamente" % res_path)
		if r is PackedScene:
			var inst: Node = r.instantiate()
			_assert(inst != null, "Escena '%s' instancia sin error" % res_path)
			inst.free()

	db.close()
	_cleanup()

	if _failures == 0:
		print("=== TODAS LAS PRUEBAS v0.2.0 PASARON EXITOSAMENTE ===")
		quit(0)
	else:
		push_error("=== FALLARON %d ASERCIONES EN v0.2.0 ===" % _failures)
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
	if DirAccess.dir_exists_absolute(TEST_SAVES_DIR):
		for s in SaveManager.list_saves(TEST_SAVES_DIR):
			SaveManager.delete_save(str(s["save_path"]))
		DirAccess.remove_absolute(TEST_SAVES_DIR)
