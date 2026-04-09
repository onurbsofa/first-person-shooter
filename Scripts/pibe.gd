# Body nodes
extends CharacterBody3D
@onready var cabeza = $NEK/cabeza
@onready var nek = $NEK
@onready var camera_3d = $NEK/cabeza/ojos/Camera3D
@onready var ojos = $NEK/cabeza/ojos
@onready var standing_collision_shape_3d = $StandingCollisionShape3D
@onready var crunching_collision_shape_3d_2 = $CrunchingCollisionShape3D2
@onready var ray_cast_3d = $RayCast3D
@onready var animation_player = $NEK/cabeza/ojos/AnimationPlayer

# States flags
var walking = false
var sprinting = false
var crunching = false
var free_looking = false
var sliding = false



#Speeds
var current_speed = 5.0
const walking_speed = 5.0
const running_speed = 8.0
const crunching_speed = 3.0

var lerp_speed = 10.0
var air_lerp_speed = 3.0

const jump_velocity = 4.5
var crunch_depth = -0.5

var direction = Vector3.ZERO
const mouse_sensibility = 0.25

var free_look_tilt_amount = 8

var last_velocity= Vector3.ZERO

var sliding_timer = 0.0
var sliding_timer_max = 1.0
var slide_vector = Vector2.ZERO
var slide_velocity = 10.0

const head_bobbing_sprinting_speed = 22.0
const head_bobbing_walking_speed = 14.0
const head_bobbing_crouching_speed = 22.0

const head_bobbing_sprinting_intensity = 0.2
const head_bobbing_walking_intensity = 0.1
const head_bobbing_crouching_intensity = 0.05

var head_bobbing_vector = Vector2.ZERO
var head_bobbing_index = 0.0
var head_bobbing_current_intensity = 0.0

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
func _input(event):
	#Handle mouseRotation
	if event is InputEventMouseMotion:
		if free_looking:
			nek.rotate_y(deg_to_rad(-event.relative.x * mouse_sensibility))
			nek.rotation.y = clamp(nek.rotation.y,deg_to_rad(-120),deg_to_rad(120))
		else:
			rotate_y(deg_to_rad(-event.relative.x * mouse_sensibility))
		cabeza.rotate_x(deg_to_rad(-event.relative.y * mouse_sensibility))
		cabeza.rotation.x = clamp(cabeza.rotation.x,deg_to_rad(-89),deg_to_rad(89))

func _physics_process(delta):
		# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir = Input.get_vector("Izquierda", "Derecha", "Adelante", "Atras")
	
	
	# Handle movment
	if Input.is_action_pressed("Agacharte") || sliding:
		current_speed = lerp(current_speed,crunching_speed,delta*lerp_speed) 
		cabeza.position.y = lerp(cabeza.position.y,crunch_depth,delta*lerp_speed)
		# crunching state
		
		standing_collision_shape_3d.disabled = true
		crunching_collision_shape_3d_2.disabled = false
		
		#slide begin logic
		if sprinting && input_dir != Vector2.ZERO:
			sliding = true
			sliding_timer = sliding_timer_max
			slide_vector = input_dir
			free_looking = true
			print("sBegin")
		
		walking = false
		sprinting = false
		crunching = true
		
	elif!ray_cast_3d.is_colliding():
		# standing state
		walking = false
		sprinting = false
		crunching = false
		crunching_collision_shape_3d_2.disabled = true
		standing_collision_shape_3d.disabled = false
		cabeza.position.y =  lerp(cabeza.position.y,0.0,delta*lerp_speed)
		
		if Input.is_action_pressed("Correr"):
			#sprinting
			current_speed = lerp(current_speed,running_speed,delta*lerp_speed) 
			walking = false
			sprinting = true
			crunching = false
			
		else:
			#walking
			current_speed =lerp(current_speed,walking_speed,delta*lerp_speed) 
			
			walking = true
			sprinting = false
			crunching = false
			
	#handle freeloking
	if Input.is_action_pressed("Free_looking") || sliding:
		free_looking = true
		if sliding:
			ojos.rotation.z = lerp(ojos.rotation.z,  -deg_to_rad(7.0), delta*lerp_speed)
		else:
			ojos.rotation.z = -deg_to_rad(nek.rotation.y*free_look_tilt_amount)
	else:
		free_looking = false
		nek.rotation.y = lerp(nek.rotation.y,0.0,delta*lerp_speed)
		ojos.rotation.z = lerp(ojos.rotation.z,0.0,delta*lerp_speed)
	
	# handle sliding
	if sliding:
		sliding_timer -= delta
		if sliding_timer <= 0:
			sliding = false
			print("sEnd")
			free_looking = false
	#handle haedbob
	if sprinting:
		head_bobbing_current_intensity = head_bobbing_sprinting_intensity
		head_bobbing_index += head_bobbing_sprinting_speed*delta
	elif walking:
		head_bobbing_current_intensity = head_bobbing_walking_intensity
		head_bobbing_index += head_bobbing_walking_speed*delta
	elif crunching:
		head_bobbing_current_intensity = head_bobbing_crouching_intensity
		head_bobbing_index += head_bobbing_crouching_speed*delta
	
	if is_on_floor() && !sliding && input_dir != Vector2.ZERO:
		head_bobbing_vector.y = sin(head_bobbing_index)
		head_bobbing_vector.x = sin(head_bobbing_index/2)+0.5
		
		ojos.position.y = lerp(ojos.position.y, head_bobbing_vector.y*(head_bobbing_current_intensity/2.0),delta*lerp_speed)
		ojos.position.x = lerp(ojos.position.x, head_bobbing_vector.x*head_bobbing_current_intensity,delta*lerp_speed)
	else:
		ojos.position.y = lerp(ojos.position.y,0.0,delta*lerp_speed)
		ojos.position.x = lerp(ojos.position.x,0.0,delta*lerp_speed)
		
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle jump.
	if Input.is_action_pressed("Saltar") and is_on_floor():
		velocity.y = jump_velocity
		sliding = false
		animation_player.play("salto")
		

	# Handle landing
	if is_on_floor():
		if last_velocity.y < -10.0:
			animation_player.play("rodar")
		elif last_velocity.y < -0.4:
			animation_player.play("aterrizar")

	if is_on_floor():
		direction = lerp(direction,(transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(),delta*lerp_speed)
	else:
		if input_dir != Vector2.ZERO:
			direction = lerp(direction,(transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(),delta*air_lerp_speed)
	if sliding:
		direction = (transform.basis * Vector3(slide_vector.x,0,slide_vector.y)).normalized()
		current_speed = direction.x * (sliding_timer + 0.1) * slide_velocity

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	last_velocity = velocity
	move_and_slide()
	
