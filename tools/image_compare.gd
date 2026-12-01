extends SceneTree
## Image assertions for render tests. Exits 0 on pass, 1 on fail (prints IMGCHECK …).
## Usage: godot --headless -s tools/image_compare.gd -- <mode> <a.png> <b.png> [arg]
##   same_dark_area  a b [tolerance=0.02]  dark-pixel (luma<0.55) share differs by <= tolerance
##   less_saturated  a b [margin=0.15]     mean saturation of b <= mean of a - margin
##   drained         a b [margin=0.08]     b is BOTH less saturated and darker than a by >= margin (withered look)
##   different       a b [min=0.02]        mean abs RGB difference >= min
##   same            a b [max=0.004]       mean abs RGB difference <= max
##   same_outside    a b [r=0.42]          pixels farther than r*height from the centre are identical (mean diff <= 0.004)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 3:
		_done(false, "usage: <mode> <a.png> <b.png> [arg]")
		return
	var a: Image = Image.load_from_file(args[1])
	var b: Image = Image.load_from_file(args[2])
	if a == null or b == null or a.get_size() != b.get_size():
		_done(false, "cannot load images or sizes differ")
		return
	var arg: float = float(args[3]) if args.size() > 3 else -1.0
	match args[0]:
		"same_dark_area":
			var da: float = _dark_share(a)
			var db: float = _dark_share(b)
			var tol: float = arg if arg >= 0.0 else 0.02
			_done(absf(da - db) <= tol, "dark share %.4f vs %.4f (tol %.3f)" % [da, db, tol])
		"less_saturated":
			var sa: float = _mean_sat(a)
			var sb: float = _mean_sat(b)
			var margin: float = arg if arg >= 0.0 else 0.15
			_done(sb <= sa - margin, "saturation %.3f -> %.3f (margin %.2f)" % [sa, sb, margin])
		"drained":
			var m: float = arg if arg >= 0.0 else 0.08
			var s_a: float = _mean_sat(a)
			var s_b: float = _mean_sat(b)
			var l_a: float = _mean_luma(a)
			var l_b: float = _mean_luma(b)
			_done(s_b <= s_a - m and l_b <= l_a - m, "saturation %.3f -> %.3f, luminance %.3f -> %.3f (margin %.2f)" % [s_a, s_b, l_a, l_b, m])
		"different":
			var d: float = _mean_diff(a, b)
			var mn: float = arg if arg >= 0.0 else 0.02
			_done(d >= mn, "mean diff %.4f (min %.3f)" % [d, mn])
		"same":
			var d2: float = _mean_diff(a, b)
			var mx: float = arg if arg >= 0.0 else 0.004
			_done(d2 <= mx, "mean diff %.4f (max %.4f)" % [d2, mx])
		"same_outside":
			var r: float = arg if arg >= 0.0 else 0.42
			var d3: float = _mean_diff(a, b, r)
			_done(d3 <= 0.004, "mean diff outside r=%.2f: %.4f (max 0.004)" % [r, d3])
		_:
			_done(false, "unknown mode " + args[0])


func _dark_share(img: Image) -> float:
	var n: int = 0
	var dark: int = 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			n += 1
			if img.get_pixel(x, y).get_luminance() < 0.55:
				dark += 1
	return float(dark) / n


func _mean_sat(img: Image) -> float:
	var total: float = 0.0
	var n: int = 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			total += img.get_pixel(x, y).s
			n += 1
	return total / n


func _mean_luma(img: Image) -> float:
	var total: float = 0.0
	var n: int = 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			total += img.get_pixel(x, y).get_luminance()
			n += 1
	return total / n


func _mean_diff(a: Image, b: Image, outside_r: float = -1.0) -> float:
	var total: float = 0.0
	var n: int = 0
	var centre := Vector2(a.get_width(), a.get_height()) * 0.5
	for y in range(0, a.get_height(), 4):
		for x in range(0, a.get_width(), 4):
			if outside_r >= 0.0 and Vector2(x, y).distance_to(centre) < outside_r * a.get_height():
				continue
			var ca: Color = a.get_pixel(x, y)
			var cb: Color = b.get_pixel(x, y)
			total += (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			n += 1
	return total / maxi(n, 1)


func _done(ok: bool, msg: String) -> void:
	print("IMGCHECK %s: %s" % ["PASS" if ok else "FAIL", msg])
	quit(0 if ok else 1)
