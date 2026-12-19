extends Node
## Gestor central de base de datos SQLite usando el plugin nativo godot-sqlite (v2).

const SCHEMA_PATH := "res://data/schema.sql"
const DEFAULT_DB_USER_PATH := "user://swm_master.db"

var active_save_path: String = ""
var active_company_id: int = -1

var _db = null
var _db_path: String = ""
var _is_open: bool = false
var _in_transaction: bool = false
var _last_error: String = "Base de datos no inicializada"


func _exit_tree() -> void:
	close()


func open(db_path: String = "") -> bool:
	close()
	var resolved_path := db_path
	if resolved_path.is_empty():
		resolved_path = ProjectSettings.globalize_path(DEFAULT_DB_USER_PATH)
	elif resolved_path.begins_with("user://") or resolved_path.begins_with("res://"):
		resolved_path = ProjectSettings.globalize_path(resolved_path)

	var parent_dir := resolved_path.get_base_dir()
	if not parent_dir.is_empty():
		var dir_err := DirAccess.make_dir_recursive_absolute(parent_dir)
		if dir_err != OK and not DirAccess.dir_exists_absolute(parent_dir):
			push_error("DBManager: no se pudo crear el directorio '%s' (err=%d)" % [parent_dir, dir_err])
			return false

	if not ClassDB.class_exists("SQLite"):
		_last_error = "No se pudo cargar la librería SQLite (libgdsqlite). Asegúrate de descomprimir el archivo .zip completo de Windows."
		push_error("DBManager: " + _last_error)
		return false

	_db = ClassDB.instantiate("SQLite")
	_db.path = resolved_path
	_db.foreign_keys = true
	_db.verbosity_level = 0 # SQLite.QUIET

	if not _db.open_db():
		_last_error = "Error al abrir '%s': %s" % [resolved_path, _db.error_message]
		push_error("DBManager: " + _last_error)
		_db = null
		_is_open = false
		return false

	_last_error = ""

	_db_path = resolved_path
	_is_open = true
	_db.query("PRAGMA foreign_keys = ON;")

	if not apply_migrations():
		close()
		return false
	return true


func close() -> void:
	if _db != null and _is_open:
		_db.close_db()
	_db = null
	_is_open = false
	_in_transaction = false


func is_open() -> bool:
	return _is_open and _db != null


func get_db_path() -> String:
	return _db_path


func get_last_error() -> String:
	if _db == null:
		return _last_error
	return _db.error_message


func apply_migrations() -> bool:
	if not is_open():
		return false
	var file := FileAccess.open(SCHEMA_PATH, FileAccess.READ)
	if file == null:
		_last_error = "No se pudo leer '%s'" % SCHEMA_PATH
		push_error("DBManager: " + _last_error)
		return false
	var raw_sql := file.get_as_text()
	file.close()
	if raw_sql.strip_edges().is_empty():
		_last_error = "El esquema '%s' está vacío" % SCHEMA_PATH
		push_error("DBManager: " + _last_error)
		return false

	var clean_lines: PackedStringArray = []
	for line in raw_sql.split("\n"):
		var trimmed := line.strip_edges()
		if trimmed.is_empty() or trimmed.begins_with("--"):
			continue
		clean_lines.append(line)
	var clean_sql := "\n".join(clean_lines)

	for stmt in clean_sql.split(";"):
		var sql := stmt.strip_edges()
		if sql.is_empty():
			continue
		if not _db.query(sql + ";"):
			push_error("DBManager: error en migración SQL: %s | %s" % [_db.error_message, sql])
			return false

	# Migraciones incrementales v1 -> v2 para bases de datos ya existentes
	_ensure_column("brands", "category", "TEXT NOT NULL DEFAULT 'MAIN'")
	_ensure_column("brands", "color_hex", "TEXT NOT NULL DEFAULT '#FFE600'")
	_ensure_column("brands", "logo_key", "TEXT NOT NULL DEFAULT 'default'")
	_ensure_column("brands", "match_count", "INTEGER NOT NULL DEFAULT 4")

	_ensure_column("wrestlers", "agility", "INTEGER NOT NULL DEFAULT 50")
	_ensure_column("wrestlers", "jumping", "INTEGER NOT NULL DEFAULT 50")
	_ensure_column("wrestlers", "loyalty", "INTEGER NOT NULL DEFAULT 50")
	_ensure_column("wrestlers", "enemity", "INTEGER NOT NULL DEFAULT 0")
	_ensure_column("wrestlers", "wants_change", "INTEGER NOT NULL DEFAULT 0")
	_ensure_column("wrestlers", "has_rumble_shot", "INTEGER NOT NULL DEFAULT 0")
	_ensure_column("wrestlers", "wins", "INTEGER NOT NULL DEFAULT 0")
	_ensure_column("wrestlers", "losses", "INTEGER NOT NULL DEFAULT 0")

	set_db_meta("schema_version", "2")
	execute("INSERT OR IGNORE INTO schema_meta (key, value) VALUES (?, ?);", ["current_week", "1"])
	return true


func _ensure_column(table: String, col_name: String, col_def_sql: String) -> void:
	var cols: Array = query("PRAGMA table_info(\"%s\");" % table)
	for c in cols:
		if str(c.get("name", "")) == col_name:
			return
	execute("ALTER TABLE \"%s\" ADD COLUMN \"%s\" %s;" % [table, col_name, col_def_sql])


func query(sql: String, bindings: Array = []) -> Array:
	if not is_open():
		push_error("DBManager.query: base de datos cerrada")
		return []
	var ok := false
	if bindings.is_empty():
		ok = _db.query(sql)
	else:
		ok = _db.query_with_bindings(sql, bindings)
	if not ok:
		push_error("DBManager.query error: %s | SQL: %s" % [_db.error_message, sql])
		return []
	if _db.query_result == null:
		return []
	return _db.query_result.duplicate(true)


func execute(sql: String, bindings: Array = []) -> bool:
	if not is_open():
		push_error("DBManager.execute: base de datos cerrada")
		return false
	var ok := false
	if bindings.is_empty():
		ok = _db.query(sql)
	else:
		ok = _db.query_with_bindings(sql, bindings)
	if not ok:
		push_error("DBManager.execute error: %s | SQL: %s" % [_db.error_message, sql])
	return ok


func insert_row(table: String, data: Dictionary) -> int:
	if not is_open() or data.is_empty():
		return -1
	var keys := data.keys()
	var cols: PackedStringArray = []
	var placeholders: PackedStringArray = []
	var vals: Array = []
	for k in keys:
		cols.append("\"%s\"" % str(k))
		placeholders.append("?")
		vals.append(data[k])
	var sql := "INSERT INTO \"%s\" (%s) VALUES (%s);" % [table, ", ".join(cols), ", ".join(placeholders)]
	if not execute(sql, vals):
		return -1
	return int(_db.last_insert_rowid)


func update_row(table: String, id: int, data: Dictionary) -> bool:
	if not is_open() or data.is_empty():
		return false
	var assigns: PackedStringArray = []
	var vals: Array = []
	for k in data.keys():
		assigns.append("\"%s\" = ?" % str(k))
		vals.append(data[k])
	vals.append(id)
	var sql := "UPDATE \"%s\" SET %s WHERE id = ?;" % [table, ", ".join(assigns)]
	return execute(sql, vals)


func delete_row(table: String, id: int) -> bool:
	if not is_open():
		return false
	return execute("DELETE FROM \"%s\" WHERE id = ?;" % table, [id])


func get_all(table: String, order_by: String = "id ASC") -> Array:
	if order_by.is_empty():
		return query("SELECT * FROM \"%s\";" % table)
	return query("SELECT * FROM \"%s\" ORDER BY %s;" % [table, order_by])


func get_by_id(table: String, id: int) -> Dictionary:
	var rows := query("SELECT * FROM \"%s\" WHERE id = ? LIMIT 1;" % table, [id])
	if rows.is_empty():
		return {}
	return rows[0]


func count(table: String) -> int:
	var rows := query("SELECT COUNT(*) AS total FROM \"%s\";" % table)
	if rows.is_empty():
		return 0
	return int(rows[0].get("total", 0))


func begin_transaction() -> bool:
	if not is_open() or _in_transaction:
		return false
	_in_transaction = execute("BEGIN TRANSACTION;")
	return _in_transaction


func commit() -> bool:
	if not is_open() or not _in_transaction:
		return false
	var ok := execute("COMMIT;")
	_in_transaction = false
	return ok


func rollback() -> bool:
	if not is_open() or not _in_transaction:
		return false
	var ok := execute("ROLLBACK;")
	_in_transaction = false
	return ok


func get_db_meta(key: String, default_val: String = "") -> String:
	var rows := query("SELECT value FROM schema_meta WHERE key = ? LIMIT 1;", [key])
	if rows.is_empty():
		return default_val
	return str(rows[0].get("value", default_val))


func set_db_meta(key: String, value: String) -> bool:
	return execute("INSERT OR REPLACE INTO schema_meta (key, value) VALUES (?, ?);", [key, value])


func create_company_with_brand(company_data: Dictionary, brand_name: String, show_day: String = "Viernes") -> Dictionary:
	if not is_open():
		return {}
	if not begin_transaction():
		return {}
	var company_id := insert_row("companies", company_data)
	if company_id <= 0:
		rollback()
		return {}
	var brand_id := insert_row("brands", {
		"company_id": company_id,
		"name": brand_name,
		"show_day": show_day,
		"is_developmental": 0,
		"category": "MAIN",
		"color_hex": "#FFE600",
		"logo_key": "default",
		"match_count": 4,
	})
	if brand_id <= 0:
		rollback()
		return {}
	if not commit():
		rollback()
		return {}
	return {"company_id": company_id, "brand_id": brand_id}


func create_wrestler(wrestler_data: Dictionary, brand_ids: Array = []) -> int:
	if not is_open():
		return -1
	var started_tx := begin_transaction()
	var wrestler_id := insert_row("wrestlers", wrestler_data)
	if wrestler_id <= 0:
		if started_tx:
			rollback()
		return -1
	for b_id in brand_ids:
		var ok := execute(
			"INSERT OR IGNORE INTO wrestler_brands (wrestler_id, brand_id) VALUES (?, ?);",
			[wrestler_id, int(b_id)]
		)
		if not ok:
			if started_tx:
				rollback()
			return -1
	if started_tx and not commit():
		rollback()
		return -1
	return wrestler_id


func assign_wrestler_brands(wrestler_id: int, brand_ids: Array) -> bool:
	if not is_open():
		return false
	var started_tx := begin_transaction()
	if not execute("DELETE FROM wrestler_brands WHERE wrestler_id = ?;", [wrestler_id]):
		if started_tx:
			rollback()
		return false
	for b_id in brand_ids:
		if not execute(
			"INSERT OR IGNORE INTO wrestler_brands (wrestler_id, brand_id) VALUES (?, ?);",
			[wrestler_id, int(b_id)]
		):
			if started_tx:
				rollback()
			return false
	if started_tx:
		return commit()
	return true


func get_wrestler_brand_ids(wrestler_id: int) -> Array:
	var rows := query("SELECT brand_id FROM wrestler_brands WHERE wrestler_id = ? ORDER BY brand_id ASC;", [wrestler_id])
	var result: Array = []
	for r in rows:
		result.append(int(r["brand_id"]))
	return result


func get_brands_with_company() -> Array:
	return query(
		"SELECT b.id, b.name, b.show_day, b.is_developmental, b.category, b.color_hex, b.logo_key, b.match_count, "
		+ "b.company_id, c.name AS company_name, c.country AS company_country "
		+ "FROM brands b INNER JOIN companies c ON c.id = b.company_id ORDER BY c.id ASC, b.id ASC;"
	)
