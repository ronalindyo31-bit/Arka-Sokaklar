extends Node3D

const BIKES = [
	{"name": "Mahalle 125", "price": 0, "speed": 14.0, "file": "bike_cg125"},
	{"name": "Gece 250", "price": 8000, "speed": 19.0, "file": "bike_naked_black"},
	{"name": "Duman 400", "price": 20000, "speed": 25.0, "file": "bike_naked_grey"}]
const PLACES = ["Bakkal", "Çay Ocağı", "Berber", "Tamirci"]
const SPOTS = [Vector3(-24, 0, 15), Vector3(24, 0, 15), Vector3(-24, 0, -15), Vector3(24, 0, -15)]
const TALKER = Vector3(7, 0, -9)
const GAS = Rect2(1380, 540, 180, 140)
const BRAKE = Rect2(1180, 580, 170, 100)

var page = "menu"
var money = 1000
var day = 1
var clock = 540.0
var job = 0
var owned = [0]
var selected = 0
var speed = 0.0
var msg = ""
var msg_time = 0.0
var riding = -1
var player: Node3D
var rider: Node3D
var cam: Camera3D
var marker: Node3D
var bikes = []
var walls = []
var buttons = []
var fingers = {}
var stick_id = -1
var stick_from = Vector2.ZERO
var stick = Vector2.ZERO
var ui: Control
var horn: AudioStreamPlayer
var cover: Texture2D
var mats = {}
var cars = []
var people = []
var look_id = -1
var yaw = 0.0

func _ready():
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.27, 0.55)
	sky_mat.sky_horizon_color = Color(1.0, 0.58, 0.32)
	sky_mat.ground_horizon_color = Color(0.8, 0.45, 0.35)
	var sky = Sky.new()
	sky.sky_material = sky_mat
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.62, 0.65)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.55, 0.4)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -40, 0)
	sun.light_color = Color(1.0, 0.76, 0.5)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	cam = Camera3D.new()
	add_child(cam)
	build_city()
	player = Node3D.new()
	add_child(player)
	rider = model("rider", player)
	stand()
	for i in 3:
		var holder = Node3D.new()
		add_child(holder)
		model(BIKES[i].file, holder).position.y = 0.31
		holder.position = Vector3(-3 + i * 2.5, 0, -6)
		bikes.append(holder)
	var npc = model("rider", self)
	npc.position = TALKER + Vector3.UP * 0.75
	pose_stand(npc)
	marker = box(Vector3.ZERO, Vector3(2.5, 0.1, 2.5), Color.YELLOW)
	spawn_people()
	make_horn()
	if ResourceLoader.exists("res://Assets/Art/kapak.png"):
		cover = load("res://Assets/Art/kapak.png")
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.draw.connect(draw_ui)
	layer.add_child(ui)
	load_game()

func mat(c, glow = false):
	var key = [c, glow]
	if not mats.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = c
		if glow:
			m.emission_enabled = true
			m.emission = c
		mats[key] = m
	return mats[key]

func shape(mesh, p, m):
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = p
	add_child(n)
	return n

func box(p, s, c, glow = false):
	var b = BoxMesh.new()
	b.size = s
	return shape(b, p, mat(c, glow))

func cyl(p, bottom, top, h, c):
	var m = CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	m.radial_segments = 10
	return shape(m, p, mat(c))

func ball(p, r, c, glow = false):
	var m = SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = 12
	m.rings = 6
	return shape(m, p, mat(c, glow))

func model(file, parent) -> Node3D:
	var path = "res://Assets/Resources/" + file + ".glb"
	var node: Node3D
	if ResourceLoader.exists(path):
		node = load(path).instantiate()
	else:
		node = Node3D.new()
		var fallback = box(Vector3.ZERO, Vector3(0.4, 0.8, 0.8), Color.DARK_RED)
		remove_child(fallback)
		node.add_child(fallback)
	parent.add_child(node)
	return node

func pose(r, part, angle):
	var n = r.find_child(part, true, false)
	if n:
		n.rotation_degrees = Vector3(angle, 0, 0)

func pose_stand(r):
	for s in ["L", "R"]:
		pose(r, "thigh_" + s, -90)
		pose(r, "shin_" + s, 90)
		pose(r, "upper_arm_" + s, 0)
		pose(r, "forearm_" + s, -80)

func stand():
	rider.position = Vector3(0, 0.75, 0)
	pose_stand(rider)

func facade(wall):
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(wall)
	img.fill_rect(Rect2i(0, 60, 64, 4), wall.darkened(0.35))
	img.fill_rect(Rect2i(14, 12, 36, 40), Color(0.92, 0.88, 0.8))
	img.fill_rect(Rect2i(17, 15, 30, 34), Color(0.16, 0.2, 0.3))
	img.fill_rect(Rect2i(17, 15, 14, 14), Color(1.0, 0.72, 0.35))
	img.fill_rect(Rect2i(31, 15, 2, 34), Color(0.92, 0.88, 0.8))
	img.generate_mipmaps()
	var m = StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 3.0
	return m

func label(p, angle, t):
	var l = Label3D.new()
	l.text = t
	l.font_size = 120
	l.pixel_size = 0.008
	l.outline_size = 24
	l.position = p
	l.rotation.y = angle
	add_child(l)

func bounds(n, xf):
	var out = AABB()
	var first = true
	if n is MeshInstance3D and n.mesh:
		out = xf * n.mesh.get_aabb()
		first = false
	for c in n.get_children():
		if c is Node3D:
			var b = bounds(c, xf * c.transform)
			if b.size != Vector3.ZERO:
				out = b if first else out.merge(b)
				first = false
	return out

# Kenney (CC0) modelini istenen boyuta getirip yere oturtur.
func kit(path, p, size, turn = 0.0):
	var full = "res://kits/" + path + ".glb"
	if not ResourceLoader.exists(full):
		return false
	var holder = Node3D.new()
	var n = load(full).instantiate()
	holder.add_child(n)
	add_child(holder)
	var b = bounds(n, n.transform)
	var sc = Vector3.ONE
	if size.x > 0:
		sc = Vector3(size.x / b.size.x, size.y / b.size.y, size.z / b.size.z)
	elif size.y > 0:
		sc *= size.y / b.size.y
	else:
		sc *= size.z / b.size.z
	var c = b.get_center()
	n.position -= Vector3(c.x, b.position.y, c.z)
	holder.scale = sc
	holder.rotation.y = turn
	holder.position = p
	return true

func build_city():
	box(Vector3(0, -0.55, 0), Vector3(150, 1, 150), Color(0.42, 0.38, 0.36))
	var dash = BoxMesh.new()
	dash.size = Vector3(0.18, 0.02, 2.0)
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dash
	mm.instance_count = 176
	var n = 0
	for line in [-36, -12, 12, 36]:
		box(Vector3(line, -0.05, 0), Vector3(7, 0.02, 132), Color(0.17, 0.16, 0.19))
		box(Vector3(0, -0.048, line), Vector3(132, 0.02, 7), Color(0.17, 0.16, 0.19))
		for i in 22:
			var at = -63 + i * 6
			mm.set_instance_transform(n, Transform3D(Basis(), Vector3(line, -0.03, at)))
			mm.set_instance_transform(n + 1, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(at, -0.028, line)))
			n += 2
	var lines = MultiMeshInstance3D.new()
	lines.multimesh = mm
	lines.material_override = mat(Color(0.95, 0.85, 0.5))
	add_child(lines)
	var walls_mats = [facade(Color(0.85, 0.55, 0.42)), facade(Color(0.92, 0.78, 0.55)), facade(Color(0.62, 0.66, 0.7)), facade(Color(0.72, 0.42, 0.38))]
	var shops = [["BAKKAL", Color(0.75, 0.08, 0.08)], ["BERBER", Color(0.08, 0.08, 0.1)], ["ÇAY OCAĞI", Color(0.1, 0.4, 0.22)], ["DÖNERCİ", Color(0.75, 0.38, 0.0)], ["TAMİRCİ", Color(0.1, 0.28, 0.6)]]
	var k = 0
	for x in range(-2, 3):
		for z in range(-2, 3):
			var p = Vector3(x * 24, 0, z * 24)
			box(p + Vector3(0, -0.04, 0), Vector3(16, 0.04, 16), Color(0.6, 0.55, 0.52))
			if x == 0 and z == 0:
				continue
			var h = 6 + 3 * (abs(x * 3 + z * 2) % 3)
			var letter = "abcdefghijklmn"[k % 14]
			var outer = abs(x) == 2 or abs(z) == 2
			var path = "suburban/building-type-" + letter if outer else "commercial/building-" + letter
			var ready_model = kit(path, p, Vector3(12, 7 if outer else h + 2, 12))
			if not ready_model:
				var b = box(p + Vector3.UP * h / 2.0, Vector3(12, h, 12), Color.WHITE)
				b.material_override = walls_mats[k % 4]
				box(p + Vector3.UP * (h + 0.25), Vector3(12.8, 0.5, 12.8), Color(0.62, 0.25, 0.18))
				box(p + Vector3(2.5, h + 1.0, -2), Vector3(1.6, 1.0, 1.6), Color(0.5, 0.5, 0.55))
			var shop = shops[k % 5]
			for side in [-1, 1]:
				box(p + Vector3(0, 3.1, side * 6.15), Vector3(10, 0.9, 0.2), shop[1])
				box(p + Vector3(0, 2.6, side * 6.6), Vector3(10, 0.12, 1.1), shop[1])
				label(p + Vector3(0, 3.1, side * 6.27), 0.0 if side > 0 else PI, shop[0])
				if not ready_model:
					box(p + Vector3(0, 1.3, side * 6.05), Vector3(9, 2.6, 0.1), Color(1.0, 0.7, 0.35), true)
			walls.append(p)
			k += 1
			var t = p + Vector3(7.3, 0, 7.3)
			if not kit("suburban/tree-large", t, Vector3(0, 3.8, 0)):
				cyl(t + Vector3.UP, 0.22, 0.16, 2.0, Color(0.35, 0.22, 0.14))
				ball(t + Vector3.UP * 2.6, 1.0, Color(0.22, 0.42, 0.18))
			var l = p + Vector3(-7.5, 0, -7.5)
			cyl(l + Vector3.UP * 2.2, 0.1, 0.07, 4.4, Color(0.12, 0.12, 0.14))
			ball(l + Vector3.UP * 4.5, 0.25, Color(1.0, 0.85, 0.5), true)
	var colors = [Color(0.92, 0.92, 0.94), Color(0.7, 0.08, 0.08), Color(0.1, 0.2, 0.45), Color(0.08, 0.08, 0.09)]
	var ci = 0
	for spot in [Vector2(-14.6, -26), Vector2(-14.6, 6), Vector2(14.6, -4), Vector2(14.6, 30), Vector2(-33.4, 20), Vector2(33.4, -20)]:
		car(Vector3(spot.x, 0, spot.y), colors[ci % 4])
		ci += 1
	var far = 0
	for x in [-60, -36, -12, 12, 60]:
		kit("commercial/building-skyscraper-" + "abcde"[far], Vector3(x, 0, -82), Vector3(0, 24 + far * 3, 0))
		kit("commercial/building-skyscraper-" + "abcde"[4 - far], Vector3(x, 0, 82), Vector3(0, 22 + far * 2, 0), PI)
		far += 1
	var m = Vector3(30, 0, -74)
	box(m + Vector3(9, 4, 0), Vector3(12, 8, 12), Color(0.85, 0.8, 0.7))
	ball(m + Vector3(9, 8, 0), 5.0, Color(0.3, 0.45, 0.55))
	cyl(m + Vector3.UP * 10, 1.2, 1.0, 20, Color(0.92, 0.88, 0.8))
	cyl(m + Vector3.UP * 15, 1.7, 1.7, 0.6, Color(0.8, 0.72, 0.6))
	cyl(m + Vector3.UP * 22, 1.0, 0.0, 4, Color(0.25, 0.3, 0.4))

func car(p, c):
	var kinds = ["sedan", "taxi", "suv", "hatchback-sports", "van", "police"]
	if kit("cars/" + kinds[cars.size() % 6], p, Vector3(0, 0, 4.2)):
		cars.append(p)
		return
	box(p + Vector3(0, 0.6, 0), Vector3(1.8, 0.55, 4.2), c)
	box(p + Vector3(0, 1.13, 0.25), Vector3(1.65, 0.5, 2.1), Color(0.07, 0.09, 0.14))
	box(p + Vector3(0, 1.42, 0.25), Vector3(1.6, 0.1, 1.7), c)
	for x in [-0.55, 0.55]:
		box(p + Vector3(x, 0.65, -2.11), Vector3(0.4, 0.18, 0.04), Color(0.8, 0.9, 1.0), true)
		box(p + Vector3(x, 0.65, 2.11), Vector3(0.4, 0.18, 0.04), Color(0.9, 0.1, 0.05), true)
	for x in [-0.88, 0.88]:
		for z in [-1.4, 1.4]:
			var w = cyl(p + Vector3(x, 0.36, z), 0.38, 0.38, 0.28, Color(0.05, 0.05, 0.05))
			w.rotation.z = PI / 2
	cars.append(p)

func spawn_people():
	for i in 8:
		var n = model("rider", self)
		pose_stand(n)
		n.position = Vector3([-7.5, 7.5, -16.5, 16.5][i % 4], 0.75, -40 + i * 11)
		people.append({"node": n, "dir": 1.0 if i % 2 == 0 else -1.0})

func walk(n, amount):
	var swing = sin(Time.get_ticks_msec() * 0.009) * 30 * amount
	pose(n, "thigh_L", -90 + swing)
	pose(n, "thigh_R", -90 - swing)

func make_horn():
	var data = PackedByteArray()
	for i in 11025:
		data.append((40 if sin(i * 0.22) > 0 else -40) + (30 if sin(i * 0.28) > 0 else -30))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.data = data
	horn = AudioStreamPlayer.new()
	horn.stream = wav
	add_child(horn)

func save_game():
	var f = FileAccess.open("user://kayit.dat", FileAccess.WRITE)
	f.store_var([money, day, job, owned, selected])

func load_game():
	if FileAccess.file_exists("user://kayit.dat"):
		var d = FileAccess.open("user://kayit.dat", FileAccess.READ).get_var()
		money = d[0]
		day = d[1]
		job = d[2]
		owned = d[3]
		selected = d[4]

func say(t):
	msg = t
	msg_time = 3.0

func _input(e):
	if e is InputEventScreenTouch:
		if not e.pressed:
			fingers.erase(e.index)
			if e.index == look_id:
				look_id = -1
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
			return
		for b in buttons:
			if b[0].has_point(e.position):
				fingers[e.index] = e.position
				b[1].call()
				return
		if page == "game" and e.position.x >= 600:
			look_id = e.index
		if page == "game" and e.position.x < 600 and e.position.y > 340:
			stick_id = e.index
			stick_from = e.position
		else:
			fingers[e.index] = e.position
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			stick = ((e.position - stick_from) / 80.0).limit_length(1.0)
		else:
			fingers[e.index] = e.position
			if e.index == look_id:
				yaw -= e.relative.x * 0.006

func holding(r):
	for p in fingers.values():
		if r.has_point(p):
			return true
	return false

func _process(dt):
	marker.position = SPOTS[job % 4] + Vector3.UP * 0.05
	if page == "game":
		play(dt)
	if abs(speed) > 1.0 and not fingers.has(look_id):
		yaw = lerp_angle(yaw, 0.0, min(1.0, dt * 2))
	var back = player.global_transform.basis.z.rotated(Vector3.UP, yaw)
	for p in people:
		var n = p.node
		n.position.z += p.dir * dt * 1.3
		if abs(n.position.z) > 55:
			p.dir *= -1.0
		n.rotation.y = PI if p.dir > 0 else 0.0
		walk(n, 0.8)
	cam.position = cam.position.lerp(player.position + back * 5.0 + Vector3.UP * 2.8, min(1.0, dt * 6))
	cam.look_at(player.position + Vector3.UP * 1.2)
	ui.queue_redraw()

func play(dt):
	clock += dt
	msg_time -= dt
	if clock >= 1440:
		clock = 0.0
		day += 1
		save_game()
	var x = stick.x
	var y = -stick.y
	if riding >= 0:
		var gas = holding(GAS) or y > 0.3
		var brake = holding(BRAKE) or y < -0.3
		if brake:
			speed = move_toward(speed, 0.0, dt * 25)
		else:
			speed = move_toward(speed, BIKES[riding].speed if gas else 0.0, dt * (8 if gas else 4))
		player.rotation.y -= x * 1.6 * dt * clamp(speed / 4.0, 0.0, 1.0)
	else:
		speed = clamp(y, -0.5, 1.0) * 4.5
		player.rotation.y -= x * 2.4 * dt
	var next = player.position - player.global_transform.basis.z * speed * dt
	var hit = abs(next.x) > 66 or abs(next.z) > 66
	for w in walls:
		if abs(next.x - w.x) < 6.5 and abs(next.z - w.z) < 6.5:
			hit = true
	for c in cars:
		if abs(next.x - c.x) < 1.3 and abs(next.z - c.z) < 2.5:
			hit = true
	if hit:
		speed = 0.0
	else:
		player.position = next
	if riding >= 0:
		bikes[riding].position = player.position
		bikes[riding].rotation = Vector3(0, player.rotation.y, -x * speed * 0.015)
	else:
		var swing = sin(Time.get_ticks_msec() * 0.009) * 30 * clamp(abs(speed), 0.0, 1.0)
		pose(rider, "thigh_L", -90 + swing)
		pose(rider, "thigh_R", -90 - swing)
	if player.position.distance_to(SPOTS[job % 4]) < 3:
		money += 250
		say(PLACES[job % 4] + " işi tamam, +250 TL")
		job += 1
		save_game()

func act():
	if riding >= 0:
		if speed > 2:
			say("Önce yavaşla")
			return
		bikes[riding].rotation.z = 0
		player.position += player.global_transform.basis.x
		riding = -1
		speed = 0.0
		stand()
	elif player.position.distance_to(TALKER) < 3:
		page = "talk"
	elif player.position.distance_to(bikes[selected].position) > 3:
		say("Kendi motorunun yanına git: " + BIKES[selected].name)
	else:
		riding = selected
		speed = 0.0
		player.position = bikes[selected].position
		player.rotation.y = bikes[selected].rotation.y
		rider.position = Vector3(0, 0.98, 0.3)
		for s in ["L", "R"]:
			pose(rider, "thigh_" + s, 0)
			pose(rider, "shin_" + s, 0)
			pose(rider, "upper_arm_" + s, 40)
			pose(rider, "forearm_" + s, -17)

func go(p):
	page = p
	stick = Vector2.ZERO
	stick_id = -1
	save_game()

func buy(i):
	if riding >= 0:
		say("Önce motordan in")
	elif i in owned:
		selected = i
	elif money >= BIKES[i].price:
		money -= BIKES[i].price
		owned.append(i)
		selected = i
	else:
		say("Paran yetmiyor")
	save_game()

func answer(n):
	if n == 0:
		say("Sarı işarete git: " + PLACES[job % 4])
	elif n == 1:
		if money >= 50:
			money -= 50
			say("Çaylar içildi")
		else:
			say("Cepte para yok")
	go("game")

func text(x, y, s, size = 32, color = Color.WHITE):
	ui.draw_string(ThemeDB.fallback_font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func button(r, s, action, main = false):
	ui.draw_rect(r, Color(0.95, 0.72, 0.15) if main else Color(0.07, 0.09, 0.12, 0.85))
	text(r.position.x + 20, r.get_center().y + 11, s, 30, Color.BLACK if main else Color.WHITE)
	buttons.append([r, action])

func draw_ui():
	buttons.clear()
	if page == "menu":
		if cover:
			ui.draw_texture_rect(cover, Rect2(820, 30, 660, 660), false)
		text(80, 120, "ARKA SOKAK 3D", 70)
		button(Rect2(150, 200, 450, 120), "DEVAM ET", go.bind("game"), true)
		button(Rect2(150, 350, 450, 90), "GARAJ", go.bind("garage"))
		text(150, 520, "Gün %d    %d TL" % [day, money], 36)
	elif page == "garage":
		ui.draw_rect(Rect2(0, 0, 1600, 720), Color(0.05, 0.09, 0.12))
		button(Rect2(40, 30, 200, 80), "GERİ", go.bind("menu"))
		text(1250, 85, "%d TL" % money, 40)
		for i in 3:
			var px = 100 + i * 480
			text(px + 40, 300, BIKES[i].name, 44)
			text(px + 40, 360, "Hız %d km/sa" % int(BIKES[i].speed * 4.5), 30)
			var label = "KULLANIMDA" if selected == i else ("SEÇ" if i in owned else "%d TL" % BIKES[i].price)
			button(Rect2(px + 40, 420, 360, 100), label, buy.bind(i), selected != i)
		if msg_time > 0:
			text(600, 650, msg, 34, Color.YELLOW)
			msg_time -= get_process_delta_time()
	elif page == "talk":
		ui.draw_rect(Rect2(100, 290, 1000, 110), Color(0, 0, 0, 0.8))
		text(130, 355, "Tesbihli Rıfat: Hayırdır yeğen, işler nasıl?")
		var lines = ["İş var mı abi?", "Bir çay ısmarla (50 TL)", "Görüşürüz abi"]
		for i in 3:
			button(Rect2(100, 420 + i * 90, 1000, 75), lines[i], answer.bind(i))
	else:
		ui.draw_rect(Rect2(30, 30, 200, 200), Color(0.1, 0.15, 0.2, 0.85))
		for w in walls:
			dot(w, Color.GRAY)
		dot(SPOTS[job % 4], Color.YELLOW)
		dot(bikes[selected].position, Color.CYAN)
		dot(player.position, Color.RED)
		text(30, 270, "Görev: " + PLACES[job % 4], 30, Color.BLACK)
		text(1220, 60, "Gün %d  %02d:%02d" % [day, int(clock) / 60, int(clock) % 60], 36, Color.BLACK)
		text(1220, 115, "%d TL" % money, 46, Color(0.1, 0.35, 0.1))
		if msg_time > 0:
			text(420, 170, msg, 34, Color.BLACK)
		button(Rect2(700, 20, 200, 70), "MENÜ", go.bind("menu"))
		var center = stick_from if stick_id >= 0 else Vector2(180, 560)
		ui.draw_circle(center, 90, Color(0, 0, 0, 0.25))
		ui.draw_circle(center + stick * 60, 35, Color.WHITE)
		var label = "İN" if riding >= 0 else ("KONUŞ" if player.position.distance_to(TALKER) < 3 else "BİN")
		button(Rect2(1400, 400, 160, 100), label, act, true)
		if riding >= 0:
			button(GAS, "GAZ", Callable(self, "nothing"), true)
			button(BRAKE, "FREN", Callable(self, "nothing"))
			button(Rect2(1180, 440, 170, 100), "KORNA", horn.play)

func dot(p, c):
	ui.draw_rect(Rect2(125 + p.x * 1.4, 125 + p.z * 1.4, 10, 10), c)

func nothing():
	pass
