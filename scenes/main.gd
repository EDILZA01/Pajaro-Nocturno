extends Node

@export var pipe_scene : PackedScene

var game_running : bool
var game_over : bool
var scroll
var score
const SCROLL_SPEED : int = 4
var screen_size : Vector2i
var ground_height : int
var pipes : Array
const PIPE_DELAY : int = 100
const PIPE_RANGE : int = 200

# Called when the node enters the scene tree for the first time.
func _ready():
	screen_size = get_window().size
	ground_height = $Ground.get_node("Sprite2D").texture.get_height()
	new_game()

func new_game():
	# Reiniciar variables
	game_running = false
	game_over = false
	score = 0
	scroll = 0
	
	# --- CAMBIOS AQUÍ ---
	$ScoreLabel.text = "PUNTAJE: " + str(score)
	$ScoreLabel.modulate = Color.WHITE # Asegurar que es blanco
	$GameOver.hide()
	
	# Asegurar que empieza de NOCHE (Luz prendida, Mundo oscuro)
	$Bird/PointLight2D.enabled = true
	$CanvasModulate.visible = true 
	# --------------------
	
	get_tree().call_group("pipes", "queue_free")
	pipes.clear()
	generate_pipes()
	$Bird.reset()
	
func _input(event):
	if game_over == false:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				if game_running == false:
					start_game()
				else:
					if $Bird.flying:
						$Bird.flap()
						check_top()

func start_game():
	game_running = true
	$Bird.flying = true
	$Bird.flap()
	#start pipe timer
	$PipeTimer.start()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	if game_running:
		scroll += SCROLL_SPEED
		#reset scroll
		if scroll >= screen_size.x:
			scroll = 0
		#move ground node
		$Ground.position.x = -scroll
		#move pipes
		for pipe in pipes:
			pipe.position.x -= SCROLL_SPEED


func _on_pipe_timer_timeout():
	generate_pipes()
	
func generate_pipes():
	var pipe = pipe_scene.instantiate()
	pipe.position.x = screen_size.x + PIPE_DELAY
	pipe.position.y = (screen_size.y - ground_height) / 2  + randi_range(-PIPE_RANGE, PIPE_RANGE)
	pipe.hit.connect(bird_hit)
	pipe.scored.connect(scored)
	add_child(pipe)
	pipes.append(pipe)
	
func scored():
	score += 1
	$ScoreLabel.text = "PUNTAJE: " + str(score)
	
	# --- ETAPA 1: Primer amanecer tranquilo (Punto 5 a 11) ---
	if score == 5:
		$CanvasModulate.visible = false # Día
		$Bird/PointLight2D.enabled = false
	elif score == 11:
		$CanvasModulate.visible = true  # Noche
		$Bird/PointLight2D.enabled = true
		
	# --- ETAPA 2: EL EVENTO "RÁFAGA DE DÍA" (Punto 15 a 20) ---
	# Al llegar a 15, activamos día y velocidad juntos.
	elif score == 15:
		# 1. Se hace de DÍA
		$CanvasModulate.visible = false
		$Bird/PointLight2D.enabled = false
		# 2. Se acelera el timer
		$PipeTimer.wait_time = 1.5  
		$PipeTimer.start()
		
	# ALIVIO (Al cruzar el tubo 20, se acaba el evento)
	elif score == 20:
		# 1. Vuelve la NOCHE
		$CanvasModulate.visible = true
		$Bird/PointLight2D.enabled = true
		# 2. Velocidad normal
		$PipeTimer.wait_time = 3.0  
		$PipeTimer.start()
		
	# --- ETAPA 3: Aceleración progresiva (Punto 21 en adelante) ---
	elif score > 20:
		# A partir de aquí, cada punto acelera un poquito más la noche
		if $PipeTimer.wait_time > 1.0:
			$PipeTimer.wait_time -= 0.1
			$PipeTimer.start()
func check_top():
	if $Bird.position.y < 0:
		$Bird.falling = true
		stop_game()

func stop_game():
	$PipeTimer.stop()
	$GameOver.show()
	$Bird.flying = false
	game_running = false
	game_over = true
	
func bird_hit():
	$Bird.falling = true
	stop_game()

func _on_ground_hit():
	$Bird.falling = false
	stop_game()

func _on_game_over_restart():
	new_game()
