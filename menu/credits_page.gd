class_name CreditsPage
extends VBoxContainer
## Who made this, and the small print of what it is made with.

signal closed

const LICENSES := {"Lilita One font": "res://menu/fonts/LICENSE_lilita_one.txt", "Fredoka font": "res://menu/fonts/LICENSE_fredoka.txt"}
## Pixels per second with the arrow keys or a stick.
const SCROLL_SPEED := 900.0

@onready var _text: Label = $Scroll/Text


func _ready() -> void:
	$Back.pressed.connect(_close)


func open() -> void:
	show()
	if _text.text == "":
		_text.text = _all_text()
	$Scroll.scroll_vertical = 0
	$Back.grab_focus()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		$Scroll.scroll_vertical += roundi(Input.get_axis("ui_up", "ui_down") * SCROLL_SPEED * delta)
		var bar: VScrollBar = $Scroll.get_v_scroll_bar()
		if bar.max_value > bar.page + 100.0 and bar.value >= bar.max_value - bar.page - 4.0:
			Feats.reach("credits_read", 1)


func _all_text() -> String:
	var parts: Array[String] = ["Floppy Kart\nBy Ryan Raikes", "Made with Godot Engine\n\n" + Engine.get_license_text()]
	for title: String in LICENSES:
		parts.append(title + "\n\n" + FileAccess.get_file_as_string(LICENSES[title]).strip_edges())
	parts.append("Godot Engine includes work by others")
	for part: Dictionary in Engine.get_copyright_info():
		var lines: Array[String] = [part.name]
		for piece: Dictionary in part.parts:
			for owner_name: String in piece.copyright:
				lines.append("(c) " + owner_name)
			lines.append("License: " + piece.license)
		parts.append("\n".join(lines))
	var licenses := Engine.get_license_info()
	for license_name: String in licenses:
		parts.append(license_name + "\n\n" + licenses[license_name])
	return "\n\n\n".join(parts)


func _close() -> void:
	hide()
	closed.emit()
