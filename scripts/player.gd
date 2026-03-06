extends CharacterBody2D

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

const SPEED = 300.0
const JUMP_VELOCITY = -500.0
const JUMP_CUT = 0.4
const WALL_JUMP_VELOCITY_X = 350.0
const WALL_JUMP_VELOCITY_Y = -450.0
const WALL_JUMP_LOCK_TIME = 0.15
const AIR_ACCELERATION = 60.0
const ONE_WAY_PLATFORM_LAYER = 2

var wall_jump_timer := 0.0
var can_double_jump := false
var drop_timer := 0.0	

func _physics_process(delta: float) -> void:
	var on_wall = is_on_wall_only()

	# Count down wall jump lock
	if wall_jump_timer > 0:
		wall_jump_timer -= delta

# Drop through one-way platform
	if Input.is_action_just_pressed("down"):
		drop_timer = 0.4
		set_collision_mask_value(ONE_WAY_PLATFORM_LAYER, false)
		position.y += 10
		velocity.y = maxf(velocity.y, 120.0)

	# Count down drop timer
	if drop_timer > 0:
		drop_timer -= delta
		set_collision_mask_value(ONE_WAY_PLATFORM_LAYER, false)
	else:
		set_collision_mask_value(ONE_WAY_PLATFORM_LAYER, true)

	# Reset double jump when landing or grabbing wall
	if is_on_floor() or on_wall:
		can_double_jump = true

	# Add horizontal animations
	if velocity.x > 1 or velocity.x < -1:
		animated_sprite_2d.animation = "run"
	else:
		animated_sprite_2d.animation = "idle"
	# Add vertical animations
	if velocity.y < -1:
		animated_sprite_2d.animation = "jump"
	elif velocity.y > 1:
		animated_sprite_2d.animation = "fall"
	# Wall hold animation
	if on_wall and not is_on_floor():
		animated_sprite_2d.animation = "wall_jump"
		if get_wall_normal().x > 0:
			animated_sprite_2d.flip_h = true
		else:
			animated_sprite_2d.flip_h = false

	# Add the gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle floor jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		can_double_jump = true

	# Handle wall jump
	if Input.is_action_just_pressed("jump") and on_wall and not is_on_floor():
		velocity.x = get_wall_normal().x * WALL_JUMP_VELOCITY_X
		velocity.y = WALL_JUMP_VELOCITY_Y
		wall_jump_timer = WALL_JUMP_LOCK_TIME
		can_double_jump = true
		animated_sprite_2d.flip_h = get_wall_normal().x < 0

	# Handle double jump
	elif Input.is_action_just_pressed("jump") and not is_on_floor() and not on_wall and can_double_jump:
		velocity.y = JUMP_VELOCITY
		can_double_jump = false
		animated_sprite_2d.animation = "double_jump"

	# Cut jump short if button released early
	if Input.is_action_just_released("jump") and velocity.y < 0:
		velocity.y *= JUMP_CUT

	# Get the input direction and handle the movement/deceleration
	var direction := Input.get_axis("left", "right")
	if wall_jump_timer <= 0:
		if is_on_floor():
			# On ground: instant speed change
			if direction:
				velocity.x = direction * SPEED
			else:
				velocity.x = move_toward(velocity.x, 0, SPEED)
		else:
			# In air: gradually accelerate/decelerate
			if direction:
				velocity.x = move_toward(velocity.x, direction * SPEED, AIR_ACCELERATION)
			else:
				velocity.x = move_toward(velocity.x, 0, AIR_ACCELERATION)
	move_and_slide()

	# Face left and right (only when on floor to not conflict with wall animation)
	if is_on_floor():
		if direction == 1.0:
			animated_sprite_2d.flip_h = false
		elif direction == -1.0:
			animated_sprite_2d.flip_h = true
