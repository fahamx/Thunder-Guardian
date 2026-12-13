extends CanvasLayer
const PATH = "user://settings.cfg"
const ACTIONS = {"move_left":"Move left", "move_right":"Move right", "jump":"Jump / double jump", "attack":"Hammer attack", "dodge":"Dash", "hammer_throw":"Throw hammer", "lightning":"Lightning", "retry":"Restart level", "pause_game":"Settings / pause"}
const BUSES = ["Master", "Music", "BossMusic", "Movement", "PlayerAttack", "EnemyAttack", "BossAttack", "Damage", "Pickups", "Events"]
var defaults := {}
var config := ConfigFile.new()
var overlay: Control
var rows: VBoxContainer
var capture := ""
var status: Label
var key_buttons := {}
var was_paused := false
func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 100
    if not InputMap.has_action("pause_game"):
        InputMap.add_action("pause_game")
    var pad = {"move_left":[["axis",0,-1],["pad",13]],"move_right":[["axis",0,1],["pad",14]],"jump":[["pad",0]],"attack":[["pad",2]],"dodge":[["pad",1]],"hammer_throw":[["pad",3]],"lightning":[["pad",10]],"retry":[["pad",4]],"pause_game":[["pad",6]]}
    for action in pad:
        InputMap.action_set_deadzone(action, 0.35)
        for entry in pad[action]:
            InputMap.action_add_event(action, decode(entry))
    for action in ACTIONS:
        defaults[action] = InputMap.action_get_events(action)
    config.load(PATH)
    for bus in BUSES:
        if AudioServer.get_bus_index(bus) < 0:
            AudioServer.add_bus()
            AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
        apply_audio(bus)
    for action in ACTIONS:
        var saved = config.get_value("keys", action, [])
        if saved is Array and not saved.is_empty():
            InputMap.action_erase_events(action)
            for entry in saved:
                var event = decode(entry)
                if event != null:
                    InputMap.action_add_event(action, event)
            if not saved.any(func(e): return e[0] == "pad" or e[0] == "axis"):
                for event in defaults[action]:
                    if event is InputEventJoypadButton or event is InputEventJoypadMotion:
                        InputMap.action_add_event(action, event)
func decode(entry):
    if not entry is Array or entry.size() < 2:
        return null
    if entry[0] == "key":
        var event = InputEventKey.new()
        event.physical_keycode = int(entry[1])
        return event
    if entry[0] == "mouse":
        var event = InputEventMouseButton.new()
        event.button_index = int(entry[1])
        return event
    if entry[0] == "pad":
        var event = InputEventJoypadButton.new()
        event.button_index = int(entry[1])
        event.device = -1
        return event
    if entry[0] == "axis" and entry.size() == 3:
        var event = InputEventJoypadMotion.new()
        event.axis = int(entry[1])
        event.axis_value = float(entry[2])
        event.device = -1
        return event
    return null
func encode(event):
    if event is InputEventKey:
        return ["key", event.physical_keycode]
    if event is InputEventJoypadButton:
        return ["pad", event.button_index]
    if event is InputEventJoypadMotion:
        return ["axis", event.axis, int(signf(event.axis_value))]
    return ["mouse", event.button_index]
func key_name(action: String, all_inputs: bool = false) -> String:
    var names := PackedStringArray()
    for event in InputMap.action_get_events(action):
        if event is InputEventKey:
            names.append(OS.get_keycode_string(event.physical_keycode))
        elif event is InputEventMouseButton:
            names.append({1:"LMB",2:"RMB",3:"MMB"}.get(event.button_index, "Mouse %d" % event.button_index))
        elif event is InputEventJoypadButton:
            if all_inputs or names.is_empty():
                names.append("Pad " + str(event.button_index))
        elif event is InputEventJoypadMotion:
            if all_inputs or names.is_empty():
                names.append("Axis %d%s" % [event.axis, "+" if event.axis_value > 0 else "-"])
    return "/".join(names)
func apply_audio(bus: String):
    var idx = AudioServer.get_bus_index(bus)
    var volume = float(config.get_value("volume", bus, 1.0))
    AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(volume, 0.0001)))
    AudioServer.set_bus_mute(idx, bool(config.get_value("mute", bus, false)) or volume <= 0)
func save():
    config.save(PATH)
func set_volume(value: float, bus: String):
    config.set_value("volume", bus, value)
    apply_audio(bus)
    save()
func set_muted(value: bool, bus: String):
    config.set_value("mute", bus, not value)
    apply_audio(bus)
    save()
func _input(event):
    if capture != "":
        if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
            capture = ""
            refresh_keys()
            status.text = "Binding cancelled."
            get_viewport().set_input_as_handled()
            return
        if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed and event.button_index in [1,2,3,8,9]) or (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.75):
            get_viewport().set_input_as_handled()
            var entry = encode(event)
            for action in ACTIONS:
                if action == capture:
                    continue
                for old in InputMap.action_get_events(action):
                    if encode(old) == entry:
                        status.text = "Already assigned to " + ACTIONS[action] + ". Choose another key."
                        return
            var is_pad = entry[0] in ["pad", "axis"]
            for old in InputMap.action_get_events(capture):
                if (encode(old)[0] in ["pad", "axis"]) == is_pad:
                    InputMap.action_erase_event(capture, old)
            InputMap.action_add_event(capture, decode(entry))
            var saved := []
            for old in InputMap.action_get_events(capture):
                saved.append(encode(old))
            config.set_value("keys", capture, saved)
            save()
            capture = ""
            refresh_keys()
            status.text = "Binding saved."
        return
    if (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE) or event.is_action_pressed("pause_game"):
        get_viewport().set_input_as_handled()
        if is_instance_valid(overlay):
            close()
        elif get_tree().current_scene != null:
            open()
func open():
    if is_instance_valid(overlay):
        return
    was_paused = get_tree().paused
    get_tree().paused = true
    overlay = Control.new()
    add_child(overlay)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var shade = ColorRect.new()
    shade.color = Color(0.025,0.045,0.085,0.96)
    overlay.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var margin = MarginContainer.new()
    overlay.add_child(margin)
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left","right","top","bottom"]:
        margin.add_theme_constant_override("margin_" + side, 28)
    var layout = VBoxContainer.new()
    margin.add_child(layout)
    var heading = Label.new()
    heading.text = "THUNDER GUARDIAN  /  SETTINGS"
    heading.add_theme_font_size_override("font_size", 28)
    layout.add_child(heading)
    var tabs = TabContainer.new()
    tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(tabs)
    var audio = make_tab(tabs, "Audio")
    for bus in BUSES:
        var row = HBoxContainer.new()
        audio.add_child(row)
        var label = Label.new()
        label.text = bus
        label.custom_minimum_size.x = 170
        row.add_child(label)
        var slider = HSlider.new()
        slider.max_value = 1.0
        slider.step = 0.01
        slider.value = config.get_value("volume", bus, 1.0)
        slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        slider.custom_minimum_size.y = 30
        row.add_child(slider)
        var percent = Label.new()
        percent.custom_minimum_size.x = 65
        percent.text = "%d%%" % roundi(slider.value * 100)
        row.add_child(percent)
        slider.value_changed.connect(set_volume.bind(bus))
        slider.value_changed.connect(func(v): percent.text = "%d%%" % roundi(v * 100))
        var toggle = CheckButton.new()
        toggle.text = "Enabled"
        toggle.button_pressed = not config.get_value("mute", bus, false)
        row.add_child(toggle)
        toggle.toggled.connect(set_muted.bind(bus))
    var controls = make_tab(tabs, "Controls")
    key_buttons.clear()
    for action in ACTIONS:
        var row = HBoxContainer.new()
        controls.add_child(row)
        var label = Label.new()
        label.text = ACTIONS[action]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(label)
        var button = Button.new()
        button.custom_minimum_size = Vector2(240,38)
        row.add_child(button)
        key_buttons[action] = button
        button.pressed.connect(begin_capture.bind(action))
    status = Label.new()
    status.text = "Choose an action to rebind. Escape cancels."
    controls.add_child(status)
    refresh_keys()
    var footer = HBoxContainer.new()
    layout.add_child(footer)
    var reset = Button.new()
    reset.text = "Reset all settings"
    footer.add_child(reset)
    reset.pressed.connect(reset_all)
    var resume = Button.new()
    resume.text = "Back / Resume (Esc)"
    resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(resume)
    resume.pressed.connect(close)
    resume.grab_focus()
func make_tab(tabs: TabContainer, title: String) -> VBoxContainer:
    var scroll = ScrollContainer.new()
    scroll.name = title
    tabs.add_child(scroll)
    var content = VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 12)
    scroll.add_child(content)
    return content
func begin_capture(action: String):
    capture = action
    refresh_keys()
    status.text = "Press a key, mouse button, pad button or move a stick. Escape cancels."
func refresh_keys():
    for action in key_buttons:
        key_buttons[action].text = "Press input..." if action == capture else key_name(action, true)
func close():
    capture = ""
    if is_instance_valid(overlay):
        overlay.hide()
        overlay.queue_free()
        overlay = null
    get_tree().paused = was_paused
func reset_all():
    config.clear()
    for action in ACTIONS:
        InputMap.action_erase_events(action)
        for event in defaults[action]:
            InputMap.action_add_event(action, event)
    for bus in BUSES:
        apply_audio(bus)
    save()
    close()
    open()
