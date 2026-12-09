extends Node

@export var car_scene: PackedScene
@export var simulation_name := "primeros_test"

var population_size := 10
var current_generation := 1
var alive_cars := []
var previous_generation_cars := []
var csv_path := "res://resultados/resultados_simulaciones.csv"

@onready var nextgen = $"../CanvasLayer/VBoxContainer/nextgen"
@onready var label_info = $"../CanvasLayer/VBoxContainer/Label"

var generation_time_limit := 30
var generation_timer := 0.0

func _ready() -> void:
	nextgen.pressed.connect(_on_next_generation_pressed)
	_ensure_csv_header()
	start_new_generation()

func _process(delta: float) -> void:
	generation_timer += delta

	var alive_count = 0
	for car in alive_cars:
		if is_instance_valid(car) and car.is_alive:
			alive_count += 1

	var time_left = max(0.0, generation_time_limit - generation_timer)
	label_info.text = "Gen: " + str(current_generation) + " | Alive: " + str(alive_count) + "/" + str(population_size) + " | Time: " + str(int(time_left)) + "s"

	if alive_count == 0 or generation_timer >= generation_time_limit:
		trigger_next_generation()

func _on_next_generation_pressed() -> void:
	trigger_next_generation()

func trigger_next_generation() -> void:
	for car in alive_cars:
		if is_instance_valid(car) and car.is_alive:
			car.is_alive = false
			car.hide()
			car.set_physics_process(false)

	previous_generation_cars = alive_cars.duplicate()
	evolve_population()
	log_generation_stats(current_generation)

	current_generation += 1
	generation_timer = 0.0
	start_new_generation()

func evolve_population() -> void:
	previous_generation_cars.sort_custom(func(a, b): return a.fitness > b.fitness)

func log_generation_stats(gen_number: int) -> void:
	if previous_generation_cars.is_empty():
		return

	var best_fit := -INF
	var sum_fit := 0.0
	var count := 0
	var max_laps_gen := 0

	for car in previous_generation_cars:
		if is_instance_valid(car):
			var f: float = car.fitness
			if f > best_fit:
				best_fit = f
			sum_fit += f
			count += 1
			if car.laps > max_laps_gen:
				max_laps_gen = car.laps

	var avg_fit := (sum_fit / count) if count > 0 else 0.0

	var file := FileAccess.open(csv_path, FileAccess.READ_WRITE)
	if file:
		file.seek_end()
		var safe_name := simulation_name.replace('"', '""')
		var line := '"%s",%d,%.2f,%.2f,%d,%.2f' % [
			safe_name,
			gen_number,
			best_fit,
			avg_fit,
			max_laps_gen,
			generation_timer
		]
		file.store_line(line)
		file.close()

func _ensure_csv_header() -> void:
	var dir_path := csv_path.get_base_dir()
	var abs_dir := ProjectSettings.globalize_path(dir_path)
	if not DirAccess.dir_exists_absolute(abs_dir):
		DirAccess.make_dir_recursive_absolute(abs_dir)

	if not FileAccess.file_exists(csv_path):
		var file := FileAccess.open(csv_path, FileAccess.WRITE)
		if file:
			file.store_line("simulation_name,generation,best_fitness,avg_fitness,max_laps,duration_sec")
			file.close()

func start_new_generation() -> void:
	alive_cars.clear()

	for i in range(population_size):
		var car = car_scene.instantiate()

		var spawn_offset = Vector2(randf_range(-10, 10), randf_range(-10, 10))
		car.global_position = Vector2(100, 100) + spawn_offset

		if current_generation > 1 and not previous_generation_cars.is_empty():
			if i == 0:
				var champion = previous_generation_cars[0]
				car.weights_hidden = champion.weights_hidden.duplicate(true)
				car.bias_hidden = champion.bias_hidden.duplicate(true)
				car.weights_output = champion.weights_output.duplicate(true)
				car.bias_output = champion.bias_output.duplicate(true)
			else:
				var parent = select_parent()
				car.weights_hidden = mutate_matrix(parent.weights_hidden)
				car.bias_hidden = mutate_array(parent.bias_hidden)
				car.weights_output = mutate_matrix(parent.weights_output)
				car.bias_output = mutate_array(parent.bias_output)

		add_child(car)
		alive_cars.append(car)

func select_parent() -> Node:
	var top_percentage = max(1, int(population_size * 0.2))
	var index = randi() % top_percentage
	return previous_generation_cars[index]

func mutate_matrix(matrix: Array) -> Array:
	var mutated = []
	for row in matrix:
		var new_row = []
		for val in row:
			if randf() < 0.1:
				new_row.append(val + randfn(0.0, 0.5))
			else:
				new_row.append(val)
		mutated.append(new_row)
	return mutated

func mutate_array(arr: Array) -> Array:
	var mutated = []
	for val in arr:
		if randf() < 0.1:
			mutated.append(val + randfn(0.0, 0.5))
		else:
			mutated.append(val)
	return mutated
