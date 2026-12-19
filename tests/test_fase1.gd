extends SceneTree
## Pruebas headless de Fase 1: SQLite real, semillas, N:M, JSON round-trip, Paper-Doll y escenas UI.

const DBManagerScript := preload("res://data/db_manager.gd")

const TEST_DB := "e:/SWM/builds/test_fase1.db"
const TEST_DB_IMPORT := "e:/SWM/builds/test_fase1_import.db"
const TEST_JSON := "e:/SWM/builds/test_export.json"

var _failures: int = 0


func _init() -> void:
	_cleanup()
	print("=== INICIO PRUEBAS FASE 1 (SWM) ===")

	var db := DBManagerScript.new()
	root.add_child(db)

	_test_sqlite_schema(db)
	_test_seed_universe(db)
	_test_creators_and_nm(db)
	_test_json_roundtrip(db)
	_test_paper_doll()
	_test_ui_scenes()

	db.close()
	_cleanup()

	if _failures == 0:
		print("=== TODAS LAS PRUEBAS FASE 1 PASARON EXITOSAMENTE ===")
		quit(0)
	else:
		push_error("=== FALLARON %d ASERCIONES EN FASE 1 ===" % _failures)
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [OK] %s" % msg)
	else:
		_failures += 1
		push_error("  [FAIL] %s" % msg)


func _test_sqlite_schema(db: Node) -> void:
	print("[1/6] Probando carga real de godot-sqlite y esquema...")
	_assert(ClassDB.class_exists("SQLite"), "Clase nativa SQLite disponible en ClassDB")
	_assert(db.open(TEST_DB), "Abrir DB SQLite y aplicar schema.sql")

	var expected_tables := [
		"schema_meta", "companies", "brands", "titles", "wrestlers",
		"wrestler_brands", "staff", "rivalries", "promises", "tryouts",
		"lawsuits", "shows_history"
	]
	var rows: Array = db.query("SELECT name FROM sqlite_master WHERE type='table';")
	var found := {}
	for r in rows:
		found[str(r["name"])] = true
	for t in expected_tables:
		_assert(found.has(t), "Tabla '%s' existe en SQLite" % t)
	_assert(int(db.get_db_meta("schema_version")) >= 1, "schema_version >= 1")


func _test_seed_universe(db: Node) -> void:
	print("[2/6] Probando SeedGenerator (4 territorios, 5 tiers, idempotencia)...")
	var res: Dictionary = SeedGenerator.seed_universe(db, 2026, false)
	_assert(res.get("ok", false), "seed_universe completado")
	_assert(db.count("companies") == 10, "10 empresas IA sembradas (got %d)" % db.count("companies"))
	_assert(db.count("brands") >= 14, "Marcas principales, secundarias y filiales sembradas (got %d)" % db.count("brands"))
	_assert(db.count("titles") >= 25, "Títulos sembrados (got %d)" % db.count("titles"))
	_assert(db.count("wrestlers") >= 300, ">= 300 luchadores sembrados (got %d)" % db.count("wrestlers"))

	var countries: Array = db.query("SELECT DISTINCT country FROM companies;")
	_assert(countries.size() >= 4, ">= 4 territorios cubiertos en empresas")

	var tiers: Array = db.query("SELECT DISTINCT tier FROM companies;")
	_assert(tiers.size() == 5, "5 tiers cubiertos en empresas")

	var retired: Array = db.query("SELECT COUNT(*) AS c FROM wrestlers WHERE status = 'RETIRED';")
	_assert(int(retired[0]["c"]) >= 4, "Leyendas retiradas presentes para futuros regens")

	var free_agents: Array = db.query(
		"SELECT COUNT(*) AS c FROM wrestlers w LEFT JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "WHERE wb.brand_id IS NULL AND w.status != 'RETIRED';"
	)
	_assert(int(free_agents[0]["c"]) >= 8, "Agentes libres presentes")

	# Idempotencia
	var res_again: Dictionary = SeedGenerator.seed_universe(db, 2026, false)
	_assert(res_again.get("skipped", false) == true, "seed_universe es idempotente sin force=true")
	_assert(db.count("companies") == 10, "Conteo de empresas sin duplicar tras segunda llamada")


func _test_creators_and_nm(db: Node) -> void:
	print("[3/6] Probando creación de empresa, luchador y asignación N:M...")
	var created: Dictionary = db.create_company_with_brand({
		"name": "Promotora Prueba MX",
		"country": "México",
		"tier": "LOCAL",
		"budget": 20000,
		"prestige": 18,
		"gym_status": "RENTED",
		"gym_monthly_cost": 1000,
		"is_player": 1,
	}, "Furia Nocturna", "Viernes")
	_assert(created.has("company_id") and int(created["company_id"]) > 0, "Empresa creada con ID válido")
	_assert(created.has("brand_id") and int(created["brand_id"]) > 0, "Marca inicial creada con ID válido")

	var second_brand: int = db.insert_row("brands", {
		"company_id": int(created["company_id"]),
		"name": "Cantera Sur",
		"show_day": "Martes",
		"is_developmental": 1,
	})
	_assert(second_brand > 0, "Segunda marca creada para prueba N:M")

	var w_id: int = db.create_wrestler({
		"real_name": "Mateo Prueba",
		"gimmick_name": "El Fénix Test",
		"country": "México",
		"age": 23,
		"retirement_age": 42,
		"role": "BABYFACE",
		"status": "MAIN_EVENT",
		"is_regen": 0,
		"regen_of_id": null,
		"contract_type": "PER_APPEARANCE",
		"salary": 400,
		"happiness": 85,
		"popularity": 55,
		"momentum": 60,
		"strength": 62,
		"speed": 84,
		"charisma": 70,
		"in_ring": 78,
		"weight": 82,
		"fighting_style": "High-Flyer",
		"signature_move": "Tope Suicida",
		"finisher_move": "Vuelo del Fénix",
		"appearance_json": JSON.stringify(GameCatalog.default_appearance()),
		"injury_weeks": 0,
	}, [int(created["brand_id"]), second_brand])
	_assert(w_id > 0, "Luchador creado con ID válido")

	var assigned: Array = db.get_wrestler_brand_ids(w_id)
	_assert(assigned.size() == 2, "Luchador asignado a 2 marcas (N:M)")


func _test_json_roundtrip(db: Node) -> void:
	print("[4/6] Probando serialización JSON round-trip...")
	var orig_companies: int = db.count("companies")
	var orig_wrestlers: int = db.count("wrestlers")
	var orig_wb: int = db.count("wrestler_brands")

	_assert(JsonSerializer.export_universe(db, TEST_JSON), "export_universe escribe archivo JSON")

	var db2 := DBManagerScript.new()
	root.add_child(db2)
	_assert(db2.open(TEST_DB_IMPORT), "Abrir segunda DB para importación")
	_assert(JsonSerializer.import_universe(db2, TEST_JSON), "import_universe restaura universo sin violar FKs")
	_assert(db2.count("companies") == orig_companies, "Conteo de companies coincide tras import")
	_assert(db2.count("wrestlers") == orig_wrestlers, "Conteo de wrestlers coincide tras import")
	_assert(db2.count("wrestler_brands") == orig_wb, "Conteo de wrestler_brands coincide tras import")

	var w_export := JsonSerializer.export_wrestler(db2, 1)
	_assert(not w_export.is_empty() and w_export.has("appearance"), "export_wrestler genera diccionario válido")
	db2.close()
	db2.queue_free()


func _test_paper_doll() -> void:
	print("[5/6] Probando PaperDollView (10 capas y toggle de máscara)...")
	var doll := PaperDollView.new()
	var app := GameCatalog.default_appearance()
	app["hair"] = "short"
	app["has_mask"] = false
	doll.set_appearance(app)

	var hair_tr: TextureRect = doll.get_node("Layer_hair")
	var mask_tr: TextureRect = doll.get_node("Layer_mask")
	var skin_tr: TextureRect = doll.get_node("Layer_skin")
	_assert(skin_tr.texture != null, "Textura de capa skin cargada")
	_assert(hair_tr.visible == true and mask_tr.visible == false, "Sin máscara: cabello visible, máscara oculta")

	doll.set_mask_enabled(true)
	_assert(hair_tr.visible == false and mask_tr.visible == true, "Con máscara: cabello oculto, máscara visible")
	_assert(mask_tr.texture != null, "Textura de máscara cargada")

	doll.set_state("hurt")
	_assert(doll.get_node("HurtOverlay").visible == true, "Estado hurt activa HurtOverlay")
	doll.free()


func _test_ui_scenes() -> void:
	print("[6/6] Probando carga de escenas UI (.tscn)...")
	for path in ["res://ui/Main.tscn", "res://ui/CompanyCreator.tscn", "res://ui/WrestlerCreator.tscn"]:
		var packed := ResourceLoader.load(path)
		_assert(packed is PackedScene, "Escena '%s' carga como PackedScene" % path)
		if packed is PackedScene:
			var inst: Node = packed.instantiate()
			_assert(inst != null, "Escena '%s' instancia correctamente" % path)
			inst.free()


func _cleanup() -> void:
	for p in [TEST_DB, TEST_DB_IMPORT, TEST_JSON]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
