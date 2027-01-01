extends SceneTree

const R = preload("res://scripts/rules.gd")
var g
var fails := 0

func check(ok: bool, msg: String) -> void:
	if ok:
		print("ok: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)

func _wait(n: int = 2) -> void:
	for i in n:
		await process_frame

func _buttons(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Button and c.visible:
			out.append(c)
		_buttons(c, out)

func _press_text(node: Node, text: String) -> bool:
	var bs: Array = []
	_buttons(node, bs)
	for b in bs:
		if b.text == text or b.text == "✦ " + text + " ✦":
			b.emit_signal("pressed")
			return true
	return false

func _drive_say(choice: int = -2) -> bool:
	for i in 80:
		await _wait(1)
		if not g.dlg.visible:
			return true
		if g.advance_cb.is_valid():
			g.advance_cb.call()
			continue
		var bs: Array = []
		_buttons(g.dlg_nav, bs)
		if bs.is_empty():
			continue
		if choice == -1:
			bs[bs.size() - 1].emit_signal("pressed")
			return true
		elif choice >= 0:
			if choice < bs.size():
				bs[choice].emit_signal("pressed")
			else:
				check(false, "choice index %d missing (only %d buttons)" % [choice, bs.size()])
				bs[0].emit_signal("pressed")
			return true
		else:
			if bs[0].text == "Continue":
				bs[0].emit_signal("pressed")
				continue
			return false
	return false

func _press_continue() -> void:
	for i in 10:
		await _wait(2)
		if not g.overlay.visible:
			return
		if _press_text(g.overlay, "Continue"):
			continue
		return

func _spot(id: String) -> Dictionary:
	for c in R.story.chapters:
		for p in c.spots:
			if p.id == id:
				return p
	return {}

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	g = scene.instantiate()
	root.add_child(g)
	_run()

func _run() -> void:
	await _wait(4)
	check(g.overlay.visible and g.s.is_empty(), "menu opens on start")
	check(g.world.map_tex != null and g.world.cloud_tex != null, "map and cloud textures load")
	g.choose()
	await _wait(2)
	var bs: Array = []
	_buttons(g.overlay, bs)
	check(bs.size() >= 3, "hero picker shows portrait buttons and Back")
	g.s = R.fresh("paedyn")
	g.save()
	g.cinema()
	await _wait(4)
	var cb: Array = []
	_buttons(g.overlay, cb)
	check(cb.size() >= 1, "prologue shows Enter Ilya")
	g.close()
	g.s = R.fresh("paedyn")
	g.set_play()
	await _wait(2)
	g.intro()
	await _wait(2)
	check(g.overlay.visible, "chapter card opens")
	await _press_continue()
	check(not g.overlay.visible and not g.wide, "chapter card closes and play starts")
	check(g.hud.visible, "HUD visible in play")
	g.help(func(): g.close())
	await _wait(2)
	check(_press_text(g.overlay, "Take the tour"), "help offers the tour")
	await _wait(4)
	check(g.tour_layer.visible and g.busy(), "tour opens and blocks input")
	check(_press_text(g.tour_layer, "Next"), "tour has Next")
	await _wait(4)
	var tb: Array = []
	_buttons(g.tour_layer, tb)
	for tb2 in tb:
		if tb2.text == "Skip tour":
			tb2.emit_signal("pressed")
	await _wait(3)
	check(not g.tour_layer.visible and not g.busy(), "tour closes with Skip tour")
	var r := _spot("r")
	g.examine(r)
	await _wait(2)
	check(g.room_view.visible and g.room_view.kind == "archive", "archive room shown for examine")
	await _drive_say(0)
	await _wait(2)
	check(g.dlg.visible, "wrong answer keeps the dialogue open with retry")
	await _drive_say(1)
	await _wait(2)
	await _drive_say()
	await _wait(2)
	check(g.s.clues.has("doc"), "right answer records the clue")
	check(not g.s.clues.has("seal"), "seal not yet found")
	check(not g.room_view.visible, "room hides after dialogue closes")
	g.examine(_spot("f"))
	await _wait(2)
	await _drive_say()
	await _wait(3)
	check(g.overlay.visible and g.s.chapter == 1, "chapter advances to 2 after both clues")
	await _press_continue()
	check(not g.overlay.visible, "chapter narration chain closes")
	g.board()
	await _wait(6)
	var cards: Array = []
	_buttons(g.overlay, cards)
	var found_doc := false
	var found_seal := false
	for b in cards:
		if b.text == R.story.clues["doc"]:
			found_doc = true
			b.emit_signal("pressed")
			break
	check(found_doc, "board shows the doc card")
	await _wait(6)
	cards = []
	_buttons(g.overlay, cards)
	for b in cards:
		if b.text == R.story.clues["seal"]:
			found_seal = true
			b.emit_signal("pressed")
			break
	check(found_seal, "board shows the seal card")
	await _wait(6)
	check(g.s.links.has(0), "board connects doc + seal")
	check(_press_text(g.overlay, "Close"), "board has a Close button")
	await _wait(3)
	g.atlas()
	await _wait(3)
	check(_press_text(g.overlay, "Marketplace"), "atlas shows the unlocked Marketplace pin")
	await _wait(3)
	check(not g.overlay.visible and is_equal_approx(float(g.s.x), 715.0) and is_equal_approx(float(g.s.y), 575.0), "atlas pin moves the player")
	g.satchel()
	await _wait(3)
	check(g.overlay.visible and _press_text(g.overlay, "Close"), "satchel opens and closes")
	await _wait(2)
	g.pause_menu()
	await _wait(2)
	check(g.overlay.visible and g.paused and g.synth.held, "pause menu freezes audio")
	g.timeline()
	await _wait(2)
	check(_press_text(g.overlay, "Back"), "timeline has Back")
	await _wait(3)
	g.settings(func(): g.pause_menu(), true)
	await _wait(2)
	check(_press_text(g.overlay, "Hint arrows: on"), "settings toggles hint arrows")
	await _wait(3)
	check(not g.arrows, "hint arrows off after toggle")
	check(_press_text(g.overlay, "Hint arrows: off"), "settings toggles hint arrows back")
	await _wait(3)
	check(g.arrows, "hint arrows on again")
	check(_press_text(g.overlay, "Button sounds: on"), "settings has button sounds toggle")
	await _wait(3)
	check(not g.synth.ui_on, "button sounds off after toggle")
	check(_press_text(g.overlay, "Button sounds: off"), "settings toggles button sounds back")
	await _wait(3)
	check(g.synth.ui_on, "button sounds on again")
	g.settings(func(): g.pause_menu(), true)
	await _wait(1)
	check(_press_text(g.overlay, "Motion: full"), "motion toggle works")
	await _wait(3)
	check(g.calm, "reduced motion saved")
	_press_text(g.overlay, "Motion: reduced")
	await _wait(3)
	g.help(func(): g.close())
	await _wait(2)
	check(_press_text(g.overlay, "Got it"), "help closes with Got it")
	await _wait(3)
	check(not g.overlay.visible and not g.paused and not g.synth.held, "close unpauses")
	g.s["ending"] = "The Truth Revealed"
	g.s["pact"] = 0
	g.ending()
	await _wait(3)
	check(g.overlay.visible, "ending card opens")
	check(_press_text(g.overlay, "Continue"), "ending card has Continue")
	await _wait(3)
	check(g.overlay.visible and g.s.is_empty(), "ending Continue returns to the menu")
	check(FileAccess.file_exists("user://ilya-save.json"), "save file written")
	if fails == 0:
		print("ALL SMOKE CHECKS PASSED")
	else:
		print("SMOKE CHECKS FAILED: ", fails)
	quit(1 if fails > 0 else 0)
