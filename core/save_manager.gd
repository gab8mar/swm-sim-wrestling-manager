class_name SaveManager
extends RefCounted
## Gestor de partidas guardadas independientes de la base maestra del universo.

const MASTER_DB := "user://swm_master.db"
const SAVES_DIR := "user://saves/"
const UNIVERSE_VERSION := "3"


static func ensure_master_ready(db: Node) -> bool:
	if db == null:
		return false
	if not db.is_open() or db.get_db_path() != ProjectSettings.globalize_path(MASTER_DB):
		if not db.open(MASTER_DB):
			return false
	var cur_ver: String = str(db.get_db_meta("universe_version", ""))
	if db.count("companies") == 0 or cur_ver != UNIVERSE_VERSION:
		var res: Dictionary = SeedGenerator.seed_universe(db, 2026, true)
		if bool(res.get("ok", false)):
			db.set_db_meta("universe_version", UNIVERSE_VERSION)
			return true
		return false
	return true


static func list_saves(saves_dir_override: String = "") -> Array:
	var dir_path := _resolve_saves_dir(saves_dir_override)
	if not DirAccess.dir_exists_absolute(dir_path):
		return []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return []

	var saves: Array = []
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".db"):
			var full_db := dir_path.path_join(fname)
			var meta_path := full_db.get_basename() + ".meta.json"
			var meta := _read_meta(meta_path)
			meta["save_path"] = full_db
			meta["file_name"] = fname
			if not meta.has("company_name"):
				meta["company_name"] = fname.get_basename()
			saves.append(meta)
		fname = dir.get_next()
	dir.list_dir_end()

	saves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("updated_at", 0)) > int(b.get("updated_at", 0))
	)
	return saves


static func has_saves(saves_dir_override: String = "") -> bool:
	return not list_saves(saves_dir_override).is_empty()


static func create_new_save(db: Node, company_id: int, slot_label: String = "", saves_dir_override: String = "") -> String:
	if db == null or not db.is_open():
		return ""
	var source_path: String = str(db.get_db_path())
	var dir_path := _resolve_saves_dir(saves_dir_override)
	DirAccess.make_dir_recursive_absolute(dir_path)

	var safe_tag := slot_label.strip_edges().to_lower().replace(" ", "_")
	if safe_tag.is_empty():
		safe_tag = "partida"
	var stamp := "%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_msec() % 1000]
	var save_path := dir_path.path_join("%s_%s.db" % [safe_tag, stamp])

	# Cerrar temporalmente para asegurar copia limpia del archivo SQLite
	db.close()
	var copy_err := DirAccess.copy_absolute(source_path, save_path)
	if copy_err != OK:
		db.open(source_path)
		push_error("SaveManager: fallo al copiar DB a '%s' (err=%d)" % [save_path, copy_err])
		return ""

	if not db.open(save_path):
		return ""

	BrandManager.set_player_company(db, company_id)
	db.active_save_path = save_path
	db.active_company_id = company_id
	update_save_meta(db, save_path)
	return save_path


static func load_save(db: Node, save_path: String) -> bool:
	if db == null or save_path.is_empty() or not FileAccess.file_exists(save_path):
		return false
	if not db.open(save_path):
		return false
	var player_comp: Dictionary = BrandManager.get_player_company(db)
	db.active_save_path = save_path
	db.active_company_id = int(player_comp.get("id", -1))
	update_save_meta(db, save_path)
	return db.active_company_id > 0


static func update_save_meta(db: Node, save_path: String) -> void:
	if db == null or not db.is_open() or save_path.is_empty():
		return
	var comp: Dictionary = BrandManager.get_player_company(db)
	var week: int = int(db.get_db_meta("current_week", "1"))
	var payload := {
		"save_path": save_path,
		"company_id": int(comp.get("id", -1)),
		"company_name": str(comp.get("name", "Sin Empresa")),
		"country": str(comp.get("country", "")),
		"tier": str(comp.get("tier", "LOCAL")),
		"budget": int(comp.get("budget", 0)),
		"week": week,
		"updated_at": int(Time.get_unix_time_from_system()),
	}
	var meta_path := save_path.get_basename() + ".meta.json"
	var f := FileAccess.open(meta_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


static func delete_save(save_path: String) -> bool:
	if save_path.is_empty():
		return false
	var ok := true
	if FileAccess.file_exists(save_path):
		ok = DirAccess.remove_absolute(save_path) == OK
	var meta_path := save_path.get_basename() + ".meta.json"
	if FileAccess.file_exists(meta_path):
		DirAccess.remove_absolute(meta_path)
	return ok


static func _read_meta(meta_path: String) -> Dictionary:
	if not FileAccess.file_exists(meta_path):
		return {}
	var f := FileAccess.open(meta_path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _resolve_saves_dir(saves_dir_override: String) -> String:
	if not saves_dir_override.is_empty():
		return saves_dir_override
	return ProjectSettings.globalize_path(SAVES_DIR)
