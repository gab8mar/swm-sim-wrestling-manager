class_name JsonSerializer
extends RefCounted
## Serializador JSON del universo SWM v2 (compatible con futuros packs/mods y Combate 3D).

const EXPORT_TABLES: Array[String] = [
	"companies",
	"brands",
	"wrestlers",
	"titles",
	"title_brands",
	"title_reigns",
	"wrestler_brands",
	"teams",
	"team_members",
	"allies",
	"requests",
	"staff",
	"rivalries",
	"promises",
	"tryouts",
	"lawsuits",
	"shows_history",
]


static func export_universe(db: Node, file_path: String) -> bool:
	if db == null or not db.is_open():
		return false

	var resolved := _resolve_path(file_path)
	var parent_dir := resolved.get_base_dir()
	if not parent_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(parent_dir)

	var payload := {
		"format_version": 2,
		"game": "SWM - Sim Wrestling Manager",
		"exported_at_unix": Time.get_unix_time_from_system(),
		"schema_meta": db.get_all("schema_meta", "key ASC"),
		"tables": {},
	}

	for table_name in EXPORT_TABLES:
		var order := "id ASC"
		if table_name == "wrestler_brands":
			order = "wrestler_id ASC, brand_id ASC"
		elif table_name == "title_brands":
			order = "title_id ASC, brand_id ASC"
		elif table_name == "team_members":
			order = "team_id ASC, wrestler_id ASC"
		elif table_name == "allies":
			order = "wrestler_a_id ASC, wrestler_b_id ASC"
		payload["tables"][table_name] = db.get_all(table_name, order)

	var file := FileAccess.open(resolved, FileAccess.WRITE)
	if file == null:
		push_error("JsonSerializer: no se pudo escribir '%s'" % resolved)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


static func import_universe(db: Node, file_path: String) -> bool:
	if db == null or not db.is_open():
		return false

	var resolved := _resolve_path(file_path)
	var file := FileAccess.open(resolved, FileAccess.READ)
	if file == null:
		push_error("JsonSerializer: no se pudo abrir '%s'" % resolved)
		return false
	var raw_text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("tables"):
		push_error("JsonSerializer: JSON inválido en '%s'" % resolved)
		return false

	var tables: Dictionary = parsed["tables"]

	db.execute("PRAGMA foreign_keys = OFF;")
	if not db.begin_transaction():
		db.execute("PRAGMA foreign_keys = ON;")
		return false

	var delete_order := [
		"shows_history", "lawsuits", "tryouts", "promises", "rivalries",
		"requests", "allies", "team_members", "teams", "title_reigns",
		"title_brands", "staff", "wrestler_brands", "titles", "wrestlers",
		"brands", "companies", "schema_meta"
	]
	for t in delete_order:
		if not db.execute("DELETE FROM \"%s\";" % t):
			db.rollback()
			db.execute("PRAGMA foreign_keys = ON;")
			return false
	db.execute("DELETE FROM sqlite_sequence;")

	for meta_row in parsed.get("schema_meta", []):
		if typeof(meta_row) == TYPE_DICTIONARY and meta_row.has("key"):
			db.execute(
				"INSERT OR REPLACE INTO schema_meta (key, value) VALUES (?, ?);",
				[str(meta_row["key"]), str(meta_row.get("value", ""))]
			)

	for table_name in EXPORT_TABLES:
		var rows: Array = tables.get(table_name, [])
		for row in rows:
			if typeof(row) != TYPE_DICTIONARY or row.is_empty():
				continue
			if not _insert_exact_row(db, table_name, row):
				db.rollback()
				db.execute("PRAGMA foreign_keys = ON;")
				return false

	if not db.commit():
		db.rollback()
		db.execute("PRAGMA foreign_keys = ON;")
		return false

	db.execute("PRAGMA foreign_keys = ON;")
	var fk_violations: Array = db.query("PRAGMA foreign_key_check;")
	if not fk_violations.is_empty():
		push_error("JsonSerializer: violación de integridad referencial tras importar: %s" % str(fk_violations))
		return false

	return true


static func export_wrestler(db: Node, wrestler_id: int) -> Dictionary:
	if db == null or not db.is_open():
		return {}
	var wrestler: Dictionary = db.get_by_id("wrestlers", wrestler_id)
	if wrestler.is_empty():
		return {}
	var result := wrestler.duplicate(true)
	var parsed_app = JSON.parse_string(str(result.get("appearance_json", "{}")))
	result["appearance"] = parsed_app if typeof(parsed_app) == TYPE_DICTIONARY else {}
	result["brand_ids"] = db.get_wrestler_brand_ids(wrestler_id)
	return result


static func export_company(db: Node, company_id: int) -> Dictionary:
	if db == null or not db.is_open():
		return {}
	var company: Dictionary = db.get_by_id("companies", company_id)
	if company.is_empty():
		return {}
	var result := company.duplicate(true)
	result["brands"] = db.query("SELECT * FROM brands WHERE company_id = ? ORDER BY id ASC;", [company_id])
	result["staff"] = db.query("SELECT * FROM staff WHERE company_id = ? ORDER BY id ASC;", [company_id])
	return result


static func _insert_exact_row(db: Node, table_name: String, row: Dictionary) -> bool:
	var cols: PackedStringArray = []
	var placeholders: PackedStringArray = []
	var vals: Array = []
	for k in row.keys():
		cols.append("\"%s\"" % str(k))
		placeholders.append("?")
		vals.append(row[k])
	var sql := "INSERT INTO \"%s\" (%s) VALUES (%s);" % [table_name, ", ".join(cols), ", ".join(placeholders)]
	return db.execute(sql, vals)


static func _resolve_path(file_path: String) -> String:
	if file_path.begins_with("user://") or file_path.begins_with("res://"):
		return ProjectSettings.globalize_path(file_path)
	return file_path
