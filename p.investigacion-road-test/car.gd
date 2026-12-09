extends CharacterBody2D

var max_speed := 500.0
var turn_strength := 3.5
var is_alive := true
var fitness := 0.0

var weights_hidden = []
var bias_hidden = []
var weights_output = []
var bias_output = []

var ray_max_length := 500.0 
var track_curve: Curve2D = null 

var current_checkpoint := 0
var total_checkpoints := 7 
var checkpoint_reward := 1000.0
var laps := 0

@export var car_sprites: Array[Texture2D]

@export var func_activacion_oculta: String = "tanh"
@export var func_activacion_output_1: String = "sigmoid"
@export var func_activacion_output_2: String = "tanh"

func _ready() -> void:
	if weights_hidden.is_empty():
		init_random_brain()
	if not car_sprites.is_empty():
		$Sprite2D.texture = car_sprites.pick_random()

func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	var ray_1 = get_sensor_distance($rays/Ray_1)
	var ray_2 = get_sensor_distance($rays/Ray_2)
	var ray_3 = get_sensor_distance($rays/Ray_3)
	var ray_4 = get_sensor_distance($rays/Ray_4)
	var ray_5 = get_sensor_distance($rays/Ray_5)
	var ray_6 = get_sensor_distance($rays/Ray_6)
	var ray_7 = get_sensor_distance($rays/Ray_7)
	var ray_8 = get_sensor_distance($rays/Ray_8)
	var ray_9 = get_sensor_distance($rays/Ray_9)
	var actual_speed = velocity.length() / max_speed

	var inputs = [ray_1, ray_2, ray_3, ray_4, ray_5, ray_6, ray_7, ray_8, ray_9, actual_speed]

	var outputs = neural_network_forward(inputs)
	var acceleration_output = outputs[0]
	var steering_output = outputs[1]
	rotation += steering_output * turn_strength * delta
	var direction = Vector2.UP.rotated(rotation)
	velocity = direction * acceleration_output * max_speed

	var collision = move_and_slide()
	if collision:
		die()
	else:
		fitness += velocity.length() * delta

func get_sensor_distance(ray: RayCast2D) -> float:
	if ray.is_colliding():
		var collision_point = ray.get_collision_point()
		var distance = global_position.distance_to(collision_point)
		return clamp(distance / ray_max_length, 0.0, 1.0)
	else:
		return 1.0

func init_random_brain() -> void:
	weights_hidden = []
	bias_hidden = []
	for i in range(8):
		bias_hidden.append(randf_range(-1.0, 1.0))
		var row = []
		for j in range(10):
			row.append(randf_range(-1.0, 1.0))
		weights_hidden.append(row)

	weights_output = []
	bias_output = []
	for i in range(2):
		bias_output.append(randf_range(-1.0, 1.0))
		var row = []
		for j in range(8):
			row.append(randf_range(-1.0, 1.0))
		weights_output.append(row)

func _apply_activation(x: float, func_name: String, fallback: String) -> float:
	var clean := func_name.strip_edges().to_lower()
	if clean == "":
		clean = fallback.to_lower()

	match clean:
		"tanh":
			return tanh(x)
		"sigmoid", "logistic":
			if x >= 0.0:
				return 1.0 / (1.0 + exp(-x))
			else:
				var e := exp(x)
				return e / (1.0 + e)
		"relu":
			return max(0.0, x)
		"leaky_relu", "leakyrelu":
			return x if x > 0.0 else 0.01 * x
		"linear", "identity":
			return x
		_:
			push_warning("Función de activación desconocida '%s', usando '%s'" % [func_name, fallback])
			return _apply_activation(x, fallback, "tanh")

func neural_network_forward(inputs: Array) -> Array:
	var hidden = []
	for i in range(weights_hidden.size()):
		var sum = bias_hidden[i]
		for j in range(inputs.size()):
			sum += inputs[j] * weights_hidden[i][j]
		hidden.append(_apply_activation(sum, func_activacion_oculta, "tanh"))

	var outputs = []
	for i in range(weights_output.size()):
		var sum = bias_output[i]
		for j in range(hidden.size()):
			sum += hidden[j] * weights_output[i][j]
		if i == 0:
			outputs.append(_apply_activation(sum, func_activacion_output_1, "sigmoid"))
		else:
			outputs.append(_apply_activation(sum, func_activacion_output_2, "tanh"))

	return outputs

func reach_checkpoint(index: int) -> void:
	if index == current_checkpoint:
		current_checkpoint += 1
		if current_checkpoint >= total_checkpoints:
			current_checkpoint = 0
			laps += 1
		
		fitness += (laps * total_checkpoints + current_checkpoint) * checkpoint_reward

func die() -> void:
	is_alive = false
	hide()
	set_physics_process(false)
