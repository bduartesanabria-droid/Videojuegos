extends SceneTree

const LEVEL_PATHS := [
	"res://scenes/levels/BosqueTranquilo.tscn",
	"res://scenes/levels/BosqueProfundo.tscn",
	"res://scenes/levels/CuevaMisteriosa.tscn",
	"res://scenes/levels/PantanoPeligroso.tscn",
	"res://scenes/levels/GuardianDelBosque.tscn",
]


func _initialize() -> void:
	_run_audit.call_deferred()


func _run_audit() -> void:
	var save_manager := root.get_node_or_null("SaveManager")
	var game_state := root.get_node_or_null("GameState")
	if save_manager != null:
		save_manager.call("set_test_storage", "performance", true)
	for index in LEVEL_PATHS.size():
		if game_state != null:
			game_state.call("reset_run")
		var packed := load(LEVEL_PATHS[index]) as PackedScene
		if packed == null:
			push_error("No se pudo cargar " + LEVEL_PATHS[index])
			quit(1)
			return
		var level := packed.instantiate() as Node2D
		root.add_child(level)
		await _wait_physics(60)
		var process_samples: Array[float] = []
		var physics_samples: Array[float] = []
		var fps_samples: Array[int] = []
		for frame in 180:
			await physics_frame
			process_samples.append(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)
			physics_samples.append(float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
			fps_samples.append(Engine.get_frames_per_second())
		print(
			"PERF level=%d process_median_ms=%.3f process_p95_ms=%.3f physics_median_ms=%.3f physics_p95_ms=%.3f physics_peak_ms=%.3f nodes=%d objects=%d memory_static_mb=%.2f fps_median=%d"
			% [
				index + 1,
				_percentile(process_samples, 0.50),
				_percentile(process_samples, 0.95),
				_percentile(physics_samples, 0.50),
				_percentile(physics_samples, 0.95),
				_maximum(physics_samples),
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				float(Performance.get_monitor(Performance.MEMORY_STATIC)) / (1024.0 * 1024.0),
				int(_percentile_int(fps_samples, 0.50)),
			]
		)
		level.queue_free()
		await _wait_physics(3)
	if save_manager != null:
		save_manager.call("clear_test_storage")
	quit()


func _wait_physics(frames: int) -> void:
	for index in frames:
		await physics_frame


func _maximum(values: Array[float]) -> float:
	var highest := 0.0
	for value in values:
		highest = maxf(highest, value)
	return highest


func _percentile(values: Array[float], percentile: float) -> float:
	var sorted_values := values.duplicate()
	sorted_values.sort()
	if sorted_values.is_empty():
		return 0.0
	var index := clampi(roundi(float(sorted_values.size() - 1) * percentile), 0, sorted_values.size() - 1)
	return float(sorted_values[index])


func _percentile_int(values: Array[int], percentile: float) -> int:
	var sorted_values := values.duplicate()
	sorted_values.sort()
	if sorted_values.is_empty():
		return 0
	var index := clampi(roundi(float(sorted_values.size() - 1) * percentile), 0, sorted_values.size() - 1)
	return int(sorted_values[index])
