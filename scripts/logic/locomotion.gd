class_name Locomotion
extends RefCounted
## Pure movement rules for Humaid (no nodes). Units: metres, seconds, radians.
## Model convention: a character with yaw 0 faces -Z (Godot forward).

const WALK_SPEED: float = 3.2
const RUN_SPEED: float = 6.0
const ACCEL: float = 18.0 ## m/s² when speeding up / changing direction
const DECEL: float = 22.0 ## m/s² when slowing to a stop
const TURN_RATE: float = 12.0 ## higher = snappier facing
const DEADZONE: float = 0.15


## Stick/keys (x = right, y = forward) + camera yaw → horizontal world direction, length 0..1.
## Applies a radial deadzone and rescales so full deflection = 1 and diagonals aren't faster.
static func input_to_direction(input: Vector2, camera_yaw: float) -> Vector3:
	var mag: float = input.length()
	if mag <= DEADZONE:
		return Vector3.ZERO
	var strength: float = clampf((mag - DEADZONE) / (1.0 - DEADZONE), 0.0, 1.0)
	var local := Vector3(input.x, 0.0, -input.y) / mag * strength
	return local.rotated(Vector3.UP, camera_yaw)


static func target_speed(strength: float, running: bool) -> float:
	return (RUN_SPEED if running else WALK_SPEED) * clampf(strength, 0.0, 1.0)


## Moves horizontal velocity toward `target` (y ignored and returned as 0).
static func step_velocity(current: Vector3, target: Vector3, delta: float) -> Vector3:
	var cur := Vector3(current.x, 0.0, current.z)
	var tgt := Vector3(target.x, 0.0, target.z)
	var rate: float = DECEL if tgt.length() < cur.length() * 0.5 else ACCEL
	return cur.move_toward(tgt, rate * delta)


## Returns a new yaw that turns smoothly toward horizontal direction `dir` (unchanged if zero).
static func turn_toward(current_yaw: float, dir: Vector3, delta: float) -> float:
	var flat := Vector2(dir.x, dir.z)
	if flat.length_squared() < 0.0001:
		return current_yaw
	var target_yaw: float = atan2(-dir.x, -dir.z)
	return lerp_angle(current_yaw, target_yaw, clampf(TURN_RATE * delta, 0.0, 1.0))
