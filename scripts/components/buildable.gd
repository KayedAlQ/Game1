class_name Buildable
extends Node3D
## A build site in the dungeon (M08). Before it's built: an optional `unbuilt_part` (e.g. rubble,
## with collision), a translucent GHOST of what will stand there, and a prompt ("Build a ladder
## (2 old timber, 1 rope)"). Building pays the whole cost from the inventory (or nothing), marks it
## permanently built (WorldState.built, saved), removes the ghost/rubble/prompt and adds the
## `built_part` — which may carry its own interactables (ladder climb, the rest spot).
## Already-built sites start built. Set `def`, `build_id`, `scene_key`, `built_part`
## (+ optional `unbuilt_part`, `site_offset`, `ghost_size`) before adding it to the tree.

signal built(build_id: StringName)
signal message(text: String)

const GHOST_COLOR: Color = Color(0.45, 0.9, 1.0, 0.28)

@export var def: BuildableDef
@export var build_id: StringName
@export var scene_key: String ## the WorldState key: the field scene's path
@export var site_offset: Vector3 = Vector3.ZERO ## where the build prompt sits (local)
@export var ghost_size: Vector3 = Vector3.ZERO ## a ghost box when built_part has no meshes

var built_part: Node3D ## added to the tree only once built
var unbuilt_part: Node3D ## in the tree only until built (e.g. rubble)
var _site: Interactable
var _ghost: Node3D


func _ready() -> void:
	if is_built():
		_apply_built(false)
		return
	if unbuilt_part and unbuilt_part.get_parent() == null:
		add_child(unbuilt_part)
	_make_ghost()
	_site = Interactable.new()
	_site.name = "Site"
	_site.position = site_offset
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.2
	cs.shape = sphere
	_site.add_child(cs)
	_site.prompt_text = prompt()
	add_child(_site)
	_site.interacted.connect(func(_by: Node) -> void: try_build())


## Parts kept OUT of the tree (built part before building, rubble after) are ours to free.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for part: Node in [built_part, unbuilt_part]:
			if part and is_instance_valid(part) and part.get_parent() == null:
				part.free()


func is_built() -> bool:
	return WorldState.is_built(scene_key, build_id)


func site() -> Interactable:
	return _site


func prompt() -> String:
	return "%s %s (%s)" % [def.verb, def.object_text, BuildRules.cost_text(def.cost)]


## Builds if affordable. True if it was built now.
func try_build() -> bool:
	if is_built():
		return false
	var miss: Dictionary = BuildRules.missing(def.cost)
	if not miss.is_empty():
		message.emit("You need %s more." % BuildRules.cost_text(miss))
		return false
	BuildRules.pay(def.cost)
	WorldState.mark_built(scene_key, build_id)
	_apply_built(true)
	message.emit(def.done_text)
	built.emit(build_id)
	return true


func _apply_built(animate: bool) -> void:
	for n: Node in [_site, _ghost, unbuilt_part]:
		if n == null or not is_instance_valid(n):
			continue
		if n.get_parent() == self:
			remove_child(n) # out of physics at once (rubble must stop blocking now)
			n.queue_free()
		elif n.get_parent() == null:
			n.free() # never added (already built on arrival): ours to free
	_site = null
	_ghost = null
	unbuilt_part = null
	if built_part and built_part.get_parent() == null:
		add_child(built_part)
		if animate:
			built_part.scale = Vector3(1.0, 0.05, 1.0)
			create_tween().tween_property(built_part, "scale", Vector3.ONE, 0.35) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Translucent copies of the built part's meshes (or a box), no collision.
func _make_ghost() -> void:
	_ghost = ghost_of(built_part, ghost_size)
	add_child(_ghost)


## A translucent, pulsing copy of `part`'s meshes (or a box of `box_size`), no collision.
## `part` need not be in the tree. Used by build sites and by build mode.
static func ghost_of(part: Node3D, box_size: Vector3 = Vector3.ZERO) -> Node3D:
	var ghost := Node3D.new()
	ghost.name = "Ghost"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = GHOST_COLOR
	mat.no_depth_test = false
	var any: bool = false
	if part:
		for mi: MeshInstance3D in _meshes(part):
			if mi.name == ToonMaterial.HULL_NAME:
				continue
			var g := MeshInstance3D.new()
			g.mesh = mi.mesh
			g.transform = part.transform * _relative(mi, part)
			g.material_override = mat
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost.add_child(g)
			any = true
	if not any and box_size != Vector3.ZERO:
		var g := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = box_size
		g.mesh = bm
		g.position = Vector3(0, box_size.y * 0.5, 0)
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(g)
	ghost.ready.connect(func() -> void:
		var tw := ghost.create_tween().set_loops()
		tw.tween_property(mat, "albedo_color:a", 0.12, 0.9)
		tw.tween_property(mat, "albedo_color:a", GHOST_COLOR.a, 0.9))
	return ghost


static func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for c in root.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out.append_array(_meshes(c))
	return out


## Transform of `n` relative to `root` (root need not be in the tree).
static func _relative(n: Node3D, root: Node3D) -> Transform3D:
	var t: Transform3D = n.transform
	var p: Node = n.get_parent()
	while p and p != root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t
