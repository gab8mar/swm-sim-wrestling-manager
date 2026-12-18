class_name BrandManager
extends RefCounted
## Gestor de marcas/shows, títulos compartidos, asignaciones N:M y mercado de talento.


static func create_brand(db: Node, company_id: int, brand_name: String, show_day: String = "Viernes", is_dev: bool = false, category: String = "", color_hex: String = "#FFE600", logo_key: String = "ring", match_count: int = 4) -> int:
	if db == null or not db.is_open() or brand_name.strip_edges().is_empty():
		return -1
	var resolved_cat: String = category
	if resolved_cat.is_empty():
		resolved_cat = "DEVELOPMENTAL" if is_dev else "MAIN"
	var dev_flag: int = 1 if (is_dev or resolved_cat == "DEVELOPMENTAL") else 0
	return db.insert_row("brands", {
		"company_id": company_id,
		"name": brand_name.strip_edges(),
		"show_day": show_day,
		"is_developmental": dev_flag,
		"category": resolved_cat,
		"color_hex": color_hex,
		"logo_key": logo_key,
		"match_count": clampi(match_count, 3, 7),
	})


static func update_brand(db: Node, brand_id: int, brand_name: String, show_day: String, category: String, color_hex: String, logo_key: String, match_count: int) -> bool:
	if db == null or not db.is_open() or brand_id <= 0:
		return false
	return db.update_row("brands", brand_id, {
		"name": brand_name.strip_edges(),
		"show_day": show_day,
		"is_developmental": 1 if category == "DEVELOPMENTAL" else 0,
		"category": category,
		"color_hex": color_hex,
		"logo_key": logo_key,
		"match_count": clampi(match_count, 3, 7),
	})


static func create_title(db: Node, brand_id: int, title_name: String, tier: String, holder_id: int = -1, shared_brand_ids: Array = []) -> int:
	if db == null or not db.is_open() or title_name.strip_edges().is_empty():
		return -1
	var holder_val: Variant = holder_id if holder_id > 0 else null
	var t_id: int = db.insert_row("titles", {
		"brand_id": brand_id,
		"name": title_name.strip_edges(),
		"tier": tier,
		"current_holder_id": holder_val,
	})
	if t_id > 0:
		var link_ids: Array = [brand_id]
		for sb in shared_brand_ids:
			if not link_ids.has(int(sb)):
				link_ids.append(int(sb))
		set_title_brands(db, t_id, link_ids)
		if holder_id > 0:
			var b: Dictionary = db.get_by_id("brands", brand_id)
			var week: int = int(db.get_db_meta("current_week", "1"))
			TeamManager.record_title_change(db, t_id, holder_id, int(b.get("company_id", 1)), week)
	return t_id


static func set_title_brands(db: Node, title_id: int, brand_ids: Array) -> bool:
	if db == null or not db.is_open() or title_id <= 0:
		return false
	db.execute("DELETE FROM title_brands WHERE title_id = ?;", [title_id])
	for b_id in brand_ids:
		db.execute("INSERT OR IGNORE INTO title_brands (title_id, brand_id) VALUES (?, ?);", [title_id, int(b_id)])
	return true


static func get_title_brand_ids(db: Node, title_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	var rows: Array = db.query("SELECT brand_id FROM title_brands WHERE title_id = ?;", [title_id])
	var res: Array = []
	for r in rows:
		res.append(int(r["brand_id"]))
	return res


static func get_brand_titles(db: Node, brand_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT DISTINCT t.*, w.gimmick_name AS holder_name FROM titles t "
		+ "LEFT JOIN title_brands tb ON tb.title_id = t.id "
		+ "LEFT JOIN wrestlers w ON w.id = t.current_holder_id "
		+ "WHERE t.brand_id = ? OR tb.brand_id = ? ORDER BY t.tier DESC, t.id ASC;",
		[brand_id, brand_id]
	)


static func get_company_brands(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query("SELECT * FROM brands WHERE company_id = ? ORDER BY is_developmental ASC, id ASC;", [company_id])


static func get_company_titles(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT t.*, b.name AS brand_name, w.gimmick_name AS holder_name "
		+ "FROM titles t "
		+ "INNER JOIN brands b ON b.id = t.brand_id "
		+ "LEFT JOIN wrestlers w ON w.id = t.current_holder_id "
		+ "WHERE b.company_id = ? ORDER BY b.id ASC, t.tier DESC, t.id ASC;",
		[company_id]
	)


static func get_company_wrestlers(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT DISTINCT w.* FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? ORDER BY w.popularity DESC, w.id ASC;",
		[company_id]
	)


static func get_brand_wrestlers(db: Node, brand_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT w.* FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "WHERE wb.brand_id = ? ORDER BY w.popularity DESC, w.id ASC;",
		[brand_id]
	)


static func set_wrestler_brands(db: Node, wrestler_id: int, brand_ids: Array) -> bool:
	if db == null or not db.is_open():
		return false
	return db.assign_wrestler_brands(wrestler_id, brand_ids)


static func get_market_wrestlers(db: Node, exclude_company_id: int, filter_mode: String = "POPULARITY") -> Array:
	if db == null or not db.is_open():
		return []
	var order_sql := "w.popularity DESC, w.id ASC"
	var extra_where := ""
	match filter_mode:
		"WANTS_CHANGE":
			extra_where = " AND (w.wants_change = 1 OR owner_company_id IS NULL)"
			order_sql = "w.wants_change DESC, w.popularity DESC"
		"COST":
			order_sql = "w.salary ASC, w.popularity DESC"
		_:
			order_sql = "w.popularity DESC, w.id ASC"

	var rows: Array = db.query(
		"SELECT w.*, MIN(c.id) AS owner_company_id, MIN(c.name) AS current_company_name "
		+ "FROM wrestlers w "
		+ "LEFT JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "LEFT JOIN brands b ON b.id = wb.brand_id "
		+ "LEFT JOIN companies c ON c.id = b.company_id "
		+ "WHERE w.status NOT IN ('RETIRED', 'TRYOUT') "
		+ "AND w.id NOT IN ("
		+ "  SELECT wb2.wrestler_id FROM wrestler_brands wb2 "
		+ "  INNER JOIN brands b2 ON b2.id = wb2.brand_id WHERE b2.company_id = ?"
		+ ") "
		+ "GROUP BY w.id ORDER BY " + order_sql + ";",
		[exclude_company_id]
	)
	var filtered: Array = []
	for r in rows:
		var owner_id: int = int(r["owner_company_id"]) if r.get("owner_company_id") != null else 0
		r["is_free_agent"] = owner_id <= 0
		if owner_id <= 0:
			r["current_company_name"] = "Agente Libre"
		if filter_mode == "WANTS_CHANGE":
			if int(r.get("wants_change", 0)) == 1 or bool(r["is_free_agent"]):
				filtered.append(r)
		else:
			filtered.append(r)
	if not extra_where.is_empty():
		return filtered
	return filtered


static func get_player_company(db: Node) -> Dictionary:
	if db == null or not db.is_open():
		return {}
	var rows: Array = db.query("SELECT * FROM companies WHERE is_player = 1 ORDER BY id ASC LIMIT 1;")
	if not rows.is_empty():
		return rows[0]
	var fallback: Array = db.query("SELECT * FROM companies ORDER BY id ASC LIMIT 1;")
	if not fallback.is_empty():
		return fallback[0]
	return {}


static func set_player_company(db: Node, company_id: int) -> bool:
	if db == null or not db.is_open():
		return false
	if not db.begin_transaction():
		return false
	db.execute("UPDATE companies SET is_player = 0;")
	var ok: bool = db.execute("UPDATE companies SET is_player = 1 WHERE id = ?;", [company_id])
	if not ok:
		db.rollback()
		return false
	return db.commit()
