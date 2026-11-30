class_name FrameStats
extends RefCounted
## Rolling window of real frame times (seconds) → median and 95th-percentile in ms.

var _capacity: int
var _samples: PackedFloat64Array = PackedFloat64Array()
var _next: int = 0


func _init(capacity: int = 300) -> void:
	_capacity = maxi(capacity, 1)


func push(frame_seconds: float) -> void:
	if _samples.size() < _capacity:
		_samples.append(frame_seconds)
	else:
		_samples[_next] = frame_seconds
	_next = (_next + 1) % _capacity


func median_ms() -> float:
	return _percentile(0.5)


func p95_ms() -> float:
	return _percentile(0.95)


func _percentile(p: float) -> float:
	if _samples.is_empty():
		return 0.0
	var sorted: PackedFloat64Array = _samples.duplicate()
	sorted.sort()
	var pos: float = p * (sorted.size() - 1)
	var lo: int = floori(pos)
	var hi: int = mini(lo + 1, sorted.size() - 1)
	return lerpf(sorted[lo], sorted[hi], pos - lo) * 1000.0
