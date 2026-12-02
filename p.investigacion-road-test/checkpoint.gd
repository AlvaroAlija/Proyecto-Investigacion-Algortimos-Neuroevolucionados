extends Area2D

@export var checkpoint_index := 0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("reach_checkpoint"):
		body.reach_checkpoint(checkpoint_index)
