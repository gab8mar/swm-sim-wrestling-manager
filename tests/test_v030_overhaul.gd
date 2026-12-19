extends SceneTree
## Pruebas headless v0.3.0: Universo 1★-5★, Salarios por tier, PaperDoll 14 capas, UI SvR 2011 y Fix PC.

const DBManagerScript := preload("res://data/db_manager.gd")
const TEST_DB := "e:/SWM/builds/test_v030.db"

var _failures: int = 0


func _initialize() -> void:
	_cleanup()
	print("=== INICIO PRUEBAS OVERHAUL v0.3.0 (SWM) ===")

	var db := DBManagerScript.new()
	db.name = "DBManager"
	root.add_child(db)
	_assert(db.open(TEST_DB), "DB SQLite v3 abierta")
	_assert(SeedGenerator.seed_universe(db, 2026, false).get("ok", false), "Universo v3 sembrado")

	_test_universe_tiers_and_salaries(db)
	_test_paper_doll_v3()
	_test_new_game_setup_population(db)
	_test_svr_scenes()

	db.close()
	_cleanup()

	if _failures == 0:
		print("=== TODAS LAS PRUEBAS v0.3.0 PASARON EXITOSAMENTE ===")
		quit(0)
	else:
		push_error("=== FALLARON %d ASERCIONES EN v0.3.0 ===" % _failures)
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [OK] %s" % msg)
	else:
		_failures += 1
		push_error("  [FAIL] %s" % msg)


func _test_universe_tiers_and_salaries(db: Node) -> void:
	print("[1/4] Verificando 10 empresas, Europa <= 3★, rosters y salarios estrictos...")
	var comps: Array = db.get_all("companies", "id ASC")
	_assert(comps.size() == 10, "10 empresas en el universo (got %d)" % comps.size())

	var salary_ranges := {
		"LOCAL": [50, 250],
		"PROVINCIAL": [300, 900],
		"NATIONAL": [1200, 4500],
		"INTERNATIONAL": [5000, 18000],
		"WORLD": [20000, 125000],
	}
	var roster_ranges := {
		"LOCAL": [10, 14],
		"PROVINCIAL": [16, 22],
		"NATIONAL": [26, 34],
		"INTERNATIONAL": [38, 48],
		"WORLD": [60, 72],
	}

	var max_1star_sal: int = 0
	var min_5star_sal: int = 9999999

	for c in comps:
		var cid: int = int(c["id"])
		var tier: String = str(c["tier"])
		var country: String = str(c["country"])
		if country == "Europa":
			_assert(tier in ["LOCAL", "PROVINCIAL", "NATIONAL"], "Europa máximo 3★ (%s: %s)" % [str(c["name"]), tier])

		var roster: Array = BrandManager.get_company_wrestlers(db, cid)
		var r_bounds: Array = roster_ranges[tier]
		_assert(roster.size() >= int(r_bounds[0]) and roster.size() <= int(r_bounds[1]),
			"%s (%s) tiene %d luchadores (esperado %d-%d)" % [str(c["name"]), tier, roster.size(), int(r_bounds[0]), int(r_bounds[1])])

		var s_bounds: Array = salary_ranges[tier]
		for w in roster:
			var sal: int = int(w["salary"])
			if sal < int(s_bounds[0]) or sal > int(s_bounds[1]):
				_assert(false, "Salario fuera de rango en %s (%s): $%d" % [str(w["gimmick_name"]), tier, sal])
			if tier == "LOCAL":
				max_1star_sal = maxi(max_1star_sal, sal)
			elif tier == "WORLD":
				min_5star_sal = mini(min_5star_sal, sal)

		if tier == "WORLD":
			var brands: Array = BrandManager.get_company_brands(db, cid)
			_assert(brands.size() == 3, "Empresa 5★ tiene 3 shows (got %d)" % brands.size())
			for b in brands:
				var bw: Array = BrandManager.get_brand_wrestlers(db, int(b["id"]))
				_assert(bw.size() >= 15, "Show '%s' de 5★ tiene >= 15 luchadores (got %d)" % [str(b["name"]), bw.size()])

	_assert(max_1star_sal < min_5star_sal, "Salarios 1★ (máx $%d) estrictamente menores a 5★ (mín $%d)" % [max_1star_sal, min_5star_sal])


func _test_paper_doll_v3() -> void:
	print("[2/4] Verificando PaperDollView v3 (4 contexturas, 6 máscaras, barbas, pintura facial, atuendos por tier)...")
	var doll := PaperDollView.new()
	for body_t in GameCatalog.BODY_OPTIONS:
		var app := GameCatalog.default_appearance()
		app["body"] = body_t
		app["beard"] = "full_beard"
		app["facepaint"] = "skull"
		app["outfit"] = "star_pauldrons"
		app["has_mask"] = false
		doll.set_appearance(app)
		_assert(doll.get_node("Layer_skin").texture != null, "Contextura '%s' carga textura skin" % body_t)
		_assert(doll.get_node("Layer_beard").visible == true, "Barba visible sin máscara")
		_assert(doll.get_node("Layer_facepaint").visible == true, "Pintura facial visible sin máscara")
		_assert(doll.get_node("Layer_outfit_accent").texture != null, "Atuendo estrella carga capa accent")

	for mask_t in GameCatalog.MASK_OPTIONS:
		var m_app := GameCatalog.default_appearance()
		m_app["has_mask"] = true
		m_app["mask"] = mask_t
		doll.set_appearance(m_app)
		_assert(doll.get_node("Layer_mask").visible == true and doll.get_node("Layer_mask_accent").texture != null,
			"Máscara '%s' y su acento cargan correctamente" % mask_t)
		_assert(doll.get_node("Layer_hair").visible == false and doll.get_node("Layer_beard").visible == false,
			"Máscara '%s' oculta cabello y barba" % mask_t)
	doll.free()


func _test_new_game_setup_population(db: Node) -> void:
	print("[3/4] Verificando que NewGameSetup puebla las listas de empresas y luchadores en PC...")
	var packed: PackedScene = ResourceLoader.load("res://ui/NewGameSetup.tscn") as PackedScene
	_assert(packed != null, "NewGameSetup.tscn carga como PackedScene")
	var inst: Control = packed.instantiate() as Control
	# Evitar que SaveManager reabra user://swm_master.db sobre nuestro TEST_DB: poblar manualmente llamando _load_companies si existe
	root.add_child(inst)
	await process_frame
	_assert(inst._companies_list != null and inst._companies_list.item_count == 10, "NewGameSetup muestra 10 empresas en PC (got %d)" % (inst._companies_list.item_count if inst._companies_list != null else -1))
	inst._companies_list.select(9)
	inst._on_company_selected(9)
	_assert(inst._roster_list != null and inst._roster_list.item_count >= 60, "Al seleccionar empresa 5★, NewGameSetup muestra 60+ luchadores (got %d)" % (inst._roster_list.item_count if inst._roster_list != null else -1))
	inst.free()
	# Reabrir TEST_DB para limpieza limpia
	db.open(TEST_DB)


func _test_svr_scenes() -> void:
	print("[4/4] Verificando escenas estilo SvR 2011...")
	for path in [
		"res://ui/MainMenu.tscn",
		"res://ui/CreatorHub.tscn",
		"res://ui/WrestlerCreator.tscn",
		"res://ui/GameDashboard.tscn",
	]:
		var p := ResourceLoader.load(path)
		_assert(p is PackedScene, "Escena '%s' carga" % path)
		if p is PackedScene:
			var n: Node = p.instantiate()
			_assert(n != null, "Escena '%s' instancia sin error" % path)
			n.free()


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_DB):
		DirAccess.remove_absolute(TEST_DB)
