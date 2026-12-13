extends Node3D

const ROOM := 9.0
var player: Node3D
var zombie: Node3D
var camera: Camera3D
var keys: Array[Node3D] = []
var collected := 0
var lives := 3
var zombie_active := false
var finished := false
var invulnerable := 0.0
var direction := Vector2.ZERO
var hud: Label
var message: Label
var touch_buttons := {}
var elapsed := 0.0

func _ready() -> void:
	_build_room()
	player = _character(Color(0.15, 0.6, 0.95), Vector3(0, 0, 2.5), 0.55)
	zombie = _character(Color(0.32, 0.75, 0.28), Vector3(-3.5, 0, -3.5), 0.68)
	zombie.visible = false
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	for pos in [Vector3(-3.2, 0.0, 2.9), Vector3(3.1, 0.0, -2.8), Vector3(2.7, 0.0, 3.0)]:
		var k := _box(Vector3(0.4, 0.12, 0.18), Color(1, 0.8, 0.05), pos + Vector3.UP * 0.55)
		keys.append(k)
	_build_ui()
	_notice("Trouve les 3 cles. Evite le zombie !")

func _box(size: Vector3, color: Color, position3: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	node.material_override = mat
	node.position = position3
	add_child(node)
	return node

func _build_room() -> void:
	_box(Vector3(ROOM, 0.2, ROOM), Color(0.18, 0.18, 0.22), Vector3(0, -0.1, 0))
	_box(Vector3(ROOM, 3, 0.25), Color(0.28, 0.25, 0.32), Vector3(0, 1.5, -4.5))
	_box(Vector3(0.25, 3, ROOM), Color(0.23, 0.25, 0.29), Vector3(-4.5, 1.5, 0))
	_box(Vector3(0.25, 3, ROOM), Color(0.23, 0.25, 0.29), Vector3(4.5, 1.5, 0))
	_box(Vector3(3.3, 3, 0.25), Color(0.28, 0.25, 0.32), Vector3(-2.85, 1.5, 4.5))
	_box(Vector3(3.3, 3, 0.25), Color(0.28, 0.25, 0.32), Vector3(2.85, 1.5, 4.5))
	_box(Vector3(1.6, 0.6, 0.25), Color(0.28, 0.25, 0.32), Vector3(0, 2.7, 4.5))
	_box(Vector3(1.5, 2.35, 0.12), Color(0.45, 0.17, 0.12), Vector3(0, 1.175, 4.48))
	_box(Vector3(0.14, 0.14, 0.1), Color.GOLD, Vector3(0.5, 1.2, 4.35))
	_box(Vector3(2.0, 0.4, 1.2), Color(0.25, 0.16, 0.12), Vector3(-2.9, 0.35, -2.7))
	_box(Vector3(1.5, 0.9, 0.65), Color(0.3, 0.22, 0.14), Vector3(2.9, 0.45, 1.8))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.7, 0)
	light.light_energy = 1.2
	light.omni_range = 14
	add_child(light)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.055, 0.06, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.35, 0.45)
	e.ambient_light_energy = 0.5
	env.environment = e
	add_child(env)

func _character(color: Color, pos: Vector3, scale_factor: float) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = pos
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = scale_factor * 0.48
	mesh.height = scale_factor * 2.1
	body.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	body.material_override = mat
	body.position.y = scale_factor * 1.05
	root.add_child(body)
	return root

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)
	hud = Label.new()
	hud.position = Vector2(20, 16)
	hud.add_theme_font_size_override("font_size", 26)
	ui.add_child(hud)
	message = Label.new()
	message.position = Vector2(200, 22)
	message.add_theme_font_size_override("font_size", 23)
	ui.add_child(message)
	for data in [["UP", "^", Vector2(100, 345)], ["LEFT", "<", Vector2(25, 415)], ["DOWN", "v", Vector2(100, 415)], ["RIGHT", ">", Vector2(175, 415)], ["RUN", "COURIR", Vector2(780, 420)]]:
		var btn := Button.new()
		btn.text = data[1]
		btn.position = data[2]
		btn.custom_minimum_size = Vector2(70, 62) if data[0] != "RUN" else Vector2(145, 62)
		ui.add_child(btn)
		btn.button_down.connect(func(): touch_buttons[data[0]] = true)
		btn.button_up.connect(func(): touch_buttons[data[0]] = false)
	var restart := Button.new()
	restart.text = "RECOMMENCER"
	restart.position = Vector2(760, 15)
	restart.custom_minimum_size = Vector2(170, 48)
	ui.add_child(restart)
	restart.pressed.connect(func(): get_tree().reload_current_scene())
	_update_hud()

func _notice(text: String) -> void:
	message.text = text

func _update_hud() -> void:
	hud.text = "Cles : %d/3    Vies : %d" % [collected, lives]

func _process(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	invulnerable = maxf(0.0, invulnerable - delta)
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	move += Vector2(float(touch_buttons.get("RIGHT", false)) - float(touch_buttons.get("LEFT", false)), float(touch_buttons.get("DOWN", false)) - float(touch_buttons.get("UP", false)))
	move = move.limit_length(1)
	var speed := 5.2 if touch_buttons.get("RUN", false) or Input.is_key_pressed(KEY_SHIFT) else 3.1
	player.position += Vector3(move.x, 0, move.y) * speed * delta
	player.position.x = clampf(player.position.x, -4.0, 4.0)
	player.position.z = clampf(player.position.z, -4.0, 4.0)
	if move.length() > 0.1:
		player.rotation.y = atan2(move.x, move.y)
	camera.position = camera.position.lerp(player.position + Vector3(0, 7.8, 8.2), minf(1, delta * 5))
	camera.look_at(player.position + Vector3.UP * 0.8)
	for key in keys:
		if is_instance_valid(key):
			key.rotate_y(delta * 2)
			if key.position.distance_to(player.position + Vector3.UP * 0.55) < 0.95:
				key.queue_free()
				collected += 1
				_update_hud()
				if collected == 1:
					zombie_active = true
					zombie.visible = true
					_notice("ATTENTION ! LE ZOMBIE ARRIVE !")
				elif collected == 3:
					_notice("Toutes les cles ! Va a la porte rouge !")
	if zombie_active:
		var diff := player.position - zombie.position
		if diff.length() > 0.1:
			zombie.position += diff.normalized() * delta * (1.55 + elapsed * 0.015)
			zombie.rotation.y = atan2(diff.x, diff.z)
		if diff.length() < 0.85 and invulnerable <= 0:
			lives -= 1
			invulnerable = 2.5
			_update_hud()
			if lives <= 0:
				finished = true
				_notice("GAME OVER ! Appuie sur RECOMMENCER")
			else:
				_notice("Le zombie t'a touche !")
				zombie.position = Vector3(-3.5, 0, -3.5)
	if collected == 3 and player.position.z > 3.65 and absf(player.position.x) < 1.1:
		finished = true
		_notice("BRAVO ! TU T'ES EVADE !")
