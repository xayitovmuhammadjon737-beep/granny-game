extends Node3D

const GRID_W := 21
const GRID_H := 21
const CELL := 2.5

var grid: Array = []
var player: CharacterBody3D
var granny: CharacterBody3D
var hud_day: Label
var hud_msg: Label
var hud_inv: Label
var hud_chase: Label
var days_left := 5
var inventory := {"key": false, "crowbar": false}
var game_over := false
var won := false
var door_node: Area3D
var items := {}

func _ready() -> void:
randomize()
_build_environment()
_init_grid()
_build_house()
_spawn_player()
_spawn_items()
_spawn_door()
_spawn_granny()
_build_ui()

func _build_environment() -> void:
var env := Environment.new()
env.background_mode = Environment.BG_COLOR
env.background_color = Color(0.02, 0.02, 0.04)
env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
env.ambient_light_color = Color(0.12, 0.12, 0.16)
env.ambient_light_energy = 0.5
env.fog_enabled = true
env.fog_light_color = Color(0.05, 0.05, 0.08)
env.fog_density = 0.028
var we := WorldEnvironment.new()
we.environment = env
add_child(we)

func _init_grid() -> void:
grid.clear()
for x in GRID_W:
var col := []
for z in GRID_H:
col.append(1 if (x == 0 or x == GRID_W - 1 or z == 0 or z == GRID_H - 1) else 0)
grid.append(col)

# Ichki devorlar (labirint / xonalar)
for z in range(4, 17):
grid[7][z] = 1
grid[13][z] = 1
for x in range(2, 19):
grid[x][4] = 1
grid[x][16] = 1

# Eshik teshiklari (o'tish joylari)
for z in [6, 10, 14]:
grid[7][z] = 0
grid[13][z] = 0
for x in [4, 10, 16]:
grid[x][4] = 0
grid[x][16] = 0
grid[10][19] = 0 # Asosiy qochish eshigi teshigi (janubda)

# Xonalar ichida to'siqlar
grid[4][7] = 1; grid[4][8] = 1
grid[16][12] = 1; grid[16][13] = 1

func cell_to_world(cx: int, cz: int, y: float = 0.0) -> Vector3:
return Vector3((cx - GRID_W / 2.0 + 0.5) * CELL, y, (cz - GRID_H / 2.0 + 0.5) * CELL)

func world_to_cell(pos: Vector3) -> Vector2i:
var cx := int(round(pos.x / CELL + GRID_W / 2.0 - 0.5))
var cz := int(round(pos.z / CELL + GRID_H / 2.0 - 0.5))
return Vector2i(clamp(cx, 0, GRID_W - 1), clamp(cz, 0, GRID_H - 1))

func _make_box(pos: Vector3, size: Vector3, col: Color, collision: bool = true, emissive: float = 0.0) -> Node3D:
var root := Node3D.new()
root.position = pos
if collision:
var sb := StaticBody3D.new()
var cs := CollisionShape3D.new()
var shape := BoxShape3D.new()
shape.size = size
cs.shape = shape
sb.add_child(cs)
root.add_child(sb)
var mi := MeshInstance3D.new()
var bm := BoxMesh.new()
bm.size = size
mi.mesh = bm
var mat := StandardMaterial3D.new()
mat.albedo_color = col
mat.roughness = 0.9
if emissive > 0.0:
mat.emission_enabled = true
mat.emission = col
mat.emission_energy_multiplier = emissive
mi.material_override = mat
root.add_child(mi)
add_child(root)
return root

func _build_house() -> void:
# Pol va Shift
var floor_mesh := MeshInstance3D.new()
var fbm := BoxMesh.new()
fbm.size = Vector3(GRID_W * CELL, 0.2, GRID_H * CELL)
floor_mesh.mesh = fbm
floor_mesh.position = Vector3(0, -0.1, 0)
var fmat := StandardMaterial3D.new()
fmat.albedo_color = Color(0.16, 0.11, 0.08)
floor_mesh.material_override = fmat
add_child(floor_mesh)

var ceil_mesh := MeshInstance3D.new()
var cbm := BoxMesh.new()
cbm.size = Vector3(GRID_W * CELL, 0.2, GRID_H * CELL)
ceil_mesh.mesh = cbm
ceil_mesh.position = Vector3(0, 3.1, 0)
var cmat := StandardMaterial3D.new()
cmat.albedo_color = Color(0.08, 0.08, 0.1)
ceil_mesh.material_override = cmat
add_child(ceil_mesh)

for x in GRID_W:
for z in GRID_H:
if grid[x][z] == 1:
_make_box(cell_to_world(x, z, 1.5), Vector3(CELL, 3.0, CELL), Color(0.22, 0.2, 0.19))

# Bir nechta qizil xira chiroqlar (qo‘rqinchli muhit)
for pos in [Vector3(-12, 2.7, -10), Vector3(12, 2.7, -10), Vector3(0, 2.7, 5)]:
var l := OmniLight3D.new()
l.position = pos
l.light_color = Color(0.8, 0.15, 0.15)
l.light_energy = 1.5
l.omni_range = 14.0
add_child(l)

func _spawn_player() -> void:
player = preload("res://scripts/player.gd").new()
player.position = cell_to_world(10, 17, 1.2)
player.main = self
add_child(player)

func _make_item(cx: int, cz: int, id: String, label: String, col: Color) -> void:
var area := Area3D.new()
area.position = cell_to_world(cx, cz, 0.8)
area.set_meta("interact_type", "pickup")
area.set_meta("item_id", id)
area.set_meta("label", label)

var cs := CollisionShape3D.new()
var sph := SphereShape3D.new()
sph.radius = 0.6
cs.shape = sph
area.add_child(cs)

var mi := MeshInstance3D.new()
var mesh := CylinderMesh.new()
mesh.top_radius = 0.18
mesh.bottom_radius = 0.18
mesh.height = 0.55
mi.mesh = mesh
var mat := StandardMaterial3D.new()
mat.albedo_color = col
mat.emission_enabled = true
mat.emission = col
mat.emission_energy_multiplier = 2.0
mi.material_override = mat
area.add_child(mi)
add_child(area)
items[id] = {"node": area, "base_y": 0.8, "time": randf() * 6.0}

func _spawn_items() -> void:
_make_item(3, 10, "key", "🔑 Kalit", Color(1.0, 0.85, 0.1))
_make_item(17, 10, "crowbar", "🔨 Lom", Color(0.7, 0.8, 1.0))

func _spawn_door() -> void:
door_node = Area3D.new()
door_node.position = cell_to_world(10, 19, 1.2)
door_node.set_meta("interact_type", "door")

var cs := CollisionShape3D.new()
var box := BoxShape3D.new()
box.size = Vector3(2.2, 2.4, 0.5)
cs.shape = box
door_node.add_child(cs)

var mi := MeshInstance3D.new()
var dm := BoxMesh.new()
dm.size = Vector3(2.0, 2.3, 0.3)
mi.mesh = dm
var dmat := StandardMaterial3D.new()
dmat.albedo_color = Color(0.7, 0.1, 0.1)
dmat.emission_enabled = true
dmat.emission = Color(0.5, 0.05, 0.05)
dmat.emission_energy_multiplier = 1.2
mi.material_override = dmat
door_node.add_child(mi)
add_child(door_node)

func _spawn_granny() -> void:
granny = preload("res://scripts/granny.gd").new()
granny.position = cell_to_world(10, 2, 1.1)
granny.main = self
granny.player = player
add_child(granny)

func _build_ui() -> void:
var layer := CanvasLayer.new()
add_child(layer)

var top := Label.new()
top.position = Vector2(24, 20)
top.add_theme_font_size_override("font_size", 24)
hud_day = top
layer.add_child(top)

var inv := Label.new()
inv.position = Vector2(24, 60)
inv.add_theme_font_size_override("font_size", 20)
hud_inv = inv
layer.add_child(inv)

var msg := Label.new()
msg.position = Vector2(24, 110)
msg.add_theme_font_size_override("font_size", 22)
msg.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
hud_msg = msg
layer.add_child(msg)

var chase := Label.new()
chase.set_anchors_preset(Control.PRESET_CENTER_TOP)
chase.position = Vector2(420, 20)
chase.add_theme_font_size_override("font_size", 26)
chase.add_theme_color_override("font_color", Color(1, 0.1, 0.1))
hud_chase = chase
layer.add_child(chase)

_update_hud()

func _update_hud() -> void:
if not hud_day:
return
hud_day.text = "🌙 Kun: %d / 5" % days_left
var k := "✅" if inventory["key"] else "❌"
var c := "✅" if inventory["crowbar"] else "❌"
hud_inv.text = "Buyumlar: 🔑 Kalit [%s]  🔨 Lom [%s]" % [k, c]

func _process(delta: float) -> void:
for id in items:
var it = items[id]
if is_instance_valid(it["node"]) and not it["node"].visible:
continue
it["time"] += delta
if is_instance_valid(it["node"]):
it["node"].position.y = it["base_y"] + sin(it["time"] * 2.5) * 0.15
it["node"].rotate_y(delta * 1.8)

if granny and is_instance_valid(granny):
hud_chase.text = "⚠️ GRANNY ORQANGDA! QOCH!" if granny.chasing else ""

func pickup_item(id: String) -> void:
if inventory.get(id, false):
return
inventory[id] = true
if items.has(id) and is_instance_valid(items[id]["node"]):
items[id]["node"].queue_free()
_update_hud()
hud_msg.text = "📦 Olindi: " + ("Kalit 🔑" if id == "key" else "Lom 🔨")
get_tree().create_timer(2.5).timeout.connect(func(): if is_instance_valid(hud_msg): hud_msg.text = "")

func try_open_door() -> void:
if game_over or won:
return
if inventory["key"] and inventory["crowbar"]:
won = true
hud_msg.text = "🎉 QOCHIB QUTULDING! G'ALABA!"
hud_chase.text = "🎉 SIZ QOCHIB KETDINGIZ!"
get_tree().paused = true
else:
hud_msg.text = "🔒 Eshik qulflangan! Kalit va Lom kerak."
get_tree().create_timer(2.5).timeout.connect(func(): if is_instance_valid(hud_msg): hud_msg.text = "")

func on_player_caught() -> void:
if game_over or won:
return
days_left -= 1
if days_left <= 0:
game_over = true
hud_chase.text = "💀 GAME OVER — Granny seni ushladi!"
hud_msg.text = "Kunlar tugadi..."
granny.chasing = false
granny.set_physics_process(false)
player.set_physics_process(false)
return
# Xonaga qaytarish
player.velocity = Vector3.ZERO
player.position = cell_to_world(10, 17, 1.2)
player.rotation.y = PI
granny.position = cell_to_world(10, 2, 1.1)
granny.chasing = false
granny.path = []
granny.path_idx = 0
hud_msg.text = "💀 Granny ushladi! Kun qoldi: %d" % days_left
_update_hud()
get_tree().create_timer(2.5).timeout.connect(func(): if is_instance_valid(hud_msg): hud_msg.text = "")

# BFS orqali eng qisqa yo‘lni topish (Granny uchun)
func find_path(start: Vector2i, target: Vector2i) -> Array:
if grid[target.x][target.y] == 1 or grid[start.x][start.y] == 1:
return []
var queue := [start]
var came := {start: start}
var dirs := [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]
var found := false
while queue.size() > 0:
var cur: Vector2i = queue.pop_front()
if cur == target:
found = true
break
for d in dirs:
var nxt: Vector2i = cur + d
if nxt.x >= 0 and nxt.x < GRID_W and nxt.y >= 0 and nxt.y < GRID_H:
if grid[nxt.x][nxt.y] == 0 and not came.has(nxt):
came[nxt] = cur
queue.append(nxt)
if not found:
return []
var path := []
var c := target
while c != start:
path.append(cell_to_world(c.x, c.y, 1.1))
c = came[c]
path.reverse()
return path
