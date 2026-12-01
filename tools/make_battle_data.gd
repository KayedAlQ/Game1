extends SceneTree
## Generates the M05 battle data (.tres) from this table. Re-run after editing; then fine-tune
## in Godot's inspector. Usage: godot --headless --path . -s tools/make_battle_data.gd

func _initialize() -> void:
	for d in ["data/abilities", "data/characters", "data/enemies", "data/encounters", "data/balance"]:
		DirAccess.make_dir_recursive_absolute("res://" + d)
	var strike := _ability("strike", "Strike", &"attack", &"single_enemy", &"damage", 18, &"physical", "A plain, honest hit.")
	var guard := _ability("guard", "Guard", &"guard", &"self", &"guard", 0, &"physical", "Brace: halve damage until your next turn.")
	var hammer := _ability("hammer_blow", "Hammer Blow", &"skill", &"single_enemy", &"stun", 16, &"physical",
		"Humaid swings the old hammer. May stun.", 4)
	hammer.status_chance = 0.4
	var lash := _ability("rope_lash", "Rope Lash", &"skill", &"all_enemies", &"damage", 11, &"physical",
		"Mahra's rope cracks across every enemy.", 4)
	var charge := _ability("shoulder_charge", "Shoulder Charge", &"skill", &"single_enemy", &"damage", 26, &"physical",
		"Kayed simply walks through the problem.", 4)
	var cake := _ability("date_cake", "Date Cake", &"item", &"single_ally", &"heal", 30, &"physical",
		"Sticky, sweet, restores 30 HP.")
	cake.item_id = &"date_cake"
	var gnaw := _ability("gnaw", "Gnaw", &"attack", &"single_enemy", &"damage", 30, &"physical", "")
	var spit := _ability("spit_rot", "Spit Rot", &"skill", &"single_enemy", &"damage", 26, &"magic", "")
	for a: AbilityDef in [strike, guard, hammer, lash, charge, cake, gnaw, spit]:
		_save(a, "res://data/abilities/%s.tres" % a.id)
	# Reload from disk so characters/enemies REFERENCE the ability files instead of embedding copies.
	strike = _ld("abilities/strike")
	guard = _ld("abilities/guard")
	hammer = _ld("abilities/hammer_blow")
	lash = _ld("abilities/rope_lash")
	charge = _ld("abilities/shoulder_charge")
	cake = _ld("abilities/date_cake")
	gnaw = _ld("abilities/gnaw")
	spit = _ld("abilities/spit_rot")
	var humaid := _character("humaid", "Humaid", 60, 10, 11, 8, 9, 8, 8, [strike, hammer, guard, cake], 0)
	var mahra := _character("mahra", "Mahra", 64, 10, 13, 9, 7, 8, 9, [strike, lash, guard, cake], 9)
	var kayed := _character("kayed", "Kayed", 80, 10, 14, 12, 6, 9, 6, [strike, charge, guard, cake], 4)
	for c: CharacterDef in [humaid, mahra, kayed]:
		_save(c, "res://data/characters/%s.tres" % c.id)
	var crawler := EnemyDef.new()
	crawler.id = &"rot_crawler"
	crawler.display_name = "Rot-crawler"
	crawler.max_hp = 64
	crawler.max_grit = 0
	crawler.attack = 28
	crawler.defense = 6
	crawler.magic = 8
	crawler.resistance = 6
	crawler.speed = 7
	crawler.abilities = [gnaw, spit]
	crawler.ai_weights = {&"gnaw": 3.0, &"spit_rot": 1.0}
	crawler.weak = [&"water"]
	crawler.xp = 12
	crawler.loot = {"coral_stone": 1}
	crawler.palette_index = 10
	_save(crawler, "res://data/enemies/rot_crawler.tres")
	crawler = _ld("enemies/rot_crawler")
	var enc := EncounterDef.new()
	enc.id = &"crawlers_two"
	enc.enemies = [crawler, crawler]
	_save(enc, "res://data/encounters/crawlers_two.tres")
	_save(BattleBalance.new(), "res://data/balance/battle.tres")
	print("BATTLE DATA OK")
	quit(0)


func _ability(id: String, name: String, kind: StringName, target: StringName, effect: StringName, power: int,
		stat: StringName, desc: String, cost: int = 0) -> AbilityDef:
	var a := AbilityDef.new()
	a.id = StringName(id)
	a.display_name = name
	a.description = desc
	a.kind = kind
	a.target = target
	a.effect = effect
	a.power = power
	a.stat = stat
	a.cost = cost
	return a


func _character(id: String, name: String, hp: int, grit: int, atk: int, def: int, mag: int, res: int, spd: int,
		abilities: Array[AbilityDef], palette: int) -> CharacterDef:
	var c := CharacterDef.new()
	c.id = StringName(id)
	c.display_name = name
	c.max_hp = hp
	c.max_grit = grit
	c.attack = atk
	c.defense = def
	c.magic = mag
	c.resistance = res
	c.speed = spd
	c.abilities = abilities
	c.palette_index = palette
	return c


func _ld(rel: String) -> Resource:
	return ResourceLoader.load("res://data/%s.tres" % rel, "", ResourceLoader.CACHE_MODE_REPLACE)


func _save(r: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(r, path)
	if err != OK:
		push_error("save %s: %s" % [path, error_string(err)])
		quit(1)
