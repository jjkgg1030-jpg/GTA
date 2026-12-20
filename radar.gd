extends Control

var actor: CharacterBody3D

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO,size),Color(0.19,0.25,0.19))
    var mid=size/2
    # Scroll the neighbourhood map as the player moves. Approx. 1 km is represented.
    var world_pos = actor.global_position if is_instance_valid(actor) else Vector3.ZERO
    var spacing := 26.0
    var ox = fposmod(world_pos.x * 2.0, spacing)
    var oy = fposmod(world_pos.z * 2.0, spacing)
    for i in range(-4,6):
        var x=mid.x+i*spacing-ox
        draw_line(Vector2(x,0),Vector2(x,size.y),Color(0.58,0.58,0.50,0.75),2)
        var y=mid.y+i*spacing-oy
        draw_line(Vector2(0,y),Vector2(size.x,y),Color(0.58,0.58,0.50,0.75),2)
    draw_line(Vector2(0,mid.y+24-oy),Vector2(size.x,mid.y-18-oy),Color(0.82,0.66,0.38),3)
    draw_circle(mid,6,Color(0.98,0.98,0.92))
    draw_colored_polygon(PackedVector2Array([mid+Vector2(0,-13),mid+Vector2(-7,6),mid+Vector2(7,6)]),Color(0.98,0.98,0.92))

func _process(_delta: float) -> void:
    queue_redraw()
