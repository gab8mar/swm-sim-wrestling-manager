class_name StaffOffice
extends RefCounted
## Gestión de Staff (6 roles) y Oficina del Booker (delegación de rivalidades).

const STAFF_ROLES: Array[Dictionary] = [
	{"code": "BOOKER", "label": "Booker (Creativo)"},
	{"code": "TRAINER", "label": "Entrenador"},
	{"code": "REFEREE", "label": "Árbitro"},
	{"code": "DOCTOR", "label": "Doctor"},
	{"code": "LIGHTING", "label": "Iluminación y Producción"},
	{"code": "CLEANING", "label": "Limpieza y Vestuario"},
]


static func get_role_label(role_code: String) -> String:
	for r in STAFF_ROLES:
		if r["code"] == role_code:
			return r["label"]
	return role_code


static func generate_staff_candidates(country: String, count: int = 8, rng: RandomNumberGenerator = null) -> Array:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var pool: Dictionary = SeedGenerator.TERRITORY_NAMES.get(country, SeedGenerator.TERRITORY_NAMES["EE. UU."])
	var firsts: Array = pool["first"]
	var lasts: Array = pool["last"]
	var result: Array = []
	for i in range(count):
		var role_dict: Dictionary = STAFF_ROLES[i % STAFF_ROLES.size()]
		var skill: int = rng.randi_range(6, 18)
		var salary: int = 200 + skill * 35
		result.append({
			"name": "%s %s" % [firsts[rng.randi_range(0, firsts.size() - 1)], lasts[rng.randi_range(0, lasts.size() - 1)]],
			"role": role_dict["code"],
			"role_label": role_dict["label"],
			"skill_level": skill,
			"salary": salary,
		})
	return result


static func hire_staff(db: Node, company_id: int, staff_name: String, role: String, skill_level: int, salary: int) -> int:
	if db == null or not db.is_open() or staff_name.strip_edges().is_empty():
		return -1
	return db.insert_row("staff", {
		"company_id": company_id,
		"name": staff_name.strip_edges(),
		"role": role,
		"skill_level": clampi(skill_level, 1, 20),
		"salary": maxi(100, salary),
	})


static func fire_staff(db: Node, staff_id: int) -> bool:
	if db == null or not db.is_open():
		return false
	return db.delete_row("staff", staff_id)


static func get_company_staff(db: Node, company_id: int, role_filter: String = "") -> Array:
	if db == null or not db.is_open():
		return []
	if role_filter.is_empty():
		return db.query("SELECT * FROM staff WHERE company_id = ? ORDER BY role ASC, skill_level DESC;", [company_id])
	return db.query("SELECT * FROM staff WHERE company_id = ? AND role = ? ORDER BY skill_level DESC;", [company_id, role_filter])


static func get_role_bonus(db: Node, company_id: int, role: String) -> float:
	var rows: Array = db.query("SELECT COALESCE(MAX(skill_level), 0) AS best FROM staff WHERE company_id = ? AND role = ?;", [company_id, role])
	if rows.is_empty():
		return 0.0
	return float(rows[0].get("best", 0))


static func create_rivalry(db: Node, brand_id: int, wrestler_a_id: int, wrestler_b_id: int, duration_weeks: int = 6, title_id: int = -1, assigned_booker_id: int = -1) -> int:
	if db == null or not db.is_open():
		return -1
	if wrestler_a_id <= 0 or wrestler_b_id <= 0 or wrestler_a_id == wrestler_b_id:
		return -1
	var booker_val: Variant = assigned_booker_id if assigned_booker_id > 0 else null
	var title_val: Variant = title_id if title_id > 0 else null
	return db.insert_row("rivalries", {
		"brand_id": brand_id,
		"wrestler_a_id": wrestler_a_id,
		"wrestler_b_id": wrestler_b_id,
		"assigned_booker_id": booker_val,
		"title_id": title_val,
		"heat": 35,
		"duration_weeks": clampi(duration_weeks, 2, 24),
		"weeks_elapsed": 0,
		"is_active": 1,
	})


static func assign_booker_to_rivalry(db: Node, rivalry_id: int, booker_id: int) -> bool:
	if db == null or not db.is_open():
		return false
	if booker_id > 0:
		return db.execute("UPDATE rivalries SET assigned_booker_id = ? WHERE id = ?;", [booker_id, rivalry_id])
	return db.execute("UPDATE rivalries SET assigned_booker_id = NULL WHERE id = ?;", [rivalry_id])


static func get_active_rivalries(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT r.*, b.name AS brand_name, wa.gimmick_name AS name_a, wb.gimmick_name AS name_b, "
		+ "s.name AS booker_name, t.name AS title_name "
		+ "FROM rivalries r "
		+ "INNER JOIN brands b ON b.id = r.brand_id "
		+ "INNER JOIN wrestlers wa ON wa.id = r.wrestler_a_id "
		+ "INNER JOIN wrestlers wb ON wb.id = r.wrestler_b_id "
		+ "LEFT JOIN staff s ON s.id = r.assigned_booker_id "
		+ "LEFT JOIN titles t ON t.id = r.title_id "
		+ "WHERE b.company_id = ? AND r.is_active = 1 ORDER BY r.heat DESC, r.id DESC;",
		[company_id]
	)
