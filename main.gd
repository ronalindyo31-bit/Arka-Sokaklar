
extends Node3D

const BIKES = [
	{"name": "Mahalle 125", "price": 0, "speed": 14.0, "file": "bike_cg125"},
	{"name": "Gece 250", "price": 8000, "speed": 19.0, "file": "bike_naked_black"},
	{"name": "Duman 400", "price": 20000, "speed": 25.0, "file": "bike_naked_grey"},
	{"name": "Beyaz Sedan", "price": 0, "speed": 22.0, "file": ""}]
const PLACES = ["Bakkal", "Çay Ocağı", "Berber", "Tamirci"]
const SPOTS = [Vector3(-24, 0, 15), Vector3(24, 0, 15), Vector3(-24, 0, -15), Vector3(24, 0, -15)]
const TALKER = Vector3(7, 0, -9)
const GAS = Rect2(1380, 540, 180, 140)
const WHEELIE = Rect2(1400, 270, 160, 100)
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
var sens = 5
var pitch = 0.0
var lift = 0.0
var sun_ref: DirectionalLight3D
var traffic = []
var coins = []
var inside = -1
var first_person = false
var racon = 0
const ROOMS = [Vector3(300, 0, 0), Vector3(300, 0, 40), Vector3(300, 0, 80), Vector3(300, 0, 120)]
var fuel = 100.0
var damage = 0.0
var debt = 0
var quest = 0
var active = false
var time_left = 0.0
var talk_who = 0
var step_time = 0.0
var car_index = 3
var engine: AudioStreamPlayer
var step_sound: AudioStreamPlayer
const NPCS = [
	["Tesbihli Rıfat", Vector3(7, 0, -9), "Hayırdır yeğen, işler nasıl?", ["İş var mı abi?", "Borç al / borcu öde", "Görüşürüz abi"]],
	["Bakkal Nuri", Vector3(300, 0, -3.4), "Veresiye yok, baştan söyleyeyim.", ["Ekmek arası (30 TL)", "Çekirdek, cips, gazoz (45 TL)", "Teslimat var mı?", "Hayırlı işler"]],
	["Berber Selim", Vector3(300, 0, 76.6), "Gel koçum, saçlar uzamış.", ["Tıraş et (100 TL)", "Mahallede ne var ne yok?", "Sonra uğrarım"]],
	["Tamirci Usta", Vector3(300, 0, 116.6), "O motordan ses geliyor, getir bakalım.", ["Depoyu doldur (100 TL)", "Tamir et (150 TL)", "Eyvallah usta"]],
	["Çaycı Hüsnü", Vector3(300, 0, 36.6), "Demli mi açık mı?", ["Demli çay (15 TL)", "Bir el okey (50 TL)", "Kalkayım ben"]]]
const QUESTS = [
	["Ekmekleri çay ocağına yetiştir", Vector3(24, 0, 12), 400, 60.0],
	["Paketi berbere götür", Vector3(-24, 0, -12), 500, 55.0],
	["Tamirciye parça uçur", Vector3(24, 0, -12), 600, 45.0],
	["Camiye kadar gaz aç", Vector3(36, 0, -60), 900, 40.0]]
var food = 100.0
var water = 100.0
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
const NEONS = [["YOK", Color.BLACK], ["KIRMIZI", Color(1, 0.1, 0.1)], ["MAVİ", Color(0.1, 0.45, 1)], ["YEŞİL", Color(0.1, 1, 0.35)], ["MOR", Color(0.75, 0.2, 1)]]
var neon = 0
var neon_light: OmniLight3D
var sound = true
var far_cam = false
var horn_pitch = 1.0
var confirm_new = false
var mats = {}
var cars = []
var people = []
var look_id = -1
var yaw = 0.0
var shots = []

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
	sun_ref = sun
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
	neon_light = OmniLight3D.new()
	neon_light.omni_range = 3.0
	neon_light.light_energy = 4.0
	add_child(neon_light)
	load_game()
	make_shots()
	spawn_extras()
	spawn_town()
	if FileAccess.file_exists("user://ek.dat"):
		var d = FileAccess.open("user://ek.dat", FileAccess.READ).get_var()
		fuel = d[0]
		damage = d[1]
		debt = d[2]
		quest = d[3]
	if FileAccess.file_exists("user://hassas.dat"):
		sens = FileAccess.open("user://hassas.dat", FileAccess.READ).get_var()
	billboard(Vector3(0, 0, -8.3), 0.0)
	billboard(Vector3(-8.3, 0, 3), PI / 2)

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

# Asfalt ve beton için pürüzlü doku
func grain(c, rough):
	var noise = FastNoiseLite.new()
	noise.frequency = 0.08
	var ramp = Gradient.new()
	ramp.set_color(0, Color(0.65, 0.65, 0.65))
	ramp.set_color(1, Color(1.15, 1.15, 1.15))
	var tex = NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.color_ramp = ramp
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.12
	return m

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
	var asphalt = grain(Color(0.17, 0.16, 0.19), 0.45)
	var paving = grain(Color(0.6, 0.55, 0.52), 0.9)
	box(Vector3(0, -0.55, 0), Vector3(150, 1, 150), Color.WHITE).material_override = grain(Color(0.42, 0.38, 0.36), 1.0)
	var dash = BoxMesh.new()
	dash.size = Vector3(0.18, 0.02, 2.0)
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dash
	mm.instance_count = 176
	var n = 0
	for line in [-36, -12, 12, 36]:
		box(Vector3(line, -0.05, 0), Vector3(7, 0.02, 132), Color(0.17, 0.16, 0.19)).material_override = asphalt
		box(Vector3(0, -0.048, line), Vector3(132, 0.02, 7), Color(0.17, 0.16, 0.19)).material_override = asphalt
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
			box(p + Vector3(0, -0.04, 0), Vector3(16, 0.04, 16), Color(0.6, 0.55, 0.52)).material_override = paving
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
	FileAccess.open("user://ek.dat", FileAccess.WRITE).store_var([fuel, damage, debt, quest])
	var f = FileAccess.open("user://kayit.dat", FileAccess.WRITE)
	f.store_var([money, day, job, owned, selected, neon])

func load_game():
	if FileAccess.file_exists("user://kayit.dat"):
		var d = FileAccess.open("user://kayit.dat", FileAccess.READ).get_var()
		money = d[0]
		day = d[1]
		job = d[2]
		owned = d[3]
		selected = d[4]
		if d.size() > 5:
			neon = d[5]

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
				yaw -= e.relative.x * 0.0014 * sens
				pitch = clamp(pitch + e.relative.y * 0.0012 * sens, -0.35, 0.9)

func holding(r):
	for p in fingers.values():
		if r.has_point(p):
			return true
	return false

func _process(dt):
	neon_light.visible = neon > 0
	neon_light.light_color = NEONS[neon][1]
	neon_light.position = bikes[selected].position + Vector3.UP * 0.25
	marker.position = SPOTS[job % 4] + Vector3.UP * 0.05
	if page == "game":
		play(dt)
		update_world(dt)
		update_town(dt)
	else:
		engine.stop()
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
	if page == "game" or page == "talk":
		cam.position = cam.position.lerp(player.position + back * 5.0 + Vector3.UP * (2.8 + pitch * 5.0) + (back * 3.0 + Vector3.UP * 1.5 if far_cam else Vector3.ZERO), min(1.0, dt * 6))
		cam.look_at(player.position + Vector3.UP * 1.2)
	else:
		# Menüde mahallenin üstünde yavaşça dönen kamera
		var turn = Time.get_ticks_msec() * 0.00006
		cam.position = Vector3(sin(turn) * 30, 14, cos(turn) * 30)
		cam.look_at(Vector3(0, 2, 0))
	if page == "game" or page == "talk":
		if first_person:
			if riding < 0:
				player.rotation.y += yaw
				yaw = 0.0
			var eye = player.position + Vector3.UP * (1.45 if riding == car_index else 1.65)
			var look = (-player.global_transform.basis.z).rotated(Vector3.UP, yaw)
			cam.position = eye + look * 0.3
			cam.look_at(eye + look * 5.0 + Vector3.DOWN * pitch * 4.0)
		elif inside >= 0:
			cam.position = ROOMS[inside] + Vector3(0, 4.8, 6.8)
			cam.look_at(player.position + Vector3.UP * 0.6)
	rider.visible = riding != car_index and not (first_person and page != "menu")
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
	for t in traffic:
		if next.distance_to(t.node.position) < 2.0:
			hit = true
	for c in cars:
		if abs(next.x - c.x) < 1.3 and abs(next.z - c.z) < 2.5:
			hit = true
	if inside >= 0:
		var spot = next - ROOMS[inside]
		hit = abs(spot.x) > 4.3 or spot.z > 4.6 or spot.z < -2.0
	if riding >= 0:
		fuel = max(0.0, fuel - abs(speed) * dt * 0.06)
		if fuel <= 0 or damage >= 100:
			speed = min(speed, 3.0)
	if hit:
		if riding >= 0 and speed > 8:
			damage = min(100.0, damage + speed)
			say("Çarptın! Tamirciye uğra")
		speed = 0.0
	else:
		player.position = next
	if riding >= 0:
		bikes[riding].position = player.position
		bikes[riding].rotation = Vector3(0, player.rotation.y, -x * speed * (0.015 if riding < car_index else 0.002))
		# Şaha kaldırma: arka teker ekseni etrafında döndür
		var up = holding(WHEELIE) and speed > 4 and riding < car_index
		lift = move_toward(lift, 0.6 if up else 0.0, dt * 2)
		var axle = Vector3(0, 0.31, 0.62)
		var turn = Basis(Vector3.RIGHT, lift)
		bikes[riding].position += player.basis * (axle - turn * axle)
		bikes[riding].rotation.x = lift
		rider.position = axle + turn * (Vector3(0, 0.98, 0.3) - axle)
		rider.rotation.x = lift
		if lift > 0.45:
			money += 1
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
	if riding < 0 and player.position.distance_to(bikes[car_index].position) < 3:
		riding = car_index
		speed = 0.0
		player.position = bikes[car_index].position
		player.rotation.y = bikes[car_index].rotation.y
		rider.visible = false
		return
	if riding >= 0:
		if speed > 2:
			say("Önce yavaşla")
			return
		bikes[riding].rotation.z = 0
		bikes[riding].rotation.x = 0
		bikes[riding].position.y = 0
		player.position += player.global_transform.basis.x
		riding = -1
		rider.visible = true
		speed = 0.0
		lift = 0.0
		rider.rotation.x = 0
		stand()
	elif near_npc() >= 0:
		talk_who = near_npc()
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
	confirm_new = false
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

func near_npc():
	for i in NPCS.size():
		if player.position.distance_to(NPCS[i][1]) < 3:
			return i
	return -1

func pay(cost):
	if money < cost:
		say("Paran yetmiyor")
		return false
	money -= cost
	return true

func start_quest():
	active = true
	time_left = QUESTS[quest % 4][3]
	say(QUESTS[quest % 4][0])

func answer(n):
	if n == 0:
		if talk_who == 0:
			start_quest()
		elif talk_who == 1 and pay(30):
			food = 100.0
			say("Afiyet olsun")
		elif talk_who == 2 and pay(100):
			say("Jilet gibi oldun!")
		elif talk_who == 4 and pay(15):
			water = 100.0
			say("Tavşan kanı, afiyet olsun")
		elif talk_who == 3 and pay(100):
			fuel = 100.0
			say("Depo full")
	elif n == 1:
		if talk_who == 0:
			if debt == 0:
				money += 500
				debt = 600
				say("Al 500, 600 getirirsin")
			elif pay(debt):
				debt = 0
				say("Aferin, sözünün erisin")
		elif talk_who == 1:
			if pay(45):
				food = 100.0
				water = 100.0
				say("Çit çit... keyfin yerine geldi")
		elif talk_who == 4:
			if pay(50):
				if randf() < 0.45:
					money += 120
					say("Okey attın! +120 TL")
				else:
					say("Masa gitti, hesap sende")
		elif talk_who == 2:
			say("Rıfat abi adam arıyormuş, meydanda oturuyor")
		elif talk_who == 3 and pay(150):
			damage = 0.0
			say("Sıfır gibi oldu")
	elif n == 2 and talk_who == 1:
		start_quest()
	go("game")

func text(x, y, s, size = 32, color = Color.WHITE):
	ui.draw_string(ThemeDB.fallback_font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func center_text(c, s, size, color):
	var f = ThemeDB.fallback_font
	var w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ui.draw_string_outline(f, c + Vector2(-w / 2, size * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, 0.8))
	ui.draw_string(f, c + Vector2(-w / 2, size * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func icon(kind, c):
	var white = Color.WHITE
	if kind == "GAZ":
		for dy in [-22, 4]:
			ui.draw_polyline(PackedVector2Array([c + Vector2(-26, dy + 18), c + Vector2(0, dy - 4), c + Vector2(26, dy + 18)]), white, 10, true)
	elif kind == "FREN":
		ui.draw_arc(c, 26, 0, TAU, 32, white, 7, true)
		ui.draw_rect(Rect2(c - Vector2(10, 10), Vector2(20, 20)), white)
	elif kind == "KORNA":
		ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -8), c + Vector2(-8, -8), c + Vector2(10, -24), c + Vector2(10, 24), c + Vector2(-8, 8), c + Vector2(-24, 8)]), white)
		ui.draw_arc(c + Vector2(10, 0), 18, -0.8, 0.8, 12, white, 5, true)
	elif kind == "KONUŞ":
		ui.draw_circle(c + Vector2(0, -4), 24, white)
		ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 6), c + Vector2(-26, 28), c + Vector2(0, 18)]), white)
	else:
		for x in [-22, 22]:
			ui.draw_arc(c + Vector2(x, 12), 14, 0, TAU, 20, white, 6, true)
		ui.draw_polyline(PackedVector2Array([c + Vector2(-22, 12), c + Vector2(-6, -8), c + Vector2(14, -8), c + Vector2(22, 12)]), white, 7, true)
		ui.draw_line(c + Vector2(14, -8), c + Vector2(8, -22), white, 6, true)

func button(r, s, action, main = false):
	var down = holding(r)
	if s in ["ŞAHA", "GAZ", "FREN", "KORNA", "BİN", "İN", "KONUŞ"]:
		var c = r.get_center()
		var radius = min(r.size.x, r.size.y) * (0.5 if not down else 0.46)
		ui.draw_circle(c + Vector2(0, 5), radius, Color(0, 0, 0, 0.35))
		ui.draw_circle(c, radius, Color(0.04, 0.05, 0.08, 0.6 if not down else 0.85))
		ui.draw_arc(c, radius, 0, TAU, 48, Color(0.95, 0.72, 0.15) if main else Color(1, 1, 1, 0.75), 4, true)
		icon(s, c)
		center_text(c + Vector2(0, radius + 16), s, 22, Color.WHITE)
	else:
		var box_style = StyleBoxFlat.new()
		box_style.bg_color = Color(0.95, 0.68, 0.12) if main else Color(0.06, 0.08, 0.12, 0.82)
		box_style.set_corner_radius_all(16)
		box_style.set_border_width_all(2)
		box_style.border_color = Color(1, 1, 1, 0.35)
		box_style.shadow_size = 8
		box_style.shadow_color = Color(0, 0, 0, 0.4)
		ui.draw_style_box(box_style, r)
		center_text(r.get_center(), s, 30, Color.WHITE)
	buttons.append([r, action])

func panel(r, color, border):
	var st = StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(18)
	st.set_border_width_all(4)
	st.border_color = border
	st.shadow_size = 12
	st.shadow_color = Color(0, 0, 0, 0.45)
	ui.draw_style_box(st, r)

# Motorların garaj ve menü için 3D görselleri
func make_shots():
	for i in 3:
		var vp = SubViewport.new()
		vp.size = Vector2i(400, 260)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		var holder = Node3D.new()
		vp.add_child(holder)
		var m = model(BIKES[i].file, holder)
		m.position.y = 0.31
		var light = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-35, 60, 0)
		light.light_energy = 1.6
		vp.add_child(light)
		var c = Camera3D.new()
		c.fov = 40
		vp.add_child(c)
		c.position = Vector3(2.7, 1.2, -1.1)
		c.look_at(Vector3(0, 0.55, 0))
		c.current = true
		shots.append(vp.get_texture())

func billboard(p, angle):
	if not cover:
		return
	var root = Node3D.new()
	add_child(root)
	root.position = p
	root.rotation.y = angle
	var quad = QuadMesh.new()
	quad.size = Vector2(4.5, 4.5)
	var m = StandardMaterial3D.new()
	m.albedo_texture = cover
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pic = MeshInstance3D.new()
	pic.mesh = quad
	pic.material_override = m
	pic.position.y = 4.0
	root.add_child(pic)
	for x in [-1.8, 1.8]:
		var pole = box(Vector3.ZERO, Vector3(0.18, 1.8, 0.18), Color(0.1, 0.1, 0.12))
		pole.reparent(root, false)
		pole.position = Vector3(x, 0.9, -0.05)

func spawn_extras():
	# Akan trafik
	var colors = [Color(0.9, 0.9, 0.92), Color(0.75, 0.1, 0.1), Color(0.95, 0.75, 0.1), Color(0.1, 0.25, 0.5)]
	for i in 6:
		var car_node = Node3D.new()
		add_child(car_node)
		var parts = [[Vector3(0, 0.6, 0), Vector3(1.6, 0.55, 3.6), colors[i % 4]], [Vector3(0, 1.1, 0.2), Vector3(1.45, 0.5, 1.8), Color(0.07, 0.09, 0.14)]]
		for x in [-0.8, 0.8]:
			for z in [-1.2, 1.2]:
				parts.append([Vector3(x, 0.32, z), Vector3(0.25, 0.64, 0.64), Color(0.04, 0.04, 0.04)])
		for q in parts:
			var piece = box(Vector3.ZERO, q[1], q[2])
			piece.reparent(car_node, false)
			piece.position = q[0]
		var dir = 1.0 if i % 2 == 0 else -1.0
		var lane = [-36, -12, 12, 36][i % 4] + dir * 1.7
		car_node.position = Vector3(lane, 0, -55 + i * 20)
		car_node.rotation.y = PI if dir > 0 else 0.0
		traffic.append({"node": car_node, "dir": dir})
	# Yerden para toplama
	for i in 12:
		var coin = Node3D.new()
		add_child(coin)
		coin.position = Vector3([-12, 12, -36, 36][i % 4], 0.8, -50 + i * 9)
		for k in 3:
			var note = box(Vector3.ZERO, Vector3(0.8, 0.09, 0.42), Color(0.25, 0.65, 0.3), true)
			note.reparent(coin, false)
			note.position = Vector3(0, k * 0.11, 0)
			var band = box(Vector3.ZERO, Vector3(0.16, 0.095, 0.44), Color(1.0, 0.65, 0.15), true)
			band.reparent(coin, false)
			band.position = note.position
		coins.append(coin)

func update_world(dt):
	for t in traffic:
		var ahead = t.node.position + Vector3(0, 0, t.dir * 3.5)
		if ahead.distance_to(player.position) > 2.5:
			t.node.position.z += t.dir * dt * 7
		if abs(t.node.position.z) > 62:
			t.node.position.z = -62 * t.dir
	for c in coins:
		c.rotate_y(dt * 3)
		if c.visible and c.position.distance_to(player.position + Vector3.UP * 0.8) < 1.6:
			c.visible = false
			money += 50
			say("+50 TL buldun")
	food = max(0.0, food - dt * 0.2)
	water = max(0.0, water - dt * 0.3)
	if player.position.distance_to(SPOTS[0]) < 3:
		food = 100.0
	if player.position.distance_to(SPOTS[1]) < 3:
		water = 100.0
	# Gece ve gündüz
	var light = clamp(sin((clock - 360.0) / 1440.0 * TAU) * 1.6 + 0.3, 0.12, 1.3)
	sun_ref.light_energy = light

func set_sens(step):
	sens = clamp(sens + step, 1, 10)
	FileAccess.open("user://hassas.dat", FileAccess.WRITE).store_var(sens)

# Para destesi çizimi
func cash(p, k = 1.0):
	for i in 3:
		var r = Rect2(p + Vector2(-34, 8 - i * 14) * k, Vector2(68, 26) * k)
		ui.draw_rect(r, Color(0.2, 0.55, 0.25))
		ui.draw_rect(r, Color(0.07, 0.25, 0.1), false, 2.0)
		ui.draw_rect(r.grow(-5 * k), Color(0.55, 0.82, 0.5), false, 2.0)
	ui.draw_rect(Rect2(p + Vector2(-9, -20) * k, Vector2(18, 54) * k), Color(1.0, 0.65, 0.15))

func gauge(p, kind, value):
	ui.draw_rect(Rect2(p, Vector2(62, 62)), Color(0.05, 0.07, 0.1, 0.8))
	var h = 62.0 * value / 100.0
	ui.draw_rect(Rect2(p + Vector2(0, 62 - h), Vector2(62, h)), Color(0.3, 0.68, 0.32) if value > 25 else Color(0.8, 0.2, 0.15))
	ui.draw_rect(Rect2(p, Vector2(62, 62)), Color(1, 1, 1, 0.6), false, 3.0)
	var c = p + Vector2(31, 31)
	var w = Color.WHITE
	if kind == 0:
		ui.draw_circle(c + Vector2(-8, -5), 10, w)
		ui.draw_circle(c + Vector2(8, -5), 10, w)
		ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -1), c + Vector2(17, -1), c + Vector2(0, 18)]), w)
	elif kind == 1:
		ui.draw_line(c + Vector2(-13, -16), c + Vector2(13, 16), w, 6)
		ui.draw_line(c + Vector2(13, -16), c + Vector2(-13, 16), w, 6)
		ui.draw_circle(c + Vector2(13, -14), 7, w)
	else:
		ui.draw_circle(c + Vector2(0, 6), 12, w)
		ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-11, 1), c + Vector2(0, -18), c + Vector2(11, 1)]), w)

func loop_sound(samples, period, volume):
	var data = PackedByteArray()
	for i in samples:
		data.append(int((float(i % period) / period - 0.5) * volume) + randi_range(-6, 6))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.data = data
	var p = AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = -10
	add_child(p)
	return p

func spawn_town():
	# Kapaktaki gibi basık beyaz sedan
	var sedan = Node3D.new()
	add_child(sedan)
	var white = Color(0.93, 0.93, 0.95)
	var black = Color(0.05, 0.05, 0.07)
	var parts = [[Vector3(0, 0.52, 0), Vector3(1.75, 0.45, 4.1), white], [Vector3(0, 0.98, 0.3), Vector3(1.6, 0.48, 1.9), black], [Vector3(0, 1.25, 0.3), Vector3(1.55, 0.08, 1.55), white], [Vector3(0, 0.34, 0), Vector3(1.8, 0.14, 4.15), black], [Vector3(0, 0.55, -2.07), Vector3(0.7, 0.2, 0.04), black], [Vector3(0, 0.38, -2.09), Vector3(0.55, 0.14, 0.04), white]]
	for x in [-0.62, 0.62]:
		parts.append([Vector3(x, 0.56, -2.07), Vector3(0.38, 0.18, 0.04), Color(0.75, 0.9, 1.0)])
		parts.append([Vector3(x, 0.56, 2.07), Vector3(0.38, 0.18, 0.04), Color(0.9, 0.1, 0.05)])
	for q in parts:
		var piece = box(Vector3.ZERO, q[1], q[2])
		piece.reparent(sedan, false)
		piece.position = q[0]
	for x in [-0.86, 0.86]:
		for z in [-1.35, 1.35]:
			for ring in [[0.34, 0.26, black], [0.2, 0.28, Color(0.7, 0.72, 0.75)]]:
				var w = cyl(Vector3.ZERO, ring[0], ring[0], ring[1], ring[2])
				w.reparent(sedan, false)
				w.position = Vector3(x, 0.34, z)
				w.rotation.z = PI / 2
	sedan.position = Vector3(5, 0, 2)
	car_index = bikes.size()
	bikes.append(sedan)
	# Esnaf
	for i in range(1, NPCS.size()):
		var n = model("rider", self)
		pose_stand(n)
		n.position = NPCS[i][1] + Vector3.UP * 0.75
		label(NPCS[i][1] + Vector3.UP * 2.3, 0.0, NPCS[i][0])
	if kit("cars/sedan-sports", Vector3.ZERO, Vector3(0, 0, 4.2), PI):
		var model_car = get_child(get_child_count() - 1)
		for c in sedan.get_children():
			c.queue_free()
		model_car.reparent(sedan, false)
	build_rooms()
	engine = loop_sound(2205, 245, 70)
	engine.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	engine.stream.loop_end = 2205
	step_sound = loop_sound(700, 180, 40)

func update_town(dt):
	if riding >= 0:
		engine.pitch_scale = 0.7 + abs(speed) / 12.0
		if not engine.playing:
			engine.play()
	else:
		engine.stop()
		step_time -= dt
		if abs(speed) > 1 and step_time <= 0:
			step_sound.play()
			step_time = 0.36
	if active:
		var q = QUESTS[quest % 4]
		time_left -= dt
		marker.position = q[1] + Vector3.UP * 0.08
		if player.position.distance_to(q[1]) < 4:
			money += q[2]
			say("Görev tamam, +%d TL" % q[2])
			quest += 1
			active = false
			save_game()
		elif time_left <= 0:
			active = false
			say("Süre bitti, tekrar dene")

func near_door():
	for i in ROOMS.size():
		if player.position.distance_to(SPOTS[i]) < 3.5:
			return i
	return -1

func door():
	if inside >= 0:
		player.position = SPOTS[inside]
		inside = -1
	else:
		inside = near_door()
		if inside < 0:
			return
		player.position = ROOMS[inside] + Vector3(0, 0, 3.5)
		player.rotation.y = 0.0
	yaw = 0.0
	speed = 0.0
	cam.position = player.position + Vector3(0, 4.8, 3.3)

func switch_view():
	first_person = not first_person
	yaw = 0.0
	pitch = 0.0

func tesbih():
	racon += 1
	step_sound.play()
	say("Tesbih şak şak... Racon: %d" % racon)

# Dükkân içleri
func goods(o, x, z, width, colors):
	for level in 3:
		box(o + Vector3(x, 0.6 + level * 0.75, z), Vector3(width, 0.08, 0.7), Color(0.4, 0.25, 0.14))
		var count = int(width / 0.45)
		for i in count:
			var h = 0.3 + 0.12 * ((i + level) % 3)
			box(o + Vector3(x - width / 2 + 0.25 + i * 0.45, 0.64 + level * 0.75 + h / 2, z), Vector3(0.3, h, 0.35), colors[(i + level * 2) % colors.size()])

func build_rooms():
	var names = ["NURİ BAKKALİYE", "HÜSNÜ ÇAY OCAĞI", "BERBER SELİM", "USTA OTO MOTOR"]
	var walls_color = [Color(0.85, 0.75, 0.55), Color(0.45, 0.6, 0.45), Color(0.6, 0.72, 0.8), Color(0.45, 0.45, 0.48)]
	var snacks = [Color(0.85, 0.1, 0.1), Color(1.0, 0.75, 0.05), Color(0.1, 0.35, 0.8), Color(0.15, 0.6, 0.25), Color(0.95, 0.45, 0.05), Color(0.55, 0.15, 0.6)]
	var wood = Color(0.45, 0.28, 0.15)
	for r in 4:
		var o = ROOMS[r]
		box(o + Vector3(0, -0.06, 0), Vector3(10, 0.1, 10), Color(0.55, 0.5, 0.45))
		box(o + Vector3(0, 1.6, -5), Vector3(10, 3.2, 0.2), walls_color[r])
		for side in [-5, 5]:
			box(o + Vector3(side, 1.6, 0), Vector3(0.2, 3.2, 10), walls_color[r].darkened(0.15))
		label(o + Vector3(0, 2.85, -4.85), 0.0, names[r])
		var lamp = OmniLight3D.new()
		lamp.position = o + Vector3(0, 3.0, 0)
		lamp.omni_range = 9.0
		lamp.light_color = Color(1.0, 0.85, 0.65)
		add_child(lamp)
		box(o + Vector3(0, 0.5, -2.6), Vector3(3.6, 1.0, 0.6), wood)
	# Bakkal: raflar, gazoz dolabı, ekmek, veresiye defteri
	var b = ROOMS[0]
	goods(b, -2.9, -4.5, 3.4, snacks)
	goods(b, 2.9, -4.5, 3.4, snacks)
	box(b + Vector3(4.4, 1.1, -1.0), Vector3(0.8, 2.2, 1.8), Color(0.8, 0.05, 0.05))
	for i in 9:
		cyl(b + Vector3(3.95, 0.6 + (i / 3) * 0.6, -1.5 + (i % 3) * 0.5), 0.1, 0.05, 0.4, snacks[i % 6])
	for i in 6:
		ball(b + Vector3(-4.2, 0.75, -1.8 + i * 0.35), 0.2, Color(0.8, 0.55, 0.2))
	box(b + Vector3(-4.2, 0.3, -0.9), Vector3(0.8, 0.6, 2.4), wood)
	box(b + Vector3(1.2, 1.04, -2.5), Vector3(0.5, 0.06, 0.35), Color(0.1, 0.2, 0.5))
	label(b + Vector3(1.2, 1.35, -2.4), 0.0, "Veresiye")
	# Çay ocağı: masalar, tabureler, ince belli, semaver
	var c = ROOMS[1]
	for spot in [Vector3(-3, 0, 1), Vector3(3, 0, 1), Vector3(-3, 0, -1.6), Vector3(3, 0, -1.6)]:
		cyl(c + spot + Vector3.UP * 0.75, 0.6, 0.6, 0.08, wood)
		cyl(c + spot + Vector3.UP * 0.37, 0.08, 0.08, 0.74, Color(0.1, 0.1, 0.1))
		for k in [-0.3, 0.3]:
			cyl(c + spot + Vector3(k, 0.9, 0), 0.05, 0.08, 0.2, Color(0.7, 0.15, 0.05))
			cyl(c + spot + Vector3(k * 3.3, 0.25, 0), 0.25, 0.25, 0.5, Color(0.2, 0.3, 0.6))
	cyl(c + Vector3(-1.2, 1.4, -2.6), 0.3, 0.25, 0.8, Color(0.75, 0.76, 0.8))
	# Berber: aynalar, koltuklar, berber direği
	var d = ROOMS[2]
	for x in [-3.2, 0.0, 3.2]:
		box(d + Vector3(x, 1.7, -4.85), Vector3(1.6, 1.4, 0.06), Color(0.75, 0.88, 0.95))
		box(d + Vector3(x, 0.95, -4.6), Vector3(1.8, 0.1, 0.5), wood)
	for x in [-3.2, 3.2]:
		box(d + Vector3(x, 0.55, -3.0), Vector3(0.9, 0.25, 0.8), Color(0.55, 0.05, 0.05))
		box(d + Vector3(x, 1.1, -2.65), Vector3(0.9, 1.0, 0.15), Color(0.55, 0.05, 0.05))
		cyl(d + Vector3(x, 0.22, -3.0), 0.3, 0.1, 0.44, Color(0.7, 0.7, 0.72))
	for i in 8:
		cyl(d + Vector3(4.7, 0.8 + i * 0.2, 1.0), 0.18, 0.18, 0.2, [Color.WHITE, Color.RED, Color.WHITE, Color.BLUE][i % 4])
	# Tamirci: lastikler, alet panosu, varil
	var t = ROOMS[3]
	for i in 4:
		for k in 3 - i % 2:
			cyl(t + Vector3(-4.2, 0.15 + k * 0.3, -2.0 + i * 1.1), 0.45, 0.45, 0.26, Color(0.06, 0.06, 0.06))
	box(t + Vector3(-2.8, 1.7, -4.85), Vector3(3.0, 1.6, 0.06), wood)
	for i in 8:
		box(t + Vector3(-4.0 + i * 0.35, 1.7, -4.78), Vector3(0.1, 0.5 + (i % 3) * 0.2, 0.05), Color(0.75, 0.76, 0.8))
	for i in 3:
		cyl(t + Vector3(4.1, 0.6, -3.5 + i * 1.0), 0.4, 0.4, 1.2, snacks[i])

func draw_ui():
	buttons.clear()
	if page == "menu":
		ui.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(800, 0), Vector2(800, 720), Vector2(0, 720)]), PackedColorArray([Color(0, 0, 0, 0.75), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.75)]))
		panel(Rect2(90, 24, 460, 186), Color(0.04, 0.04, 0.06, 0.94), Color(0.82, 0.09, 0.1))
		center_text(Vector2(320, 68), "ARKA", 66, Color.WHITE)
		center_text(Vector2(320, 134), "SOKAK 3D", 70, Color(0.93, 0.12, 0.12))
		center_text(Vector2(320, 186), "mahallenin hikâyesi", 24, Color(0.95, 0.8, 0.45))
		button(Rect2(90, 234, 460, 140), "DEVAM ET", go.bind("game"), true)
		button(Rect2(90, 396, 220, 96), "GARAJ", go.bind("garage"))
		button(Rect2(330, 396, 220, 96), "MODİFİYE", go.bind("mod"))
		button(Rect2(90, 512, 220, 96), "EMİN MİSİN?" if confirm_new else "YENİ OYUN", new_game)
		button(Rect2(330, 512, 220, 96), "AYARLAR", go.bind("settings"))
		panel(Rect2(1170, 28, 400, 206), Color(0.04, 0.06, 0.09, 0.92), Color(1, 1, 1, 0.18))
		center_text(Vector2(1370, 70), "GÜN %d" % day, 48, Color.WHITE)
		panel(Rect2(1200, 108, 340, 68), Color(0.95, 0.9, 0.78), Color(0.6, 0.45, 0.2))
		cash(Vector2(1248, 142), 0.8)
		center_text(Vector2(1400, 142), "%d TL" % money, 40, Color(0.55, 0.95, 0.45))
		center_text(Vector2(1370, 204), "Motor: " + BIKES[selected].name, 24, Color(1.0, 0.65, 0.55))
		panel(Rect2(1170, 254, 400, 150), Color(0.04, 0.06, 0.09, 0.92), Color(0.82, 0.09, 0.1))
		center_text(Vector2(1370, 298), "GÜNÜN İŞİ", 30, Color(0.95, 0.72, 0.15))
		center_text(Vector2(1370, 358), PLACES[job % 4] + "  •  +250 TL", 30, Color.WHITE)
		panel(Rect2(1170, 424, 400, 270), Color(0.04, 0.06, 0.09, 0.92), Color(0.95, 0.72, 0.15))
		ui.draw_texture_rect(shots[selected], Rect2(1170, 429, 400, 260), false)
	elif page == "mod":
		ui.draw_rect(Rect2(0, 0, 1600, 720), Color(0.05, 0.09, 0.12, 0.92))
		button(Rect2(40, 30, 200, 80), "GERİ", go.bind("menu"))
		text(1250, 85, "%d TL" % money, 40)
		text(150, 210, "Neon altı (500 TL)", 40)
		for i in 5:
			button(Rect2(150 + i * 265, 240, 240, 100), NEONS[i][0], set_neon.bind(i), neon == i)
		text(150, 450, "Korna", 40)
		var horns = [["KALIN", 0.7], ["NORMAL", 1.0], ["CIRTLAK", 1.5]]
		for i in 3:
			button(Rect2(150 + i * 440, 480, 400, 100), horns[i][0], set_horn.bind(horns[i][1]), horn_pitch == horns[i][1])
		if msg_time > 0:
			text(600, 660, msg, 34, Color.YELLOW)
			msg_time -= get_process_delta_time()
	elif page == "settings":
		ui.draw_rect(Rect2(0, 0, 1600, 720), Color(0.05, 0.09, 0.12, 0.92))
		button(Rect2(40, 30, 200, 80), "GERİ", go.bind("menu"))
		button(Rect2(500, 220, 600, 110), "SES: " + ("AÇIK" if sound else "KAPALI"), toggle_sound)
		button(Rect2(500, 370, 600, 110), "KAMERA: " + ("UZAK" if far_cam else "YAKIN"), toggle_cam)
		center_text(Vector2(800, 570), "Kamera hassasiyeti: %d" % sens, 40, Color.WHITE)
		button(Rect2(350, 525, 140, 95), "-", set_sens.bind(-1))
		button(Rect2(1110, 525, 140, 95), "+", set_sens.bind(1))
	elif page == "garage":
		ui.draw_rect(Rect2(0, 0, 1600, 720), Color(0.05, 0.09, 0.12))
		button(Rect2(40, 30, 200, 80), "GERİ", go.bind("menu"))
		cash(Vector2(1190, 70))
		text(1250, 85, "%d TL" % money, 40)
		for i in 3:
			var px = 100 + i * 480
			panel(Rect2(px + 10, 130, 420, 510), Color(0.1, 0.12, 0.16), Color(0.95, 0.72, 0.15) if selected == i else Color(1, 1, 1, 0.15))
			ui.draw_texture_rect(shots[i], Rect2(px + 20, 140, 400, 260), false)
			text(px + 40, 430, BIKES[i].name, 44)
			text(px + 40, 478, "Hız %d km/sa" % int(BIKES[i].speed * 4.5), 30)
			var label = "KULLANIMDA" if selected == i else ("SEÇ" if i in owned else "%d TL" % BIKES[i].price)
			button(Rect2(px + 40, 510, 360, 100), label, buy.bind(i), selected != i)
		if msg_time > 0:
			text(600, 650, msg, 34, Color.YELLOW)
			msg_time -= get_process_delta_time()
	elif page == "talk":
		var who = NPCS[talk_who]
		panel(Rect2(100, 270, 380, 62), Color(0.95, 0.72, 0.15), Color(0.6, 0.45, 0.1))
		center_text(Vector2(290, 301), who[0], 30, Color.WHITE)
		panel(Rect2(100, 340, 1000, 90), Color(0, 0, 0, 0.8), Color(1, 1, 1, 0.15))
		text(130, 397, who[2])
		for i in who[3].size():
			button(Rect2(100, 442 + i * 68, 1000, 62), who[3][i], answer.bind(i))
	else:
		ui.draw_rect(Rect2(30, 30, 200, 200), Color(0.1, 0.15, 0.2, 0.85))
		for w in walls:
			dot(w, Color.GRAY)
		dot(SPOTS[job % 4], Color.YELLOW)
		dot(bikes[selected].position, Color.CYAN)
		dot(SPOTS[inside] if inside >= 0 else player.position, Color.RED)
		text(30, 270, "Görev: " + PLACES[job % 4], 30, Color.BLACK)
		center_text(Vector2(1420, 50), "%02d:%02d   Gün %d" % [int(clock) / 60, int(clock) % 60, day], 32, Color.WHITE)
		panel(Rect2(1240, 74, 330, 76), Color(0.95, 0.9, 0.78, 0.95), Color(0.6, 0.45, 0.2))
		cash(Vector2(1295, 112), 0.9)
		center_text(Vector2(1450, 112), "%d TL" % money, 40, Color(0.55, 0.95, 0.45))
		gauge(Vector2(250, 30), 0, 100.0 - damage)
		text(250, 130, "Benzin %%%d" % int(fuel), 28, Color.WHITE if fuel > 20 else Color.RED)
		if active:
			text(420, 225, "%s  •  %d sn" % [QUESTS[quest % 4][0], int(time_left)], 32, Color.YELLOW)
		if debt > 0:
			text(250, 166, "Rıfat'a borç: %d TL" % debt, 26, Color(1.0, 0.6, 0.5))
		gauge(Vector2(322, 30), 1, food)
		gauge(Vector2(394, 30), 2, water)
		if riding >= 0:
			var dial = Vector2(800, 620)
			ui.draw_circle(dial, 80, Color(0, 0, 0, 0.55))
			ui.draw_arc(dial, 68, PI * 0.75, PI * 2.25, 48, Color(1, 1, 1, 0.25), 8, true)
			var part = clamp(abs(speed) / 26.0, 0.0, 1.0)
			ui.draw_arc(dial, 68, PI * 0.75, PI * (0.75 + 1.5 * part), 48, Color(0.95, 0.72, 0.15), 8, true)
			center_text(dial, str(int(abs(speed) * 4.5)), 46, Color.WHITE)
			center_text(dial + Vector2(0, 40), "km/sa", 18, Color.WHITE)
		if msg_time > 0:
			text(420, 170, msg, 34, Color.BLACK)
		button(Rect2(700, 20, 200, 70), "MENÜ", go.bind("menu"))
		var center = stick_from if stick_id >= 0 else Vector2(180, 560)
		ui.draw_circle(center, 90, Color(0, 0, 0, 0.25))
		ui.draw_circle(center + stick * 60, 35, Color.WHITE)
		var label = "İN" if riding >= 0 else ("KONUŞ" if near_npc() >= 0 else "BİN")
		button(Rect2(1400, 400, 160, 100), label, act, true)
		button(Rect2(1420, 165, 150, 80), "1. ŞAHIS" if not first_person else "3. ŞAHIS", switch_view)
		if riding < 0:
			button(Rect2(1210, 300, 160, 90), "TESBİH", tesbih)
			if inside >= 0 or near_door() >= 0:
				button(Rect2(1210, 420, 160, 100), "ÇIK" if inside >= 0 else "GİR", door, true)
		if riding >= 0:
			button(GAS, "GAZ", Callable(self, "nothing"), true)
			button(BRAKE, "FREN", Callable(self, "nothing"))
			button(Rect2(1180, 440, 170, 100), "KORNA", horn.play)
			button(WHEELIE, "ŞAHA", nothing)

func set_neon(i):
	if i != neon and i > 0:
		if money < 500:
			say("Paran yetmiyor")
			return
		money -= 500
	neon = i
	save_game()

func set_horn(p):
	horn_pitch = p
	horn.pitch_scale = p
	horn.play()

func toggle_sound():
	sound = not sound
	AudioServer.set_bus_mute(0, not sound)

func toggle_cam():
	far_cam = not far_cam

func new_game():
	if not confirm_new:
		confirm_new = true
		return
	DirAccess.remove_absolute("user://kayit.dat")
	DirAccess.remove_absolute("user://ek.dat")
	get_tree().reload_current_scene()

func dot(p, c):
	ui.draw_rect(Rect2(125 + p.x * 1.4, 125 + p.z * 1.4, 10, 10), c)

func nothing():
	pass
