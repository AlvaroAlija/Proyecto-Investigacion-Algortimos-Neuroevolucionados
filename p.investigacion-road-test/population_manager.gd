extends Node

@export var car_scene: PackedScene
var population_size := 10
var current_generation := 1
var alive_cars := []
var previous_generation_cars := []

@onready var nextgen = $"../CanvasLayer/VBoxContainer/nextgen"
@onready var label_info = $"../CanvasLayer/VBoxContainer/Label"

var generation_time_limit := 30 
var generation_timer := 0.0

func _ready() -> void:
	nextgen.pressed.connect(_on_next_generation_pressed)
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
	current_generation += 1
	
	generation_timer = 0.0
	
	evolve_population()
	start_new_generation()

func evolve_population() -> void:
	previous_generation_cars.sort_custom(func(a, b): return a.fitness > b.fitness)

func start_new_generation() -> void:
	alive_cars.clear()
	
	for i in range(population_size):
		var car = car_scene.instantiate()
		
		var spawn_offset = Vector2(randf_range(-10, 10), randf_range(-10, 10))
		car.global_position = Vector2(100, 100) + spawn_offset 
		
		if current_generation > 1 and not previous_generation_cars.is_empty():
			var parent = select_parent()
			car.weights_hidden = mutate_matrix(parent.weights_hidden)
			car.bias_hidden = mutate_array(parent.bias_hidden)
			car.weights_output = mutate_matrix(parent.weights_output)
			car.bias_output = mutate_array(parent.bias_output)
			
		add_child(car)
		alive_cars.append(car)

func select_parent() -> Node:
	var top_percentage = int(population_size * 0.2)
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
