extends Node3D

const PLAYER_SCRIPT = preload("res://player.gd")
const HUD_SCRIPT = preload("res://hud.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var time_of_day := 0.0
var traffic: Array[Node3D] = []
var pedestrians: Array[Node3D] = []
var traffic_data: Array[Dictionary] = []
var pedestrian_data: Array[Dictionary] = []

var world_map_data := {
    "cities": [
        {"name":"Североград", "pos":Vector2(0.52,0.12), "active":true},
        {"name":"Лесной", "pos":Vector2(0.20,0.22), "active":false},
        {"name":"Новотумск", "pos":Vector2(0.88,0.27), "active":false},
        {"name":"Володарск", "pos":Vector2(0.22,0.53), "active":false},
        {"name":"Речногорск", "pos":Vector2(0.76,0.75), "active":false},
        {"name":"Южный", "pos":Vector2(0.49,0.88), "active":false}
    ]
}

func _ready() -> void:
    _make_environment()
    _make_terrain()
    _make_roads()
    _make_districts()
    _make_landmarks()
    _make_greenery()
    _make_street_furniture()
    _make_traffic()
    _make_pedestrians()
    _make_player()
    _make_hud()

func _process(delta: float) -> void:
    time_of_day += delta
    for i in range(traffic.size()):
        var car := traffic[i]
        var d: Dictionary = traffic_data[i]
        car.position.x += float(d["speed"]) * delta
        if car.position.x > 455.0:
            car.position.x = -455.0
    for i in range(pedestrians.size()):
        var person := pedestrians[i]
        var d: Dictionary = pedestrian_data[i]
        d["phase"] = float(d["phase"]) + delta * float(d["speed"])
        person.position.x = float(d["origin_x"]) + sin(float(d["phase"])) * float(d["range"])
        person.rotation.y = 0.0 if cos(float(d["phase"])) > 0.0 else PI
        pedestrian_data[i] = d

func _material(color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box_mesh(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, material: Material, collision := false) -> MeshInstance3D:
    var mesh_node := MeshInstance3D.new()
    mesh_node.name = node_name
    var box_mesh := BoxMesh.new()
    box_mesh.size = size
    mesh_node.mesh = box_mesh
    mesh_node.position = pos
    mesh_node.material_override = material
    parent.add_child(mesh_node)
    if collision:
        var body := StaticBody3D.new()
        body.name = node_name + "Collision"
        body.position = pos
        var shape_node := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        shape_node.shape = shape
        body.add_child(shape_node)
        parent.add_child(body)
    return mesh_node

func _cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.name = node_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius * 0.85
    mesh.bottom_radius = radius
    mesh.height = height
    n.mesh = mesh
    n.position = pos
    n.material_override = material
    parent.add_child(n)
    return n

func _make_environment() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.68, 0.73, 0.78)
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env_node.environment = env
    add_child(env_node)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

func _make_terrain() -> void:
    var grass := _material(Color(0.25, 0.34, 0.23))
    _box_mesh(self, "SeverogradGround", Vector3(0, -0.75, 0), Vector3(1000, 1.5, 1000), grass, true)
    var water := _material(Color(0.10, 0.25, 0.32), 0.22, 0.12)
    # Озёрная зона к северо-западу от городской застройки.
    _box_mesh(self, "NorthwestLake", Vector3(-365, 0.02, -365), Vector3(290, 0.22, 190), water)
    _box_mesh(self, "LakeInlet", Vector3(-230, 0.02, -255), Vector3(180, 0.20, 70), water)
    # Небольшая река вдоль южной окраины.
    _box_mesh(self, "SouthRiver", Vector3(80, 0.02, 430), Vector3(920, 0.22, 48), water)

func _road(x: float, z: float, width: float, length: float, horizontal: bool, material: Material) -> void:
    var size := Vector3(length, 0.16, width) if horizontal else Vector3(width, 0.16, length)
    _box_mesh(self, "AsphaltRoad", Vector3(x, -0.04, z), size, material)
    var line_mat := _material(Color(0.78, 0.75, 0.64))
    if horizontal:
        for mark_x in range(-440, 441, 32):
            _box_mesh(self, "RoadCenterDash", Vector3(float(mark_x), 0.055, z), Vector3(13, 0.025, 0.24), line_mat)
    else:
        for mark_z in range(-440, 441, 32):
            _box_mesh(self, "RoadCenterDash", Vector3(x, 0.055, float(mark_z)), Vector3(0.24, 0.025, 13), line_mat)

func _make_roads() -> void:
    var asphalt := _material(Color(0.13, 0.145, 0.15))
    var avenue := _material(Color(0.17, 0.18, 0.18))
    var sidewalk := _material(Color(0.43, 0.43, 0.40))
    # Главные магистрали и сетка улиц центрального Северограда.
    _road(0, 0, 25, 920, false, avenue)
    _road(0, 0, 24, 920, true, avenue)
    for p in [-360, -240, -120, 120, 240, 360]:
        _road(float(p), 0, 14, 900, false, asphalt)
        _road(0, float(p), 14, 900, true, asphalt)
    for p in [-300, -180, -60, 60, 180, 300]:
        _box_mesh(self, "Sidewalk", Vector3(float(p) + 10, 0.03, 0), Vector3(3.2, 0.18, 900), sidewalk)
        _box_mesh(self, "Sidewalk", Vector3(0, 0.03, float(p) + 10), Vector3(900, 0.18, 3.2), sidewalk)
    # Выезд на региональную автомагистраль на юге.
    _road(0, 455, 23, 1000, true, avenue)
    _road(0, 455, 7, 1000, true, asphalt)

func _building(x: float, z: float, width: float, depth: float, floors: int, facade: Color, label := "ResidentialBuilding") -> void:
    var h := float(floors) * 3.15
    var mat := _material(facade)
    _box_mesh(self, label, Vector3(x, h * 0.5, z), Vector3(width, h, depth), mat, true)
    _box_mesh(self, "FlatRoof", Vector3(x, h + 0.22, z), Vector3(width + 0.8, 0.45, depth + 0.8), _material(Color(0.22, 0.23, 0.22)))
    var glass := _material(Color(0.20, 0.32, 0.37), 0.35)
    var rows := mini(floors, 8)
    var cols := maxi(2, int(width / 3.0))
    for floor in range(rows):
        for col in range(cols):
            var wx := x - width * 0.5 + 1.5 + float(col) * (width - 3.0) / float(maxi(1, cols - 1))
            var wy := 1.5 + float(floor) * 3.15
            _box_mesh(self, "FacadeWindow", Vector3(wx, wy, z - depth * 0.5 - 0.075), Vector3(1.05, 1.35, 0.12), glass)
            _box_mesh(self, "FacadeWindow", Vector3(wx, wy, z + depth * 0.5 + 0.075), Vector3(1.05, 1.35, 0.12), glass)

func _make_districts() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261220
    var palette := [
        Color(0.61, 0.57, 0.49), Color(0.49, 0.56, 0.58),
        Color(0.66, 0.62, 0.53), Color(0.53, 0.55, 0.50),
        Color(0.57, 0.48, 0.43)
    ]
    # Жилые кварталы по обе стороны центральных улиц.
    for bx in [-420, -300, -180, 180, 300, 420]:
        for bz in [-420, -300, -180, 180, 300]:
            if abs(bx) < 190 and abs(bz) < 190:
                continue
            for lot in range(2):
                var x := float(bx) + rng.randf_range(-24, 24)
                var z := float(bz) + rng.randf_range(-26, 26)
                var floors := rng.randi_range(3, 9)
                _building(x, z, rng.randf_range(19, 29), rng.randf_range(22, 34), floors, palette[rng.randi_range(0, palette.size()-1)])
    # Частный сектор на восточной и южной окраинах.
    var house_mat := _material(Color(0.64, 0.58, 0.47))
    var roof_mat := _material(Color(0.28, 0.20, 0.17))
    for x in range(270, 451, 34):
        for z in range(-90, 391, 38):
            _box_mesh(self, "PrivateHouse", Vector3(float(x), 3.0, float(z)), Vector3(18, 6, 20), house_mat, true)
            _box_mesh(self, "HouseRoof", Vector3(float(x), 6.5, float(z)), Vector3(19, 1, 21), roof_mat)
    # Магазины и низкая застройка центральных улиц.
    for x in [-92, -48, 48, 92]:
        for z in [-88, -42, 42, 88]:
            _box_mesh(self, "StreetShop", Vector3(float(x), 4.5, float(z)), Vector3(25, 9, 22), _material(Color(0.63, 0.59, 0.51)), true)

func _landmark(x: float, z: float, title: String, size: Vector3, color: Color) -> void:
    _box_mesh(self, title, Vector3(x, size.y * 0.5, z), size, _material(color), true)
    _box_mesh(self, title + "Roof", Vector3(x, size.y + 0.3, z), Vector3(size.x + 1, 0.6, size.z + 1), _material(Color(0.20, 0.22, 0.22)))
    var sign_mat := _material(Color(0.16, 0.28, 0.29))
    _box_mesh(self, title + "Sign", Vector3(x, size.y * 0.65, z - size.z * 0.5 - 0.12), Vector3(size.x * 0.65, 2.2, 0.18), sign_mat)
    var sign_label := Label3D.new()
    sign_label.text = title
    sign_label.font_size = 30
    sign_label.position = Vector3(x, size.y * 0.65, z - size.z * 0.5 - 0.25)
    sign_label.modulate = Color(0.95, 0.91, 0.78)
    add_child(sign_label)

func _make_landmarks() -> void:
    # Центральная площадь и административный центр.
    _box_mesh(self, "CentralSquare", Vector3(0, 0.02, 0), Vector3(70, 0.16, 58), _material(Color(0.49, 0.48, 0.42)))
    _landmark(0, -72, "АДМИНИСТРАЦИЯ", Vector3(42, 19, 30), Color(0.67, 0.62, 0.52))
    _landmark(-145, 65, "БОЛЬНИЦА", Vector3(48, 13, 38), Color(0.70, 0.68, 0.61))
    _landmark(145, 65, "ПОЛИЦИЯ", Vector3(35, 11, 30), Color(0.48, 0.56, 0.62))
    _landmark(145, -65, "ТОРГОВЫЙ ЦЕНТР", Vector3(52, 10, 42), Color(0.61, 0.60, 0.54))
    _landmark(-145, -65, "ВОКЗАЛ", Vector3(50, 9, 27), Color(0.62, 0.55, 0.45))
    _landmark(335, 170, "АВТОСЕРВИС", Vector3(36, 8, 30), Color(0.54, 0.55, 0.51))
    _landmark(-335, 170, "ШКОЛА", Vector3(42, 9, 30), Color(0.68, 0.61, 0.49))
    _landmark(335, -170, "ПОЖАРНАЯ ЧАСТЬ", Vector3(42, 9, 30), Color(0.62, 0.43, 0.37))
    # АЗС на выезде из города.
    _box_mesh(self, "GasStationCanopy", Vector3(-285, 6, 405), Vector3(42, 1.2, 25), _material(Color(0.78, 0.72, 0.57)))
    for pump_x in [-298, -282, -266]:
        _box_mesh(self, "FuelPump", Vector3(float(pump_x), 1.2, 405), Vector3(2.2, 2.4, 2.2), _material(Color(0.72, 0.22, 0.16)), true)

func _make_greenery() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 8821
    var trunk_mat := _material(Color(0.25, 0.18, 0.12))
    var leaf_mats := [
        _material(Color(0.16, 0.29, 0.16)),
        _material(Color(0.22, 0.34, 0.18)),
        _material(Color(0.28, 0.35, 0.20))
    ]
    # Парки и скверы между кварталами.
    var parks: Array[Vector3] = [Vector3(-280, 0, -120), Vector3(270, 0, -300), Vector3(-280, 0, 300), Vector3(100, 0, 300)]
    for park_pos: Vector3 in parks:
        _box_mesh(self, "CityPark", park_pos + Vector3(0, 0.02, 0), Vector3(72, 0.12, 62), _material(Color(0.20, 0.34, 0.20)))
        for i in range(18):
            var tx: float = park_pos.x + rng.randf_range(-31.0, 31.0)
            var tz: float = park_pos.z + rng.randf_range(-26.0, 26.0)
            _tree(tx, tz, trunk_mat, leaf_mats[rng.randi_range(0, 2)])
    # Деревья вдоль озера, реки и окраин.
    for i in range(150):
        var tx := rng.randf_range(-480, 480)
        var tz := rng.randf_range(-480, 480)
        if abs(tx) < 230 and abs(tz) < 230:
            continue
        if abs(tz - 430) < 40:
            continue
        _tree(tx, tz, trunk_mat, leaf_mats[rng.randi_range(0, 2)])

func _tree(x: float, z: float, trunk_mat: Material, leaf_mat: Material) -> void:
    _cylinder(self, "TreeTrunk", Vector3(x, 2.0, z), 0.42, 4.0, trunk_mat)
    var crown := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 2.8
    sphere.height = 5.2
    crown.mesh = sphere
    crown.position = Vector3(x, 5.0, z)
    crown.material_override = leaf_mat
    add_child(crown)

func _make_street_furniture() -> void:
    var pole_mat := _material(Color(0.18, 0.19, 0.18), 0.75, 0.25)
    var lamp_mat := _material(Color(0.86, 0.78, 0.57), 0.4)
    for road_pos in [-360, -240, -120, 120, 240, 360]:
        for offset in range(-420, 421, 70):
            _cylinder(self, "StreetLampPole", Vector3(float(road_pos) + 11, 4.0, float(offset)), 0.12, 8.0, pole_mat)
            _box_mesh(self, "StreetLampHead", Vector3(float(road_pos) + 11, 8.1, float(offset)), Vector3(1.1, 0.25, 0.5), lamp_mat)
    # Остановочные павильоны.
    for stop_pos in [Vector3(-90,0,125), Vector3(90,0,-125), Vector3(250,0,15), Vector3(-250,0,-15)]:
        _box_mesh(self, "BusStopRoof", stop_pos + Vector3(0, 3.0, 0), Vector3(8, 0.5, 3), _material(Color(0.25, 0.32, 0.32)))
        _box_mesh(self, "BusStopBench", stop_pos + Vector3(0, 0.8, 0.8), Vector3(4, 0.35, 0.6), _material(Color(0.42, 0.30, 0.20)))

func _make_car_visual(parent: Node3D, body_color: Color) -> void:
    var body_mat := _material(body_color, 0.55, 0.18)
    var glass_mat := _material(Color(0.12, 0.20, 0.23), 0.25)
    _box_mesh(parent, "CarBody", Vector3(0, 0.9, 0), Vector3(4.5, 1.0, 2.0), body_mat)
    _box_mesh(parent, "CarCabin", Vector3(-0.15, 1.65, 0), Vector3(2.5, 0.75, 1.7), glass_mat)
    for wx in [-1.4, 1.4]:
        for wz in [-1.08, 1.08]:
            var wheel := MeshInstance3D.new()
            var cyl := CylinderMesh.new()
            cyl.top_radius = 0.48
            cyl.bottom_radius = 0.48
            cyl.height = 0.28
            wheel.mesh = cyl
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(wx, 0.48, wz)
            wheel.material_override = _material(Color(0.07, 0.07, 0.07))
            parent.add_child(wheel)

func _make_traffic() -> void:
    var colors := [Color(0.62,0.16,0.13), Color(0.18,0.24,0.29), Color(0.68,0.67,0.60), Color(0.20,0.28,0.20), Color(0.72,0.72,0.68)]
    for i in range(10):
        var car := Node3D.new()
        car.name = "CityTrafficCar"
        car.position = Vector3(-440.0 + float(i) * 85.0, 0.0, 13.0)
        add_child(car)
        _make_car_visual(car, colors[i % colors.size()])
        traffic.append(car)
        traffic_data.append({"speed": 5.0 + float(i % 4) * 1.4})

func _make_pedestrians() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 555
    var clothes := [Color(0.17,0.22,0.29), Color(0.43,0.30,0.22), Color(0.25,0.32,0.24), Color(0.48,0.47,0.42)]
    for i in range(24):
        var person := Node3D.new()
        person.name = "TownPedestrian"
        var x := rng.randf_range(-170, 170)
        var z := rng.randf_range(-170, 170)
        if abs(x) < 28:
            x += 42
        person.position = Vector3(x, 0, z)
        add_child(person)
        var body := MeshInstance3D.new()
        var body_mesh := CapsuleMesh.new()
        body_mesh.radius = 0.32
        body_mesh.height = 1.35
        body.mesh = body_mesh
        body.position.y = 0.95
        body.material_override = _material(clothes[i % clothes.size()])
        person.add_child(body)
        var head := MeshInstance3D.new()
        var head_mesh := SphereMesh.new()
        head_mesh.radius = 0.22
        head_mesh.height = 0.42
        head.mesh = head_mesh
        head.position.y = 1.8
        head.material_override = _material(Color(0.70,0.53,0.40))
        person.add_child(head)
        pedestrians.append(person)
        pedestrian_data.append({"origin_x":x, "phase":rng.randf_range(0, TAU), "speed":rng.randf_range(0.45, 0.9), "range":rng.randf_range(3, 11)})

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(7, 1, 28)
    add_child(player)

func _make_hud() -> void:
    hud = CanvasLayer.new()
    hud.set_script(HUD_SCRIPT)
    hud.set("player", player)
    hud.set("map_data", world_map_data)
    add_child(hud)
