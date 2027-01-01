extends CharacterBody3D

var main: Node3D
var player: CharacterBody3D
var chasing := false
var path: Array = []
var path_idx := 0
var repath_timer := 0.0
var patrol_target := Vector2i(10, 8)
var sight_ray: RayCast3D

const PATROL_SPEED := 2.2
const CHASE_SPEED := 4.3
const VISION_RANGE := 14.0

func _ready() -> void:
var cs := CollisionShape3D.new()
var cap := CapsuleShape3D.new()
cap.radius = 0.42
cap.height = 1.85
cs.shape = cap
cs.position.y = 0.92
add_child(cs)

# Tana (qora ko'ylak)
_add_box_mesh(Vector3(0, 0.85, 0), Vector3(0.65, 1.15, 0.45), Color(0.12, 0.12, 0.14), 0.0)
# Bosh (oqish kulrang)
_add_box_mesh(Vector3(0, 1.65, 0), Vector3(0.45, 0.48, 0.45), Color(0.82, 0.78, 0.75), 0.1)
# Qizil yonayotgan ko'zlar
_add_box_mesh(Vector3(-0.11, 1.7, 0.24), Vector3(0.08, 0.05, 0.05), Color(1.0, 0.05, 0.05), 5.0)
_add_box_mesh(Vector3(0.11, 1.7, 0.24), Vector3(0.08, 0.05, 0.05), Color(1.0, 0.05, 0.05), 5.0)

sight_ray = RayCast3D.new()
sight_ray.position = Vector3(0, 1.65, 0)
sight_ray.target_position = Vector3(0, 0, -VISION_RANGE)
sight_ray.collision_mask = 1
add_child(sight_ray)

func _add_box_mesh(pos: Vector3, size: Vector3, col: Color, emis: float) -> void:
var mi := MeshInstance3D.new()
var bm := BoxMesh.new()
bm.size = size
mi.mesh = bm
mi.position = pos
var mat := StandardMaterial3D.new()
mat.albedo_color = col
if emis > 0.0:
mat.emission_enabled = true
mat.emission = col
mat.emission_energy_multiplier = emis
mi.material_override = mat
add_child(mi)

func _can_see_player() -> bool:
if not player:
return false
var to_p := player.global_position - global_position
var dist := to_p.length()
if dist > VISION_RANGE:
return false
var dir := to_p.normalized()
var space := get_world_3d().direct_space_state
var q := PhysicsRayQueryParameters3D.create(
global_position + Vector3(0, 1.5, 0),
player.global_position + Vector3(0, 1.2, 0)
)
q.exclude = [get_rid()]
var hit := space.intersect_ray(q)
if hit.is_empty():
return true
return hit.collider == player

func _physics_process(delta: float) -> void:
if not main or not player:
return
var dist := global_position.distance_to(player.global_position)

# Ko'rish yoki eshitish (yugursa uzoqroqdan eshitadi)
var hears := dist < 7.5 or (player.sprint and dist < 12.5)
if _can_see_player() or hears:
chasing = true
elif chasing and dist > 17.0:
chasing = false

# Ushladi
if dist < 1.35:
main.on_player_caught()
return

repath_timer -= delta
if repath_timer <= 0.0:
repath_timer = 0.35 if chasing else 1.0
var my_cell: Vector2i = main.world_to_cell(global_position)
var target_cell: Vector2i
if chasing:
target_cell = main.world_to_cell(player.global_position)
else:
if path_idx >= path.size() or path.is_empty():
patrol_target = Vector2i(randi_range(2, 18), randi_range(2, 15))
while main.grid[patrol_target.x][patrol_target.y] == 1:
patrol_target = Vector2i(randi_range(2, 18), randi_range(2, 15))
target_cell = patrol_target
path = main.find_path(my_cell, target_cell)
path_idx = 0

var speed := CHASE_SPEED if chasing else PATROL_SPEED
if path_idx < path.size():
var target_pos: Vector3 = path[path_idx]
var flat_dir := Vector3(target_pos.x - global_position.x, 0, target_pos.z - global_position.z)
if flat_dir.length() < 0.5:
path_idx += 1
else:
flat_dir = flat_dir.normalized()
velocity.x = flat_dir.x * speed
velocity.z = flat_dir.z * speed
look_at(Vector3(target_pos.x, global_position.y, target_pos.z), Vector3.UP)
else:
velocity.x = 0
velocity.z = 0

if not is_on_floor():
velocity.y -= 16.0 * delta
else:
velocity.y = 0
move_and_slide()
