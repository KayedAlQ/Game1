class_name BlueprintAlignment
extends RefCounted
## How closely the district follows Al-Muhsin's blueprints (M12, design/gdd/residents-seal.md R7, F7):
## a HIDDEN story record for the endings only — no seal, checklist or reward reads it (Kayed
## 2026-12-03). Derived from saved state (water, homes), so it is never stored twice and can't go stale.
##   A = 0.5 · water to the Well (0 or 1, wet/dry) + 0.5 · his chosen household housed where he put them

const B_WELL: float = 0.5
const B_FAV: float = 0.5


static func compute(st: Dictionary, district_id: String) -> float:
	var bp: BlueprintDef = ResidentData.blueprint(district_id)
	if bp == null:
		return 0.0
	var well: float = 1.0 if FalajRules.solve(st, district_id)["well"] else 0.0
	var total: int = 0
	var housed: int = 0
	for rid: Variant in bp.homes:
		total += 1
		if ResidentRules.home_of(st, String(rid)) == String(bp.homes[rid]):
			housed += 1
	var fav: float = float(housed) / float(total) if total > 0 else 0.0
	return B_WELL * well + B_FAV * fav


## How many of his buildings stand where he drew them (for the overlay's debug line).
static func buildings_matching(st: Dictionary, district_id: String) -> int:
	var bp: BlueprintDef = ResidentData.blueprint(district_id)
	var n: int = 0
	if bp:
		for plot: Variant in bp.buildings:
			if TownRules.built_on(st, String(plot)) == String(bp.buildings[plot]):
				n += 1
	return n
