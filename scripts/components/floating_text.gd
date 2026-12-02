class_name FloatingText
extends Label3D
## Pickup feedback (M09): "+3 old timber" rises and fades over a second, then frees itself.

const RISE: float = 1.0
const TIME: float = 1.2


static func pop(parent: Node, at: Vector3, text: String, color: Color = Color(1.0, 0.92, 0.6)) -> FloatingText:
	var l := FloatingText.new()
	l.text = text
	l.font_size = 56
	l.pixel_size = 0.006
	l.outline_size = 16
	l.modulate = color
	l.outline_modulate = Color(0.06, 0.04, 0.03)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at
	parent.add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", at.y + RISE, TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, TIME).set_delay(TIME * 0.4)
	tw.chain().tween_callback(l.queue_free)
	return l
