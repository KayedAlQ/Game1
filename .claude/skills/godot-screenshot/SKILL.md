---
name: godot-screenshot
description: Capture a screenshot of a Godot scene in a specific, hard-to-reach state (mid-battle targeting, a menu open, an enemy alerted) in the cloud container, to check visuals before telling Kayed something looks right. Use when a change is visual and the gate's standard screenshots don't show that state.
---

# Screenshot a specific game state

The gate (`tools/check.sh`) already screenshots each scene into `build/screens/` via
`tools/screenshot.gd` (supports `prop=value` on the scene root only). For anything deeper, write a
throwaway SceneTree script **inside the project** (so `res://` works), run it under Xvfb, look at
the PNG, then delete the script. Never commit it.

## Rules learned the hard way
- `extends SceneTree` scripts run with `-s` are compiled **before autoloads exist**: do NOT use
  typed references to project classes that touch autoloads (e.g. `var b: BattleController`).
  Use untyped variables and `change_scene_to_file()` so the scene loads with autoloads ready.
- Poll in `_process` until the state is reachable, then drive it with `call("_private_method")`
  if needed; give the camera tweens ~60 frames before capturing.
- Always cap the frame count so the script ends even if the state is never reached.

## Template
```gdscript
extends SceneTree
var frames := 0
var done := false
func _initialize() -> void:
	change_scene_to_file("res://scenes/battle/battle.tscn")
func _process(_d: float) -> bool:
	frames += 1
	var s = current_scene
	if s == null or frames < 5:
		return false
	if not done and <state is reachable>:
		<drive it, e.g. s.call("_choose_ability", load("res://data/abilities/date_cake.tres"))>
		done = true
		frames = 400
	if frames == 460 or frames > 2000:
		root.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		return true
	return false
```

## Run
```bash
mkdir -p tools/_tmp   # write the script there
timeout 100 xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 \
  --audio-driver Dummy --resolution 1280x720 --path . -s tools/_tmp/shot.gd -- "$SCRATCH/shot.png" \
  > "$SCRATCH/shot.log" 2>&1; echo $?
grep "SCRIPT ERROR" -A2 "$SCRATCH/shot.log"
```
Read the PNG with the Read tool, fix what looks wrong, re-shoot, then `rm -rf tools/_tmp`.
Cloud FPS (llvmpipe) is meaningless — judge composition and readability only.
