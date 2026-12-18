-- SWM (Sim Wrestling Manager) - Esquema SQLite Compartido v2 (RFD-001 + Rediseño v0.2.0)

CREATE TABLE IF NOT EXISTS schema_meta (
	key TEXT PRIMARY KEY,
	value TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS companies (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	name TEXT NOT NULL,
	country TEXT NOT NULL,
	tier TEXT NOT NULL CHECK (tier IN ('LOCAL', 'PROVINCIAL', 'NATIONAL', 'INTERNATIONAL', 'WORLD')),
	budget INTEGER NOT NULL DEFAULT 15000,
	prestige INTEGER NOT NULL DEFAULT 10,
	gym_status TEXT NOT NULL DEFAULT 'RENTED' CHECK (gym_status IN ('RENTED', 'OWNED')),
	gym_monthly_cost INTEGER NOT NULL DEFAULT 1200,
	is_player INTEGER NOT NULL DEFAULT 0 CHECK (is_player IN (0, 1))
);

CREATE TABLE IF NOT EXISTS brands (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	company_id INTEGER NOT NULL,
	name TEXT NOT NULL,
	show_day TEXT NOT NULL DEFAULT 'Viernes',
	is_developmental INTEGER NOT NULL DEFAULT 0 CHECK (is_developmental IN (0, 1)),
	category TEXT NOT NULL DEFAULT 'MAIN' CHECK (category IN ('MAIN', 'SECONDARY', 'DEVELOPMENTAL')),
	color_hex TEXT NOT NULL DEFAULT '#FFE600',
	logo_key TEXT NOT NULL DEFAULT 'default',
	match_count INTEGER NOT NULL DEFAULT 4 CHECK (match_count BETWEEN 3 AND 7),
	FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS wrestlers (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	real_name TEXT NOT NULL,
	gimmick_name TEXT NOT NULL,
	country TEXT NOT NULL,
	age INTEGER NOT NULL DEFAULT 24,
	retirement_age INTEGER NOT NULL DEFAULT 42,
	role TEXT NOT NULL DEFAULT 'BABYFACE' CHECK (role IN ('BABYFACE', 'HEEL', 'TWEENER')),
	status TEXT NOT NULL DEFAULT 'MIDCARD' CHECK (status IN ('MAIN_EVENT', 'MIDCARD', 'LOWCARD', 'TRYOUT', 'INJURED', 'RETIRED')),
	is_regen INTEGER NOT NULL DEFAULT 0 CHECK (is_regen IN (0, 1)),
	regen_of_id INTEGER,
	contract_type TEXT NOT NULL DEFAULT 'PER_APPEARANCE' CHECK (contract_type IN ('PER_APPEARANCE', 'FIXED')),
	salary INTEGER NOT NULL DEFAULT 250,
	happiness INTEGER NOT NULL DEFAULT 75,
	popularity INTEGER NOT NULL DEFAULT 30,
	momentum INTEGER NOT NULL DEFAULT 50,
	strength INTEGER NOT NULL DEFAULT 50,
	speed INTEGER NOT NULL DEFAULT 50,
	charisma INTEGER NOT NULL DEFAULT 50,
	in_ring INTEGER NOT NULL DEFAULT 50,
	agility INTEGER NOT NULL DEFAULT 50,
	jumping INTEGER NOT NULL DEFAULT 50,
	loyalty INTEGER NOT NULL DEFAULT 50,
	enemity INTEGER NOT NULL DEFAULT 0,
	wants_change INTEGER NOT NULL DEFAULT 0 CHECK (wants_change IN (0, 1)),
	has_rumble_shot INTEGER NOT NULL DEFAULT 0 CHECK (has_rumble_shot IN (0, 1)),
	wins INTEGER NOT NULL DEFAULT 0,
	losses INTEGER NOT NULL DEFAULT 0,
	weight INTEGER NOT NULL DEFAULT 90,
	fighting_style TEXT NOT NULL DEFAULT 'Técnico',
	signature_move TEXT NOT NULL DEFAULT 'Suplex Alemán',
	finisher_move TEXT NOT NULL DEFAULT 'Bomba Titánica',
	appearance_json TEXT NOT NULL DEFAULT '{}',
	injury_weeks INTEGER NOT NULL DEFAULT 0,
	FOREIGN KEY (regen_of_id) REFERENCES wrestlers(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS titles (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	brand_id INTEGER NOT NULL,
	name TEXT NOT NULL,
	tier TEXT NOT NULL CHECK (tier IN ('LOWCARD', 'MIDCARD', 'WORLD')),
	current_holder_id INTEGER,
	FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE CASCADE,
	FOREIGN KEY (current_holder_id) REFERENCES wrestlers(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS title_brands (
	title_id INTEGER NOT NULL,
	brand_id INTEGER NOT NULL,
	PRIMARY KEY (title_id, brand_id),
	FOREIGN KEY (title_id) REFERENCES titles(id) ON DELETE CASCADE,
	FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS title_reigns (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	title_id INTEGER NOT NULL,
	wrestler_id INTEGER NOT NULL,
	company_id INTEGER NOT NULL,
	start_week INTEGER NOT NULL DEFAULT 1,
	end_week INTEGER,
	defenses INTEGER NOT NULL DEFAULT 0,
	FOREIGN KEY (title_id) REFERENCES titles(id) ON DELETE CASCADE,
	FOREIGN KEY (wrestler_id) REFERENCES wrestlers(id) ON DELETE CASCADE,
	FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS wrestler_brands (
	wrestler_id INTEGER NOT NULL,
	brand_id INTEGER NOT NULL,
	PRIMARY KEY (wrestler_id, brand_id),
	FOREIGN KEY (wrestler_id) REFERENCES wrestlers(id) ON DELETE CASCADE,
	FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS teams (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	company_id INTEGER NOT NULL,
	name TEXT NOT NULL,
	role TEXT NOT NULL DEFAULT 'BABYFACE' CHECK (role IN ('BABYFACE', 'HEEL', 'TWEENER')),
	cohesion INTEGER NOT NULL DEFAULT 60 CHECK (cohesion BETWEEN 0 AND 100),
	FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS team_members (
	team_id INTEGER NOT NULL,
	wrestler_id INTEGER NOT NULL,
	PRIMARY KEY (team_id, wrestler_id),
	FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE CASCADE,
	FOREIGN KEY (wrestler_id) REFERENCES wrestlers(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS allies (
	wrestler_a_id INTEGER NOT NULL,
	wrestler_b_id INTEGER NOT NULL,
	PRIMARY KEY (wrestler_a_id, wrestler_b_id),
	FOREIGN KEY (wrestler_a_id) REFERENCES wrestlers(id) ON DELETE CASCADE,
	FOREIGN KEY (wrestler_b_id) REFERENCES wrestlers(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS requests (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	company_id INTEGER NOT NULL,
	wrestler_id INTEGER NOT NULL,
	type TEXT NOT NULL CHECK (type IN ('BOOK_IN_SHOW', 'TITLE_MATCH', 'MAIN_EVENT', 'TV_TIME')),
	message TEXT NOT NULL,
	created_week INTEGER NOT NULL DEFAULT 1,
	deadline_week INTEGER NOT NULL DEFAULT 3,
	status TEXT NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'FULFILLED', 'IGNORED')),
	FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
	FOREIGN KEY (wrestler_id) REFERENCES wrestlers(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS staff (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	company_id INTEGER NOT NULL,
	name TEXT NOT NULL,
	role TEXT NOT NULL CHECK (role IN ('BOOKER', 'TRAINER', 'REFEREE', 'DOCTOR', 'LIGHTING', 'CLEANING')),
	skill_level INTEGER NOT NULL DEFAULT 10 CHECK (skill_level BETWEEN 1 AND 20),
	salary INTEGER NOT NULL DEFAULT 500,
	FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS rivalries (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	brand_id INTEGER NOT NULL,
	wrestler_a_id INTEGER NOT NULL,
	wrestler_b_id INTEGER NOT NULL,
	assigned_booker_id INTEGER,
	title_id INTEGER,
	heat INTEGER NOT NULL DEFAULT 30 CHECK (heat BETWEEN 0 AND 100),
	duration_weeks INTEGER NOT NULL DEFAULT 6,
	weeks_elapsed INTEGER NOT NULL DEFAULT 0,
	is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
	FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE CASCADE,
	FOREIGN KEY (wrestler_a_id) REFERENCES wrestlers(id) ON DELETE CASCADE,
	FOREIGN KEY (wrestler_b_id) REFERENCES wrestlers(id) ON DELETE CASCADE,
	FOREIGN KEY (assigned_booker_id) REFERENCES staff(id) ON DELETE SET NULL,
	FOREIGN KEY (title_id) REFERENCES titles(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS promises (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	wrestler_id INTEGER NOT NULL,
	type TEXT NOT NULL CHECK (type IN ('TITLE_PUSH', 'MAIN_EVENT', 'PAY_RAISE')),
	deadline_weeks INTEGER NOT NULL DEFAULT 8,
	status TEXT NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'KEPT', 'BROKEN')),
	FOREIGN KEY (wrestler_id) REFERENCES wrestlers(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS tryouts (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	brand_id INTEGER NOT NULL,
	prospect_count INTEGER NOT NULL DEFAULT 5 CHECK (prospect_count BETWEEN 1 AND 20),
	duration_months INTEGER NOT NULL DEFAULT 3,
	cost_paid INTEGER NOT NULL DEFAULT 2500,
	weeks_remaining INTEGER NOT NULL DEFAULT 12,
	FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS lawsuits (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	company_id INTEGER NOT NULL,
	reason TEXT NOT NULL,
	settlement_cost INTEGER NOT NULL DEFAULT 5000,
	legal_fees_per_week INTEGER NOT NULL DEFAULT 600,
	status TEXT NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'SETTLED', 'WON', 'LOST')),
	FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS shows_history (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	brand_id INTEGER NOT NULL,
	date_week INTEGER NOT NULL,
	tickets_sold INTEGER NOT NULL DEFAULT 0,
	ticket_revenue INTEGER NOT NULL DEFAULT 0,
	payroll_cost INTEGER NOT NULL DEFAULT 0,
	rating INTEGER NOT NULL DEFAULT 50,
	events_log_json TEXT NOT NULL DEFAULT '[]',
	FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_brands_company ON brands(company_id);
CREATE INDEX IF NOT EXISTS idx_titles_brand ON titles(brand_id);
CREATE INDEX IF NOT EXISTS idx_title_reigns_wrestler ON title_reigns(wrestler_id);
CREATE INDEX IF NOT EXISTS idx_title_reigns_title ON title_reigns(title_id);
CREATE INDEX IF NOT EXISTS idx_wrestlers_status ON wrestlers(status);
CREATE INDEX IF NOT EXISTS idx_wrestlers_country ON wrestlers(country);
CREATE INDEX IF NOT EXISTS idx_wrestler_brands_brand ON wrestler_brands(brand_id);
CREATE INDEX IF NOT EXISTS idx_teams_company ON teams(company_id);
CREATE INDEX IF NOT EXISTS idx_requests_company ON requests(company_id, status);
CREATE INDEX IF NOT EXISTS idx_staff_company ON staff(company_id);
CREATE INDEX IF NOT EXISTS idx_rivalries_brand ON rivalries(brand_id);
CREATE INDEX IF NOT EXISTS idx_promises_wrestler ON promises(wrestler_id);
CREATE INDEX IF NOT EXISTS idx_tryouts_brand ON tryouts(brand_id);
CREATE INDEX IF NOT EXISTS idx_lawsuits_company ON lawsuits(company_id);
CREATE INDEX IF NOT EXISTS idx_shows_history_brand ON shows_history(brand_id);
