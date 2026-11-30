extends GutTest


func test_empty_is_zero() -> void:
	var fs := FrameStats.new(10)
	assert_eq(fs.median_ms(), 0.0)
	assert_eq(fs.p95_ms(), 0.0)


func test_median_and_p95() -> void:
	var fs := FrameStats.new(100)
	for i in range(1, 101): # 1..100 ms
		fs.push(i / 1000.0)
	assert_almost_eq(fs.median_ms(), 50.5, 0.01)
	assert_almost_eq(fs.p95_ms(), 95.0, 1.0)


func test_window_drops_old_samples() -> void:
	var fs := FrameStats.new(3)
	for s in [1.0, 1.0, 1.0, 0.010, 0.010, 0.010]:
		fs.push(s)
	assert_almost_eq(fs.median_ms(), 10.0, 0.01)
