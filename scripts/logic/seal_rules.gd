class_name SealRules
extends RefCounted
## Seal strength of a district (M12, design/gdd/residents-seal.md F1–F6). Pure: a function of saved
## state (buildings, water, homes/jobs/roles, checklist), never stored. Numbers: data/balance/seal.tres.
##   S = clamp( G(W) × ((1 − c_w)·WB + c_w·K) − P , 0, 1 )   shown ×100 with a word.
## Nothing here reads Al-Muhsin's blueprints or alignment (no hidden bonus, Kayed 2026-12-03).

const WORDS: Array[String] = ["Crumbling", "Fragile", "Holding", "Strong"]


static func compute(st: Dictionary, district_id: String) -> Dictionary:
	var b: SealBalance = ResidentData.balance()
	var solve: Dictionary = FalajRules.solve(st, district_id)
	# F1 water coverage: finished buildings that need water, and how many of them are watered.
	var needing: int = 0
	var watered: int = 0
	for plot: Variant in st["town"]["plots"]:
		var def: BuildingDef = TownData.building(String(st["town"]["plots"][plot]))
		if def and def.needs_water:
			needing += 1
			if solve["served"].has(String(plot)):
				watered += 1
	var w: float = float(watered) / float(needing) if needing > 0 else 0.0
	var g: float = gate(w, b)
	# F3 fit, over housed residents.
	var housed: int = 0
	var fit_sum: float = 0.0
	for id: String in ResidentRules.present(st):
		var home: String = ResidentRules.home_of(st, id)
		if home == "":
			continue
		housed += 1
		fit_sum += fit(st, id, solve, b)
	var wb: float = fit_sum / float(housed) if housed > 0 else 0.0
	var k: float = ChecklistRules.progress(st, district_id, b)
	var unhoused: int = ResidentRules.unhoused(st).size()
	var jobless: int = ResidentRules.jobless(st).size()
	var p: float = penalty(unhoused, jobless, b)
	var s: float = clampf(g * ((1.0 - b.c_w) * wb + b.c_w * k) - p, 0.0, 1.0)
	var number: int = int(floor(s * 100.0 + 0.000001))
	return {"strength": s, "number": number, "word": word(number), "coverage": w, "gate": g, "fit": wb,
		"checklist": k, "penalty": p, "watered": watered, "needing": needing, "housed": housed,
		"present": ResidentRules.present(st).size(), "unhoused": unhoused, "jobless": jobless}


## F2, ramp (Kayed 2026-12-03): 0 at or below w_lo, full at or above w_hi.
static func gate(w: float, b: SealBalance) -> float:
	return clampf((w - b.w_lo) / (b.w_hi - b.w_lo), 0.0, 1.0)


## F5: a little per person lacking a home or work, capped.
static func penalty(unhoused: int, jobless: int, b: SealBalance) -> float:
	return minf(b.p_cap, b.p_unhoused * unhoused + b.p_jobless * jobless)


## F3 for one housed resident.
static func fit(st: Dictionary, id: String, solve: Dictionary, b: SealBalance) -> float:
	var r: ResidentDef = ResidentData.resident(id)
	var home: String = ResidentRules.home_of(st, id)
	var hdef: BuildingDef = TownData.building(TownRules.built_on(st, home))
	var m_home: float = 1.0 if hdef and hdef.category == r.home_type else b.partial_match
	var m_work: float = -1.0 # left out
	var job: String = ResidentRules.job_of(st, id)
	if ResidentRules.needs_job(r) and job != "":
		if job in ResidentRules.LEAD_JOBS:
			m_work = 1.0
		else:
			var jdef: BuildingDef = TownData.building(TownRules.built_on(st, job))
			m_work = 1.0 if jdef and jdef.category == r.work_type else b.partial_match
	var wet: bool = solve["served"].has(home)
	var m_water: float = 1.0 if wet else 0.0
	var m_likes: float = 1.0
	if not r.likes.is_empty():
		var near: Dictionary = {}
		for n: String in ResidentRules.neighbours(home):
			var nb: String = TownRules.built_on(st, n)
			if nb != "":
				near[String(TownData.building(nb).category)] = true
		var hit: int = 0
		for like: StringName in r.likes:
			if (like == &"water" and wet) or near.has(String(like)):
				hit += 1
		m_likes = float(hit) / float(r.likes.size())
	return fit_from(m_home, m_work, m_water, m_likes, ResidentRules.role_of(st, id) != "", b)


## The F3 sum; m_work < 0 leaves the work term out (jobless, elders, children).
static func fit_from(m_home: float, m_work: float, m_water: float, m_likes: float, role: bool, b: SealBalance) -> float:
	var num: float = b.a_home * m_home + b.a_water * m_water + b.a_likes * m_likes
	var den: float = b.a_home + b.a_water + b.a_likes
	if m_work >= 0.0:
		num += b.a_work * m_work
		den += b.a_work
	var base: float = num / den if den > 0.0 else 0.0
	return minf(1.0, base + (b.l_bonus if role else 0.0))


## 0–24 Crumbling, 25–49 Fragile, 50–74 Holding, 75–100 Strong (Kayed 2026-12-03).
static func word(number: int) -> String:
	var bands: Array[int] = ResidentData.balance().bands
	var i: int = 0
	for edge: int in bands:
		if number >= edge:
			i += 1
	return WORDS[i]
