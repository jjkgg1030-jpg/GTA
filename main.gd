extends Node3D

const PLAYER_SCRIPT = preload("res://player.gd")
const HUD_SCRIPT = preload("res://hud.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var world_map_data := {
    "cities": [
        {"name":"Североград", "pos":Vector2(0.78,0.16), "active":true},
        {"name":"Лесной", "pos":Vector2(0.20,0.22), "active":false},
        {"name":"Новотумск", "pos":Vector2(0.88,0.27), "active":false},
        {"name":"Володарск", "pos":Vector2(0.22,0.53), "active":false},
        {"name":"Речногорск", "pos":Vector2(0.76,0.75), "active":false},
        {"name":"Южный", "pos":Vector2(0.49,0.88), "active":false}
    ]
}

func _ready() -> void:
    _make_environment()
    _make_world()
    _make_player()
    _make_hud()

func _make_environment() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.72, 0.76, 0.82)
    e.ambient_light_energy = 0.8
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

func _mat(color: Color, roughness := 1.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    n.mesh = mesh
    n.position = pos
    n.material_override = material
    parent.add_child(n)
    var body := StaticBody3D.new()
    body.position = pos
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    parent.add_child(body)
    return n

func _make_world() -> void:
    var grass := _mat(Color(0.28,0.36,0.25))
    var asphalt := _mat(Color(0.16,0.17,0.18))
    var sidewalk := _mat(Color(0.43,0.43,0.40))
    var concrete := _mat(Color(0.56,0.54,0.49))
    var glass := _mat(Color(0.43,0.55,0.59))
    var roof := _mat(Color(0.25,0.24,0.22))
    _box(self,"Ground",Vector3(0,-0.6,0),Vector3(260,1,260),grass)
    # Road grid: first playable district of Severograd
    _box(self,"MainRoad",Vector3(0,-0.04,0),Vector3(18,0.12,230),asphalt)
    _box(self,"CrossRoad",Vector3(0,0.0,0),Vector3(230,0.14,14),asphalt)
    for z in range(-100,101,20):
        _box(self,"RoadMark",Vector3(0,0.075,z),Vector3(0.25,0.025,7),_mat(Color(0.82,0.80,0.70)))
    # sidewalks
    for side in [-1,1]:
        _box(self,"Sidewalk",Vector3(side*11,0.08,0),Vector3(4,0.3,230),sidewalk)
        _box(self,"Sidewalk",Vector3(0,0.08,side*10),Vector3(230,0.3,3),sidewalk)
    # apartment blocks and low-rise shops
    var rng := RandomNumberGenerator.new()
    rng.seed = 42025
    for x in [-42,-28,28,42]:
        for z in range(-88,89,34):
            var h := rng.randf_range(13,23)
            var w := rng.randf_range(10,13)
            var depth := rng.randf_range(17,23)
            var c := Color(0.55,0.50,0.43) if rng.randf() > 0.5 else Color(0.48,0.53,0.55)
            _box(self,"ApartmentBlock",Vector3(x,h/2,z),Vector3(w,h,depth),_mat(c))
            _box(self,"Roof",Vector3(x,h+0.25,z),Vector3(w+0.3,0.5,depth+0.3),roof)
            # simple facade window strips
            for floor in range(2,int(h/3.2)):
                for win in range(2,5):
                    var wx = x - w*0.36 + win*(w*0.18)
                    _box(self,"Window",Vector3(wx,floor*3.0,z-depth/2-0.08),Vector3(0.9,1.1,0.12),glass)
    # trees as trunks + foliage along sidewalks
    var trunkmat := _mat(Color(0.25,0.17,0.11))
    var leafmat := _mat(Color(0.18,0.29,0.16))
    for side in [-1,1]:
        for z in range(-100,101,16):
            var trunk := MeshInstance3D.new()
            var cm := CylinderMesh.new()
            cm.top_radius=0.22
            cm.bottom_radius=0.32
            cm.height=3.0
            trunk.mesh=cm
            trunk.position=Vector3(side*15,1.5,z)
            trunk.material_override=trunkmat
            add_child(trunk)
            var crown := MeshInstance3D.new()
            var sm := SphereMesh.new()
            sm.radius=2.0
            sm.height=4.0
            crown.mesh=sm
            crown.position=Vector3(side*15,4.0,z)
            crown.material_override=leafmat
            add_child(crown)
    # small park / water feature
    _box(self,"ParkGreen",Vector3(66,-0.05,48),Vector3(45,0.1,55),_mat(Color(0.22,0.34,0.20)))
    _box(self,"Pond",Vector3(66,0.02,48),Vector3(17,0.12,12),_mat(Color(0.12,0.28,0.38),0.25))
    # street lamps
    for z in range(-90,91,30):
        for side in [-1,1]:
            var pole := MeshInstance3D.new()
            var cyl := CylinderMesh.new()
            cyl.top_radius=0.08
            cyl.bottom_radius=0.12
            cyl.height=6.0
            pole.mesh=cyl
            pole.position=Vector3(side*9.2,3,z)
            pole.material_override=_mat(Color(0.20,0.20,0.19))
            add_child(pole)

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(3,1,18)
    add_child(player)

func _make_hud() -> void:
    hud = CanvasLayer.new()
    hud.set_script(HUD_SCRIPT)
    hud.set("player",player)
    hud.set("map_data",world_map_data)
    add_child(hud)
