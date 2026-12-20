extends CanvasLayer

var player: CharacterBody3D
var map_data: Dictionary = {}
var root: Control
var full_map: Control
var map_panel: Control
var radar_control

func _ready() -> void:
    _build_ui()
    get_viewport().size_changed.connect(_layout)

func _style_panel(c: Control, color := Color(0.04, 0.05, 0.05, 0.82)) -> void:
    var sb := StyleBoxFlat.new()
    sb.bg_color = color
    sb.corner_radius_top_left = 12
    sb.corner_radius_top_right = 12
    sb.corner_radius_bottom_left = 12
    sb.corner_radius_bottom_right = 12
    if c is Button:
        c.add_theme_stylebox_override("normal", sb)
        c.add_theme_stylebox_override("hover", sb)
        c.add_theme_stylebox_override("pressed", sb)
        c.add_theme_stylebox_override("focus", sb)
    else:
        c.add_theme_stylebox_override("panel", sb)

func _label(parent: Control, text: String, size: int, color := Color(0.94, 0.93, 0.88)) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    parent.add_child(l)
    return l

func _build_ui() -> void:
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    var radar_btn := Button.new()
    radar_btn.position = Vector2(18, 18)
    radar_btn.size = Vector2(174, 174)
    radar_btn.text = ""
    radar_btn.focus_mode = Control.FOCUS_NONE
    _style_panel(radar_btn, Color(0.05, 0.07, 0.06, 0.92))
    radar_btn.pressed.connect(_toggle_full_map)
    root.add_child(radar_btn)

    map_panel = Control.new()
    map_panel.position = Vector2(8, 8)
    map_panel.size = Vector2(158, 158)
    map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    radar_btn.add_child(map_panel)

    radar_control = preload("res://radar.gd").new()
    radar_control.actor = player
    radar_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    radar_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_panel.add_child(radar_control)

    var location := Panel.new()
    location.position = Vector2(205, 20)
    location.size = Vector2(210, 58)
    _style_panel(location)
    root.add_child(location)
    _label(location, "📍 Приозёрье", 20).position = Vector2(12, 5)
    _label(location, "г. Североград", 14, Color(0.72, 0.73, 0.70)).position = Vector2(13, 31)

    var money_panel := Panel.new()
    money_panel.anchor_left = 1
    money_panel.anchor_right = 1
    money_panel.offset_left = -260
    money_panel.offset_right = -18
    money_panel.offset_top = 18
    money_panel.offset_bottom = 72
    _style_panel(money_panel)
    root.add_child(money_panel)
    _label(money_panel, "₽ 125 430", 22, Color(0.86, 0.88, 0.82)).position = Vector2(18, 12)

    var status := Panel.new()
    status.anchor_left = 1
    status.anchor_right = 1
    status.offset_left = -220
    status.offset_right = -18
    status.offset_top = 84
    status.offset_bottom = 178
    _style_panel(status)
    root.add_child(status)
    _label(status, "♥  Здоровье     100%", 15, Color(0.88, 0.48, 0.43)).position = Vector2(12, 8)
    _label(status, "🍴 Сытость        85%", 15, Color(0.88, 0.72, 0.38)).position = Vector2(12, 35)
    _label(status, "💧 Вода            90%", 15, Color(0.43, 0.70, 0.88)).position = Vector2(12, 62)

    var mission := Panel.new()
    mission.position = Vector2(18, 210)
    mission.size = Vector2(260, 86)
    _style_panel(mission)
    root.add_child(mission)
    _label(mission, "!  Первое задание", 18, Color(0.95, 0.72, 0.25)).position = Vector2(12, 8)
    _label(mission, "Осмотритесь в Северограде", 14).position = Vector2(12, 40)

    # Touch controls. Each button releases movement when the finger is lifted.
    var left := Button.new()
    left.position = Vector2(28, 0)
    left.anchor_top = 1
    left.anchor_bottom = 1
    left.offset_top = -150
    left.offset_bottom = -28
    left.size = Vector2(150, 122)
    left.text = "◀"
    left.add_theme_font_size_override("font_size", 28)
    _style_panel(left, Color(0.06, 0.07, 0.07, 0.62))
    root.add_child(left)
    left.button_down.connect(func(): player.set_move_vector(Vector2(-1, 0)))
    left.button_up.connect(func(): player.set_move_vector(Vector2.ZERO))

    var forward := Button.new()
    forward.anchor_left = 1
    forward.anchor_right = 1
    forward.anchor_top = 1
    forward.anchor_bottom = 1
    forward.offset_left = -174
    forward.offset_right = -28
    forward.offset_top = -150
    forward.offset_bottom = -28
    forward.text = "БЕГ"
    forward.add_theme_font_size_override("font_size", 20)
    _style_panel(forward, Color(0.06, 0.07, 0.07, 0.62))
    root.add_child(forward)
    forward.button_down.connect(func():
        player.set_move_vector(Vector2(0, -1))
        player.set_sprinting(true)
    )
    forward.button_up.connect(func():
        player.set_move_vector(Vector2.ZERO)
        player.set_sprinting(false)
    )

    var info := Label.new()
    info.text = "WASD — движение  •  Правая часть экрана — поворот камеры  •  Нажмите радар для карты"
    info.anchor_left = 0.5
    info.anchor_right = 0.5
    info.anchor_top = 1
    info.anchor_bottom = 1
    info.offset_left = -310
    info.offset_right = 310
    info.offset_top = -28
    info.offset_bottom = -5
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.add_theme_font_size_override("font_size", 12)
    info.add_theme_color_override("font_color", Color(0.82, 0.82, 0.78))
    root.add_child(info)

    full_map = Control.new()
    full_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    full_map.visible = false
    root.add_child(full_map)
    _build_full_map()

func _layout() -> void:
    # CanvasLayer is not a Control; child controls resize through anchors.
    pass

func _toggle_full_map() -> void:
    full_map.visible = not full_map.visible

func _build_full_map() -> void:
    var bg := ColorRect.new()
    bg.color = Color(0.10, 0.15, 0.12, 0.98)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    full_map.add_child(bg)

    var title := _label(full_map, "ПРИОЗЁРЬЕ  /  ИГРОВОЙ РЕГИОН", 26)
    title.position = Vector2(28, 20)
    var subtitle := _label(full_map, "Североград открыт. Остальные города появятся в следующих обновлениях.", 15, Color(0.76, 0.77, 0.70))
    subtitle.position = Vector2(30, 58)

    var close := Button.new()
    close.text = "✕  Закрыть"
    close.position = Vector2(0, 18)
    close.anchor_left = 1
    close.anchor_right = 1
    close.offset_left = -150
    close.offset_right = -24
    close.size.y = 48
    close.pressed.connect(func(): full_map.visible = false)
    full_map.add_child(close)

    var mapdraw := MapCanvas.new()
    mapdraw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mapdraw.offset_left = 24
    mapdraw.offset_top = 100
    mapdraw.offset_right = -24
    mapdraw.offset_bottom = -24
    mapdraw.cities = map_data.get("cities", [])
    var region_texture := load("res://region_map.png") as Texture2D
    mapdraw.map_texture = region_texture
    full_map.add_child(mapdraw)

class MapCanvas extends Control:
    var cities: Array = []
    var map_texture: Texture2D

    func _draw() -> void:
        if map_texture != null:
            draw_texture_rect(map_texture, Rect2(Vector2.ZERO, size), false)
            return
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.20, 0.28, 0.20))
        draw_polyline(
            PackedVector2Array([
                Vector2(0, size.y * 0.30),
                Vector2(size.x * 0.24, size.y * 0.36),
                Vector2(size.x * 0.45, size.y * 0.29),
                Vector2(size.x * 0.66, size.y * 0.43),
                Vector2(size.x, size.y * 0.35)
            ]),
            Color(0.18, 0.34, 0.43), 18, true
        )
        draw_polyline(
            PackedVector2Array([
                Vector2(0, size.y * 0.52),
                Vector2(size.x * 0.25, size.y * 0.49),
                Vector2(size.x * 0.5, size.y * 0.57),
                Vector2(size.x * 0.75, size.y * 0.51),
                Vector2(size.x, size.y * 0.62)
            ]),
            Color(0.72, 0.59, 0.35), 5, true
        )
        draw_polyline(
            PackedVector2Array([
                Vector2(size.x * 0.08, 0),
                Vector2(size.x * 0.2, size.y * 0.3),
                Vector2(size.x * 0.44, size.y * 0.55),
                Vector2(size.x * 0.62, size.y)
            ]),
            Color(0.72, 0.67, 0.55), 3, true
        )
        for city in cities:
            var city_pos: Vector2 = city.get("pos", Vector2.ZERO)
            var p := Vector2(city_pos.x * size.x, city_pos.y * size.y)
            var active := bool(city.get("active", false))
            draw_circle(p, 30.0 if active else 23.0, Color(0.48, 0.48, 0.43) if active else Color(0.08, 0.10, 0.09, 0.82))
            var city_name := str(city.get("name", "Город"))
            draw_string(ThemeDB.fallback_font, p + Vector2(-45, 48), city_name, HORIZONTAL_ALIGNMENT_LEFT, 150, 18, Color(0.94, 0.91, 0.82) if active else Color(0.45, 0.46, 0.43))
        draw_string(ThemeDB.fallback_font, Vector2(18, size.y - 18), "Схематичная карта региона — масштаб условный", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.76, 0.70))
