class_name BrandManager
extends RefCounted
## Gestor de marcas, títulos, asignaciones N:M de luchadores y mercado de talento.


static func create_brand(db: Node, company_id: int, brand_name: String, show_day: String = "Viernes", is_dev: bool = false) -> int:
	if db == null or not db.is_open() or brand_name.strip_edges().is_empty():
		return -1
	return db.insert_row("brands", {
		"company_id": company_id,
		"name": brand_name.strip_edges(),
		"show_day": show_day,
		"is_developmental": 1 if is_dev else 0,
	})


static func create_title(db: Node, brand_id: int, title_name: String, tier: String, holder_id: int = -1) -> int:
	if db == null or not db.is_open() or title_name.strip_edges().is_empty():
		return -1
	var holder_val: Variant = holder_id if holder_id > 0 else null
	return db.insert_row("titles", {
		"brand_id": brand_id,
		"name": title_name.strip_edges(),
		"tier": tier,
		"current_holder_id": holder_val,
	})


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


static func get_market_wrestlers(db: Node, exclude_company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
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
		+ "GROUP BY w.id ORDER BY w.popularity DESC, w.id ASC;",
		[exclude_company_id]
	)
	for r in rows:
		var owner_id: int = int(r["owner_company_id"]) if r.get("owner_company_id") != null else 0
		r["is_free_agent"] = owner_id <= 0
		if owner_id <= 0:
			r["current_company_name"] = "Agente Libre"
	return rows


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
