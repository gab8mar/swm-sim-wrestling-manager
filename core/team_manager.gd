class_name TeamManager
extends RefCounted
## Gestión de facciones/equipos, aliados e historial de reinados titulares.


static func create_team(db: Node, company_id: int, team_name: String, role: String = "BABYFACE", cohesion: int = 65, member_ids: Array = []) -> int:
	if db == null or not db.is_open() or team_name.strip_edges().is_empty():
		return -1
	if not db.begin_transaction():
		return -1
	var team_id: int = db.insert_row("teams", {
		"company_id": company_id,
		"name": team_name.strip_edges(),
		"role": role,
		"cohesion": clampi(cohesion, 0, 100),
	})
	if team_id <= 0:
		db.rollback()
		return -1
	for wid in member_ids:
		db.execute("INSERT OR IGNORE INTO team_members (team_id, wrestler_id) VALUES (?, ?);", [team_id, int(wid)])
	if not db.commit():
		db.rollback()
		return -1
	return team_id


static func update_team(db: Node, team_id: int, team_name: String, role: String, cohesion: int, member_ids: Array) -> bool:
	if db == null or not db.is_open() or team_id <= 0:
		return false
	if not db.begin_transaction():
		return false
	db.update_row("teams", team_id, {
		"name": team_name.strip_edges(),
		"role": role,
		"cohesion": clampi(cohesion, 0, 100),
	})
	db.execute("DELETE FROM team_members WHERE team_id = ?;", [team_id])
	for wid in member_ids:
		db.execute("INSERT OR IGNORE INTO team_members (team_id, wrestler_id) VALUES (?, ?);", [team_id, int(wid)])
	return db.commit()


static func delete_team(db: Node, team_id: int) -> bool:
	if db == null or not db.is_open():
		return false
	return db.delete_row("teams", team_id)


static func get_company_teams(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	var teams: Array = db.query("SELECT * FROM teams WHERE company_id = ? ORDER BY id DESC;", [company_id])
	for t in teams:
		var members: Array = db.query(
			"SELECT w.id, w.gimmick_name FROM wrestlers w "
			+ "INNER JOIN team_members tm ON tm.wrestler_id = w.id "
			+ "WHERE tm.team_id = ? ORDER BY w.popularity DESC;",
			[int(t["id"])]
		)
		t["members"] = members
	return teams


static func add_ally(db: Node, wrestler_a_id: int, wrestler_b_id: int) -> bool:
	if db == null or not db.is_open() or wrestler_a_id == wrestler_b_id:
		return false
	var a := mini(wrestler_a_id, wrestler_b_id)
	var b := maxi(wrestler_a_id, wrestler_b_id)
	return db.execute("INSERT OR IGNORE INTO allies (wrestler_a_id, wrestler_b_id) VALUES (?, ?);", [a, b])


static func remove_ally(db: Node, wrestler_a_id: int, wrestler_b_id: int) -> bool:
	if db == null or not db.is_open():
		return false
	var a := mini(wrestler_a_id, wrestler_b_id)
	var b := maxi(wrestler_a_id, wrestler_b_id)
	return db.execute("DELETE FROM allies WHERE wrestler_a_id = ? AND wrestler_b_id = ?;", [a, b])


static func get_allies(db: Node, wrestler_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT w.id, w.gimmick_name FROM wrestlers w "
		+ "INNER JOIN allies al ON ((al.wrestler_a_id = ? AND w.id = al.wrestler_b_id) OR (al.wrestler_b_id = ? AND w.id = al.wrestler_a_id));",
		[wrestler_id, wrestler_id]
	)


static func record_title_change(db: Node, title_id: int, new_holder_id: int, company_id: int, week: int) -> void:
	if db == null or not db.is_open() or title_id <= 0 or new_holder_id <= 0:
		return
	db.execute("UPDATE title_reigns SET end_week = ? WHERE title_id = ? AND end_week IS NULL;", [week, title_id])
	db.insert_row("title_reigns", {
		"title_id": title_id,
		"wrestler_id": new_holder_id,
		"company_id": company_id,
		"start_week": week,
		"end_week": null,
		"defenses": 0,
	})


static func record_title_defense(db: Node, title_id: int, holder_id: int) -> void:
	if db == null or not db.is_open() or title_id <= 0 or holder_id <= 0:
		return
	var rows: Array = db.query(
		"SELECT id, defenses FROM title_reigns WHERE title_id = ? AND wrestler_id = ? AND end_week IS NULL LIMIT 1;",
		[title_id, holder_id]
	)
	if not rows.is_empty():
		db.update_row("title_reigns", int(rows[0]["id"]), {"defenses": int(rows[0]["defenses"]) + 1})


static func get_wrestler_reigns(db: Node, wrestler_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT tr.*, t.name AS title_name, t.tier AS title_tier FROM title_reigns tr "
		+ "INNER JOIN titles t ON t.id = tr.title_id "
		+ "WHERE tr.wrestler_id = ? ORDER BY tr.start_week DESC, tr.id DESC;",
		[wrestler_id]
	)


static func get_company_title_history(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT tr.*, t.name AS title_name, t.tier AS title_tier, w.gimmick_name AS champion_name "
		+ "FROM title_reigns tr "
		+ "INNER JOIN titles t ON t.id = tr.title_id "
		+ "INNER JOIN wrestlers w ON w.id = tr.wrestler_id "
		+ "WHERE tr.company_id = ? ORDER BY tr.start_week DESC, tr.id DESC;",
		[company_id]
	)
