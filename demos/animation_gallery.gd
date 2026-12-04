extends Node3D
## Animation preview gallery: pick a character (or all five) and an action; play, pause, restart,
## change speed, blend, loop and face. Keys: Space = pause/resume, R = restart, Up/Down = action.

var stage: GalleryStage
var char_pick: OptionButton
var action_list: ItemList
var face_pick: OptionButton
var loop_pick: OptionButton
var speed_slider: HSlider
var blend_slider: HSlider
var speed_label: Label
var blend_label: Label
var pause_button: Button
var status: Label
var events: Label
var event_log: Array[String] = []
const PANEL_SHIFT := -1.9   # pushes the characters right of the control panel

func _ready() -> void:
	stage = GalleryStage.build(self)
	for a in stage.animators:
		a.action_finished.connect(_log.bind("finished"))
		a.action_looped.connect(_log.bind("looped"))
		a.action_interrupted.connect(func(n, by): _log("%s -> %s" % [n, by], "interrupted"))
	stage.animators[0].action_started.connect(_log.bind("started"))
	_build_ui()
	stage.frame(-1, 19.0, PANEL_SHIFT)
	action_list.select(0)

func _visible_animators() -> Array:
	var i := char_pick.selected - 1
	return stage.animators if i < 0 else [stage.animators[i]]

# ---------------------------------------------------------------- actions

func _play() -> void:
	var sel := action_list.get_selected_items()
	if sel.is_empty(): return
	var action := action_list.get_item_text(sel[0])
	var opts := {"speed": speed_slider.value, "blend": blend_slider.value}
	if loop_pick.selected == 1: opts.loop = true
	elif loop_pick.selected == 2: opts.loop = false
	for a in _visible_animators(): a.play_action(action, opts)
	pause_button.text = "Pause"

func _toggle_pause() -> void:
	var anims := _visible_animators()
	var pausing: bool = not anims[0].is_paused()
	for a in anims:
		if pausing: a.pause()
		else: a.resume()
	pause_button.text = "Resume" if pausing else "Pause"

func _restart() -> void:
	for a in _visible_animators(): a.restart(0.0)
	pause_button.text = "Pause"

func _reset_positions() -> void:
	for i in stage.characters.size():
		stage.characters[i].rotation.y = 0.0
		stage.animators[i].play_action("idle", {"blend": 0.15})

func _on_character(index: int) -> void:
	for i in stage.characters.size():
		stage.characters[i].visible = index == 0 or i == index - 1
	stage.frame(index - 1, 19.0, PANEL_SHIFT)

func _on_face(index: int) -> void:
	for a in stage.animators:
		if index == 0: a.clear_expression()
		else: a.set_expression(face_pick.get_item_text(index))

func _on_speed(v: float) -> void:
	speed_label.text = "Speed  %.2fx" % v
	for a in _visible_animators(): a.set_action_speed(v)

func _log(action: StringName, what: String) -> void:
	var line := "%s  %s" % [what, action]
	if event_log.slice(0, 3).has(line): return   # the same event from the other characters
	event_log.push_front(line)
	event_log.resize(mini(event_log.size(), 4))
	events.text = "\n".join(event_log)

func _process(_delta: float) -> void:
	var a: CharacterAnimator = _visible_animators()[0]
	status.text = "%s   %.2f / %.2f s%s%s" % [a.current_action, a.get_position(), a.get_length(),
		"   loop" if a.is_looping() else "", "   paused" if a.is_paused() else ("   done" if a.is_finished() else "")]

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	match e.keycode:
		KEY_SPACE: _toggle_pause()
		KEY_R: _restart()
		KEY_UP, KEY_DOWN:
			var sel := action_list.get_selected_items()
			var i := (sel[0] if not sel.is_empty() else 0) + (1 if e.keycode == KEY_DOWN else -1)
			i = clampi(i, 0, action_list.item_count - 1)
			action_list.select(i); action_list.ensure_current_is_visible(); _play()

# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16); panel.custom_minimum_size = Vector2(300, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 8)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin); margin.add_child(box)

	var title := Label.new(); title.text = "Comedy Animation Gallery"; title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)

	box.add_child(_caption("Character"))
	char_pick = OptionButton.new(); char_pick.add_item("All five")
	for id in CharacterFactory.CAST: char_pick.add_item(id)
	char_pick.item_selected.connect(_on_character); box.add_child(char_pick)

	box.add_child(_caption("Action  (click to play)"))
	action_list = ItemList.new(); action_list.custom_minimum_size = Vector2(0, 300)
	for n in CharacterAnimator.action_names(): action_list.add_item(n)
	action_list.item_selected.connect(func(_i): _play()); box.add_child(action_list)

	var row := HBoxContainer.new(); box.add_child(row)
	row.add_child(_button("Play", _play))
	pause_button = _button("Pause", _toggle_pause); row.add_child(pause_button)
	row.add_child(_button("Restart", _restart))

	speed_label = _caption("Speed  1.00x"); box.add_child(speed_label)
	speed_slider = HSlider.new(); speed_slider.min_value = 0.1; speed_slider.max_value = 2.5; speed_slider.step = 0.05; speed_slider.value = 1.0
	speed_slider.value_changed.connect(_on_speed); box.add_child(speed_slider)

	blend_label = _caption("Blend  0.20 s"); box.add_child(blend_label)
	blend_slider = HSlider.new(); blend_slider.max_value = 0.8; blend_slider.step = 0.05; blend_slider.value = 0.2
	blend_slider.value_changed.connect(func(v): blend_label.text = "Blend  %.2f s" % v); box.add_child(blend_slider)

	var row2 := HBoxContainer.new(); box.add_child(row2)
	loop_pick = OptionButton.new(); for t in ["Loop: default", "Loop: on", "Loop: off"]: loop_pick.add_item(t)
	row2.add_child(loop_pick)
	face_pick = OptionButton.new(); face_pick.add_item("Face: auto")
	for e in CharacterAnimator.expression_names(): face_pick.add_item(e)
	face_pick.item_selected.connect(_on_face); row2.add_child(face_pick)

	box.add_child(_button("Reset positions", _reset_positions))
	status = Label.new(); box.add_child(status)
	events = Label.new(); events.add_theme_color_override("font_color", Color(0.75, 0.8, 0.85)); box.add_child(events)

	var help := _caption("Space pause   R restart   Up/Down action")
	help.add_theme_font_size_override("font_size", 12)
	box.add_child(help)

func _caption(t: String) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
	return l

func _button(t: String, cb: Callable) -> Button:
	var b := Button.new(); b.text = t; b.pressed.connect(cb); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b
