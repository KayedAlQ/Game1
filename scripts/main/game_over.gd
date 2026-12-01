extends Control
## Placeholder game over (M06). The calendar rewind to the week's start replaces it in M07.


func _ready() -> void:
	%BackButton.pressed.connect(func() -> void: SceneRouter.go_to("res://scenes/main/boot.tscn"))
	%BackButton.grab_focus()
