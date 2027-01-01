extends SceneTree

var g
var out_dir := "res://../tools/shots/godot/"

func _wait(n: int = 3) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("no image for ", name)
		return
	var path := ProjectSettings.globalize_path("res://").path_join("../tools/shots/godot/" + name + ".png")
	img.save_png(path)
	print("shot ", name, " ", img.get_width(), "x", img.get_height())

func _spot(id: String) -> Dictionary:
	for c in Rules.story.chapters:
		for p in c.spots:
			if p.id == id:
				return p
	return {}

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var scene: PackedScene = load("res://scenes/main.tscn")
	g = scene.instantiate()
	root.add_child(g)
	_run()

func _run() -> void:
	await process_frame
	root.content_scale_factor = 1.0
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _wait(12)
	await _shot("00_splash")
	if g.splash != null:
		g._begin_game()
		await create_timer(0.9).timeout
	await _wait(6)
	await _shot("01_menu")
	g.choose()
	await _shot("02_choose")
	g.s = Rules.fresh("paedyn")
	g.save()
	g.cinema()
	await _wait(20)
	await _shot("03_cinema")
	g.close()
	g.s = Rules.fresh("paedyn")
	g.set_play()
	await _wait(4)
	await _shot("10_play_palace")
	g.tour(true)
	await _wait(8)
	await _shot("34_tour_hero")
	g.tour_step = 4
	g._show_tour_step()
	await _wait(8)
	await _shot("35_tour_satchel")
	g.close()
	g.intro()
	await _shot("04_intro")
	g.close()
	g.s["clues"] = ["doc", "seal"]
	g.s["chapter"] = 1
	g.s["links"] = [0]
	g.s["x"] = 1050.0
	g.s["y"] = 575.0
	g.set_play()
	await _wait(3)
	await _shot("13_play_market")
	g.examine(_spot("a"))
	await _wait(30)
	await _shot("14_dialogue_adena")
	g.close()
	g.examine(_spot("r"))
	await _wait(30)
	await _shot("15_dialogue_room")
	g.close()
	await _wait(3)
	g.s["clues"] = ["doc", "seal", "guard", "witness", "ribbon", "letter"]
	g.s["chapter"] = 1
	g.s["links"] = [0, 1]
	g.board()
	await _shot("16_board")
	g.close()
	g.atlas()
	await _shot("17_atlas")
	g.close()
	g.satchel()
	await _shot("18_satchel")
	g.close()
	g.pause_menu()
	await _shot("08_pause")
	g.timeline()
	await _shot("09_timeline")
	g.settings(func(): g.pause_menu(), true)
	await _shot("11_settings")
	g.help(func(): g.close())
	await _shot("12_help")
	g.close()
	g.s["ending"] = "The Truth Revealed"
	g.s["pact"] = 0
	g.ending()
	await _shot("19_ending")
	g.close()
	DisplayServer.window_set_size(Vector2i(520, 900))
	await _wait(10)
	g.menu()
	await _shot("20_compact_menu")
	g.s = Rules.fresh("paedyn")
	g.s["chapter"] = 1
	g.s["clues"] = ["doc", "seal"]
	g.s["x"] = 1050.0
	g.s["y"] = 575.0
	g.close()
	g.set_play()
	g.examine(_spot("a"))
	await _wait(30)
	await _shot("21_compact_dialogue")
	g.close()
	g.pause_menu()
	await _shot("22_compact_pause")
	g.choose()
	await _shot("23_compact_choose")
	g.s = Rules.fresh("paedyn")
	g.s["chapter"] = 1
	g.s["clues"] = ["doc", "seal", "guard", "witness", "ribbon", "letter"]
	g.s["links"] = [0]
	g.s["x"] = 1050.0
	g.s["y"] = 575.0
	g.close()
	g.board()
	await _shot("24_compact_board")
	g.atlas()
	await _shot("25_compact_atlas")
	g.satchel()
	await _shot("26_compact_satchel")
	g.timeline()
	await _shot("27_compact_timeline")
	g.help(func(): g.close())
	await _shot("28_compact_help")
	g.close()
	DisplayServer.window_set_size(Vector2i(900, 420))
	await _wait(10)
	g.menu()
	await _shot("30_short_menu")
	g.s = Rules.fresh("paedyn")
	g.s["chapter"] = 1
	g.s["x"] = 1050.0
	g.s["y"] = 575.0
	g.close()
	g.set_play()
	await _shot("31_short_play")
	g.examine(_spot("a"))
	await _wait(30)
	await _shot("32_short_dialogue")
	g.close()
	g.pause_menu()
	await _shot("33_short_pause")
	quit(0)
