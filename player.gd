extends CharacterBody3D

const SPEED := 5.2
const SPRINT_SPEED := 8.0
const JUMP_VELOCITY := 4.5
var camera_pivot: Node3D
var camera: Camera3D
var visual: Node3D
var yaw := 0.0
var pitch := -0.22
var touch_look := false
var last_touch := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var sprinting := false

func _ready() -> void:
    _build_body()
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0,1.5,0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0,2.1,6.2)
    camera.rotation_degrees.x = -12
    camera.current = true
    camera_pivot.add_child(camera)
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius=0.38
    capsule.height=1.8
    collider.shape=capsule
    collider.position.y=0.9
    add_child(collider)

func _build_body() -> void:
    visual = Node3D.new()
    add_child(visual)
    var bodymat := StandardMaterial3D.new()
    bodymat.albedo_color=Color(0.12,0.13,0.15)
    var skin := StandardMaterial3D.new()
    skin.albedo_color=Color(0.72,0.52,0.39)
    _part(visual,Vector3(0,1.12,0),Vector3(0.65,0.82,0.34),bodymat)
    _part(visual,Vector3(0,1.78,0),Vector3(0.38,0.38,0.36),skin,true)
    _part(visual,Vector3(-0.2,0.45,0),Vector3(0.22,0.85,0.25),bodymat)
    _part(visual,Vector3(0.2,0.45,0),Vector3(0.22,0.85,0.25),bodymat)

func _part(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, sphere := false) -> void:
    var mesh := MeshInstance3D.new()
    if sphere:
        var s := SphereMesh.new()
        s.radius=size.x
        s.height=size.y
        mesh.mesh=s
    else:
        var b := BoxMesh.new()
        b.size=size
        mesh.mesh=b
    mesh.position=pos
    mesh.material_override=mat
    parent.add_child(mesh)

func set_move_vector(v: Vector2) -> void:
    joystick_vector = v.limit_length(1.0)

func set_sprinting(value: bool) -> void:
    sprinting = value

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x*0.38:
            touch_look=true
            last_touch=event.position
        elif not event.pressed:
            touch_look=false
    elif event is InputEventScreenDrag and touch_look:
        var delta=event.position-last_touch
        yaw -= delta.x*0.004
        pitch=clamp(pitch-delta.y*0.003,-0.65,0.15)
        last_touch=event.position
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        yaw -= event.relative.x*0.004
        pitch=clamp(pitch-event.relative.y*0.003,-0.65,0.15)

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= 9.8*delta
    var input_vec := Vector2(
        Input.get_action_strength("move_right")-Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back")-Input.get_action_strength("move_forward")
    )
    if joystick_vector.length() > 0.05:
        input_vec = joystick_vector
    input_vec = input_vec.limit_length(1.0)
    var direction := Vector3(input_vec.x,0,input_vec.y).rotated(Vector3.UP,yaw)
    var speed := SPRINT_SPEED if sprinting or Input.is_action_pressed("sprint") else SPEED
    if direction.length() > 0.05:
        velocity.x=direction.x*speed
        velocity.z=direction.z*speed
        visual.rotation.y=lerp_angle(visual.rotation.y,atan2(direction.x,direction.z),delta*10.0)
    else:
        velocity.x=move_toward(velocity.x,0,18*delta)
        velocity.z=move_toward(velocity.z,0,18*delta)
    camera_pivot.rotation.y=yaw
    camera_pivot.rotation.x=pitch
    move_and_slide()
