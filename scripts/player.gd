extends CharacterBody2D

@export var speed: float = 110.0
@export var afk_time_limit: float = 10.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: String = "down"
var afk_timer: float = 0.0
var is_playing_special: bool = false

func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	
	# Entrada priorizando un solo eje
	if Input.is_action_pressed("ui_right"):
		input_vector.x = 1
	elif Input.is_action_pressed("ui_left"):
		input_vector.x = -1
	elif Input.is_action_pressed("ui_down"):
		input_vector.y = 1
	elif Input.is_action_pressed("ui_up"):
		input_vector.y = -1

	velocity = input_vector * speed
	move_and_slide()
	
	handle_afk_and_animations(input_vector, delta)

func handle_afk_and_animations(input: Vector2, delta: float) -> void:
	if input != Vector2.ZERO:
		# Se está moviendo: resetea el contador AFK y el estado especial
		afk_timer = 0.0
		is_playing_special = false
		
		if input.x > 0:
			last_direction = "right"
			animated_sprite.play("walk_right")
		elif input.x < 0:
			last_direction = "left"
			animated_sprite.play("walk_left")
		elif input.y > 0:
			last_direction = "down"
			animated_sprite.play("walk_down")
		elif input.y < 0:
			last_direction = "up"
			animated_sprite.play("walk_up")
	else:
		# Está quieto: incrementa el temporizador de inactividad
		if not is_playing_special:
			afk_timer += delta
			animated_sprite.play("idle_" + last_direction)
			
			# Cuando supera los 10 segundos, elige un especial aleatorio
			if afk_timer >= afk_time_limit:
				trigger_random_special()

func trigger_random_special() -> void:
	is_playing_special = true
	var random_choice := randi_range(1, 2)
	animated_sprite.play("special_" + str(random_choice))
