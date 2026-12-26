extends RefCounted
## Shared visual language for the game interface.

const BACKGROUND := Color("10141e")
const SURFACE := Color("1a202d")
const RAISED := Color("242c3b")
const BORDER := Color("354052")
const TEXT := Color("edf2fa")
const MUTED := Color("aebbd0")
const ACCENT := Color("76d9e6")
const VIOLET := Color("b3a4fa")
const GREEN := Color("80ddb4")
const GOLD := Color("f2c479")


static func surface(
	bg: Color, border: Color, radius: int = 12, padding: float = 12.0
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	box.corner_detail = 10
	return box


static func button_focus() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = ACCENT
	box.set_border_width_all(2)
	box.set_corner_radius_all(9)
	box.expand_margin_left = 2
	box.expand_margin_right = 2
	box.expand_margin_top = 2
	box.expand_margin_bottom = 2
	return box


static func install_button(control: Control) -> void:
	control.add_theme_stylebox_override("normal", surface(RAISED, BORDER, 8, 8))
	control.add_theme_stylebox_override("hover", surface(Color("303c50"), ACCENT, 8, 8))
	control.add_theme_stylebox_override("pressed", surface(Color("284553"), ACCENT, 8, 8))
	control.add_theme_stylebox_override("disabled", surface(Color("202633"), Color("30394a"), 8, 8))
	control.add_theme_stylebox_override("focus", button_focus())
	control.add_theme_color_override("font_color", TEXT)
	control.add_theme_color_override("font_hover_color", TEXT)
	control.add_theme_color_override("font_pressed_color", ACCENT)
	control.add_theme_color_override("font_disabled_color", Color("8591a4"))


static func create_theme() -> Theme:
	var ui := Theme.new()
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Segoe UI Variable", "Segoe UI", "Arial", "DejaVu Sans"])
	ui.default_font = face
	ui.default_font_size = 15
	ui.set_color("font_color", "Label", TEXT)
	for kind in ["Button", "OptionButton"]:
		ui.set_font_size("font_size", kind, 14)
		ui.set_stylebox("normal", kind, surface(RAISED, BORDER, 8, 8))
		ui.set_stylebox("hover", kind, surface(Color("303c50"), ACCENT, 8, 8))
		ui.set_stylebox("pressed", kind, surface(Color("284553"), ACCENT, 8, 8))
		ui.set_stylebox("disabled", kind, surface(Color("202633"), Color("30394a"), 8, 8))
		ui.set_stylebox("focus", kind, button_focus())
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			ui.set_color(state, kind, TEXT)
		ui.set_color("font_disabled_color", kind, Color("8591a4"))
	ui.set_stylebox("panel", "PopupMenu", surface(SURFACE, BORDER, 10, 6))
	ui.set_stylebox("hover", "PopupMenu", surface(Color("303c50"), ACCENT, 6, 4))
	ui.set_color("font_color", "PopupMenu", TEXT)
	ui.set_color("font_hover_color", "PopupMenu", TEXT)
	ui.set_stylebox("panel", "TooltipPanel", surface(RAISED, BORDER, 8, 8))
	ui.set_color("font_color", "TooltipLabel", TEXT)
	ui.set_color("color", "HSeparator", BORDER)
	for kind in ["VScrollBar", "HScrollBar"]:
		ui.set_stylebox("scroll", kind, surface(SURFACE, SURFACE, 4, 3))
		ui.set_stylebox("scroll_focus", kind, surface(SURFACE, BORDER, 4, 3))
		ui.set_stylebox("grabber", kind, surface(Color("465269"), Color("465269"), 4, 3))
		ui.set_stylebox("grabber_highlight", kind, surface(Color("61728a"), Color("61728a"), 4, 3))
		ui.set_stylebox("grabber_pressed", kind, surface(ACCENT, ACCENT, 4, 3))
	return ui
