extends CharacterBody3D

var main: Node3D
var cam: Camera3D
var torch: SpotLight3D
var ray: RayCast3D
var joystick_center := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var look_last := Vector2.ZERO
var move_vec := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var torch_on := true
var sprint := false
var bob_time := 0.0

const WALK_SPEED := 4.0
const SPRINT_SPEED := 5.8
const GRAVITY := 18.0
const LOOK_SENS := 0.0045

func _ready() -> void:
var cs := CollisionShape3D.new()
var cap := CapsuleShape3D.new()
cap.radius = 0.4
cap.height = 1.7
cs.shape = cap
cs.position.y = 0.85
add_child(cs)

cam = Camera3D.new()
cam.position = Vector3(0, 1.55, 0)
cam.fov = 75.0
add_child(cam)

torch = SpotLight3D.new()
torch.spot_range = 18.0
torch.spot_angle = 32.0
torch.light_energy = 4.0
torch.light_color = Color(1.0, 0.96, 0.85)
torch.shadow_enabled = false
cam.add_child(torch)

ray = RayCast3D.new()
ray.target_position = Vector3(0, 0, -2.6)
ray.collide_with_areas = true
ray.collide_with_bodies = true
cam.add_child(ray)

_build_touch_ui()

func _build_touch_ui() -> void:
var layer := CanvasLayer.new()
add_child(layer)

var interact := Button.new()
interact.text = "✋ OLISH"
interact.position = Vector2(1040, 560)
interact.size = Vector2(180, 90)
interact.pressed.connect(_on_interact)
layer.add_child(interact)

var torch_btn := Button.new()
torch_btn.text = "🔦 CHIROQ"
torch_btn.position = Vector2(860, 560)
torch_btn.size = Vector2(160, 90)
torch_btn.pressed.connect(_toggle_torch)
layer.add_child(torch_btn)

var sprint_btn := Button.new()
sprint_btn.text = "🏃 YUGURISH"
sprint_btn.position = Vector2(860, 450)
sprint_btn.size = Vector2(160, 90)
sprint_btn.pressed.connect(func(): sprint = not sprint)
layer.add_child(sprint_btn)

# Virtual joystick fon belgisi
var stick_bg := ColorRect.new()
stick_bg.color = Color(1, 1, 1, 0.12)
stick_bg.position = Vector2(80, 500)
stick_bg.size = Vector2(180, 180)
stick_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
layer.add_child(stick_bg)
joystick_center = Vector2(170, 590)

func _on_interact() -> void:
if ray.is_colliding():
var col := ray.get_collider()
if col and col.has_meta("interact_type"):
var t = col.get_meta("interact_type")
if t == "pickup":
main.pickup_item(col.get_meta("item_id"))
elif t == "door":
main.try_open_door()

func _toggle_torch() -> void:
torch_on = not torch_on
torch.visible = torch_on

func _unhandled_input(event: InputEvent) -> void:
if event is InputEventScreenTouch:
if event.pressed:
if event.position.x < 420 and event.position.y > 320 and joystick_touch == -1:
joystick_touch = event.index
joystick_center = event.position
elif event.position.x >= 420 and look_touch == -1:
look_touch = event.index
look_last = event.position
else:
if event.index == joystick_touch:
joystick_touch = -1
move_vec = Vector2.ZERO
elif event.index == look_touch:
look_touch = -1
elif event is InputEventScreenDrag:
if event.index == joystick_touch:
var d: Vector2 = (event.position - joystick_center) / 70.0
move_vec = d.limit_length(1.0)
elif event.index == look_touch:
var delta: Vector2 = event.position - look_last
look_last = event.position
yaw -= delta.x * LOOK_SENS
pitch = clamp(pitch - delta.y * LOOK_SENS, -1.2, 1.2)
rotation.y = yaw
cam.rotation.x = pitch

func _physics_process(delta: float) -> void:
# Klaviatura bilan sinash uchun ham ishlaydi
var kb := Vector2.ZERO
if Input.is_key_pressed(KEY_W): kb.y -= 1
if Input.is_key_pressed(KEY_S): kb.y += 1
if Input.is_key_pressed(KEY_A): kb.x -= 1
if Input.is_key_pressed(KEY_D): kb.x += 1
var mv := move_vec if move_vec.length() > 0.05 else kb
var speed := SPRINT_SPEED if sprint else WALK_SPEED

var dir := (transform.basis * Vector3(mv.x, 0, mv.y)).normalized()
velocity.x = dir.x * speed
velocity.z = dir.z * speed
if not is_on_floor():
velocity.y -= GRAVITY * delta
else:
velocity.y = 0
move_and_slide()

# Yurishda kamera tebranishi
if dir.length() > 0.1 and is_on_floor():
bob_time += delta * (10.0 if sprint else 7.0)
cam.position.y = 1.55 + sin(bob_time) * 0.04
else:
cam.position.y = lerp(cam.position.y, 1.55, delta * 8.0)
