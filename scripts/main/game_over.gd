extends Control
## Game over (M06 → M07). Why it happened comes from Calendar.game_over_reason:
##   &"moon"   — the full moon passed with the chapter's task undone (GDD §5);
##   &"defeat" — the party fell in battle.
## "Wake at the start of the week" rewinds to the weekly autosave (Calendar.rewind); "Back to
## menu" leaves. The chilling Maitha scene replaces the text in the story milestones.

const TEXT: Dictionary = {
	&"moon": ["The Well takes what it holds.",
		"The full moon rose and Barghash finished his step. Somewhere below, Maitha's song went quiet."],
	&"defeat": ["The echoes close in...", "The party falls in the dark under Al-Nadra."],
}

var _status: Label


func _ready() -> void:
	var reason: StringName = Calendar.game_over_reason if TEXT.has(Calendar.game_over_reason) else &"defeat"
	(%Title as Label).text = TEXT[reason][0]
	(%Body as Label).text = TEXT[reason][1]
	var rewind := %RewindButton as Button
	rewind.visible = Calendar.has_rewind_point()
	rewind.pressed.connect(_on_rewind)
	%BackButton.pressed.connect(func() -> void: SceneRouter.go_to("res://scenes/main/boot.tscn"))
	if rewind.visible:
		rewind.grab_focus()
	else:
		%BackButton.grab_focus()


func rewind_button() -> Button:
	return %RewindButton


func _on_rewind() -> void:
	if Calendar.rewind() != OK:
		(%Body as Label).text = "The week's memory is lost: " + SaveService.last_error()
