extends GutTest
## M08 playtest 3: "can't talk to Khalfan" (his prompt sat inside his body; the Well had the same
## bug in M07). Every prompt in Layer 1 and in every built room must be focusable from somewhere
## around it.

const SECTION := preload("res://scenes/dungeon/layer_1/section_a.tscn")
const PATH := "res://scenes/dungeon/layer_1/section_a.tscn"


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.clear_failure()


func after_each() -> void:
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	get_tree().paused = false
	GameState.reset()


func _interactables(n: Node, out: Array[Interactable]) -> void:
	if n is Interactable:
		out.append(n)
	for c in n.get_children():
		_interactables(c, out)


func test_every_prompt_can_be_focused() -> void:
	# One of every room built, so their prompts are checked too.
	GameState.data["world"]["built"][PATH] = ["door@-3,12>-4,12", "pit@-3,9>-3,8", "shelter@3,9>3,8",
		"maqha@-3,14>-3,15", "store@3,14>3,15"]
	var s: Node = SECTION.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	for e: FieldEnemy in s.enemies():
		e.free() # a crawler bumped mid-sweep would start a battle and switch focus off
	var h: HumaidController = s.humaid()
	var all: Array[Interactable] = []
	_interactables(s, all)
	assert_gt(all.size(), 15)
	var unreachable: PackedStringArray = []
	for it: Interactable in all:
		var ok: bool = false
		var base: Vector3 = it.global_position - Vector3(0, 0.9, 0)
		for i in 8:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
			h.global_position = base + dir * 1.2 + Vector3(0, 0.1, 0)
			h.velocity = Vector3.ZERO
			(h.get_node("Visual") as Node3D).rotation.y = atan2(dir.x, dir.z)
			await wait_physics_frames(10)
			if h.focused_interactable() == it:
				ok = true
				break
		if not ok:
			unreachable.append("%s (%s)" % [it.name, it.prompt_text])
	assert_eq(unreachable, PackedStringArray(), "prompts nobody can use")
