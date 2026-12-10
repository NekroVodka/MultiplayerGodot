extends Control

## Main menu controller.
## Faction selection is purely cosmetic: it only changes the UI palette.
## Options are persisted through the "Settings" autoload.

const MAIN_SCENE := "res://scenes/main.tscn"

enum Faction { AUTOBOTS, DECEPTICONS }

const PALETTES := {
	Faction.AUTOBOTS: {
		"accent": Color(0.85, 0.16, 0.18),
		"accent_soft": Color(0.55, 0.11, 0.13),
		"secondary": Color(0.16, 0.42, 0.85),
		"background": Color(0.07, 0.08, 0.12),
		"text": Color(0.93, 0.95, 1.0),
	},
	Faction.DECEPTICONS: {
		"accent": Color(0.62, 0.28, 0.92),
		"accent_soft": Color(0.36, 0.13, 0.55),
		"secondary": Color(0.35, 0.07, 0.42),
		"background": Color(0.09, 0.06, 0.13),
		"text": Color(0.95, 0.93, 1.0),
	},
}

var _faction: Faction = Faction.AUTOBOTS
var _info_return_panel: Control

@onready var _background: ColorRect = $Background
@onready var _accent_top: ColorRect = $AccentTop
@onready var _accent_bottom: ColorRect = $AccentBottom

@onready var _title_label: Label = $MainLayout/Layout/TitleLabel
@onready var _subtitle_label: Label = $MainLayout/Layout/SubtitleLabel

@onready var _menu_panel: Control = $MainLayout/Layout/PanelArea/MenuPanel
@onready var _play_panel: Control = $MainLayout/Layout/PanelArea/PlayPanel
@onready var _options_panel: Control = $MainLayout/Layout/PanelArea/OptionsPanel
@onready var _info_panel: Control = $MainLayout/Layout/PanelArea/InfoPanel

@onready var _play_title: Label = $MainLayout/Layout/PanelArea/PlayPanel/PlayBox/PlayTitle
@onready var _options_title: Label = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/OptionsTitle
@onready var _info_title: Label = $MainLayout/Layout/PanelArea/InfoPanel/InfoBox/InfoTitle
@onready var _info_message: Label = $MainLayout/Layout/PanelArea/InfoPanel/InfoBox/InfoMessage

@onready var _btn_play: Button = $MainLayout/Layout/PanelArea/MenuPanel/MenuBox/BtnPlay
@onready var _btn_options: Button = $MainLayout/Layout/PanelArea/MenuPanel/MenuBox/BtnOptions
@onready var _btn_quit: Button = $MainLayout/Layout/PanelArea/MenuPanel/MenuBox/BtnQuit

@onready var _btn_campaign: Button = $MainLayout/Layout/PanelArea/PlayPanel/PlayBox/BtnCampaign
@onready var _btn_vs_ai: Button = $MainLayout/Layout/PanelArea/PlayPanel/PlayBox/BtnVsAI
@onready var _btn_online: Button = $MainLayout/Layout/PanelArea/PlayPanel/PlayBox/BtnOnline
@onready var _btn_play_back: Button = $MainLayout/Layout/PanelArea/PlayPanel/PlayBox/BtnPlayBack

@onready var _master_slider: HSlider = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/MasterRow/MasterSlider
@onready var _music_slider: HSlider = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/MusicRow/MusicSlider
@onready var _sfx_slider: HSlider = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/SfxRow/SfxSlider
@onready var _master_value: Label = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/MasterRow/MasterValue
@onready var _music_value: Label = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/MusicRow/MusicValue
@onready var _sfx_value: Label = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/SfxRow/SfxValue
@onready var _mute_check: CheckButton = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/MuteCheck
@onready var _fullscreen_check: CheckButton = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/FullscreenCheck
@onready var _vsync_check: CheckButton = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/VsyncCheck
@onready var _btn_options_back: Button = $MainLayout/Layout/PanelArea/OptionsPanel/OptionsBox/BtnOptionsBack
@onready var _btn_info_back: Button = $MainLayout/Layout/PanelArea/InfoPanel/InfoBox/BtnInfoBack

@onready var _btn_autobots: Button = $MainLayout/Layout/Footer/FactionBox/BtnAutobots
@onready var _btn_decepticons: Button = $MainLayout/Layout/Footer/FactionBox/BtnDecepticons


func _ready() -> void:
	_connect_signals()
	_sync_options_from_settings()
	_show_panel(_menu_panel)
	_apply_palette()
	_btn_play.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _play_panel.visible or _options_panel.visible or _info_panel.visible:
			_show_menu()
			get_viewport().set_input_as_handled()


func _connect_signals() -> void:
	_btn_play.pressed.connect(_on_play_pressed)
	_btn_options.pressed.connect(_on_options_pressed)
	_btn_quit.pressed.connect(_on_quit_pressed)

	_btn_campaign.pressed.connect(_on_campaign_pressed)
	_btn_vs_ai.pressed.connect(_on_vs_ai_pressed)
	_btn_online.pressed.connect(_on_online_pressed)
	_btn_play_back.pressed.connect(_show_menu)

	_btn_options_back.pressed.connect(_show_menu)
	_btn_info_back.pressed.connect(_on_info_back_pressed)

	_btn_autobots.pressed.connect(_select_faction.bind(Faction.AUTOBOTS))
	_btn_decepticons.pressed.connect(_select_faction.bind(Faction.DECEPTICONS))

	_master_slider.value_changed.connect(_on_master_changed)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_mute_check.toggled.connect(_on_mute_toggled)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_vsync_check.toggled.connect(_on_vsync_toggled)


func _on_play_pressed() -> void:
	_show_panel(_play_panel)
	_btn_campaign.grab_focus()


func _on_options_pressed() -> void:
	_show_panel(_options_panel)
	_master_slider.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_campaign_pressed() -> void:
	_show_info("CAMPAIGN - COMING SOON", "The campaign is not available yet.\nStay tuned for future updates.", _play_panel)


func _on_vs_ai_pressed() -> void:
	if ResourceLoader.exists(MAIN_SCENE):
		get_tree().change_scene_to_file(MAIN_SCENE)
	else:
		_show_info("BATTLE VS AI", "The battle scene is not available yet.\nIt will launch from here once the game content is restored.", _play_panel)


func _on_online_pressed() -> void:
	_show_info("ONLINE BATTLE - COMING SOON", "Online battles are not available yet.\nStay tuned for future updates.", _play_panel)


func _on_info_back_pressed() -> void:
	_show_panel(_info_return_panel if _info_return_panel else _menu_panel)


func _show_menu() -> void:
	_show_panel(_menu_panel)
	_btn_play.grab_focus()


func _show_info(title: String, message: String, return_panel: Control) -> void:
	_info_return_panel = return_panel
	_info_title.text = title
	_info_message.text = message
	_show_panel(_info_panel)
	_btn_info_back.grab_focus()


func _show_panel(panel: Control) -> void:
	for candidate in _all_panels():
		candidate.visible = candidate == panel


func _all_panels() -> Array[Control]:
	return [_menu_panel, _play_panel, _options_panel, _info_panel]


func _select_faction(faction: Faction) -> void:
	_faction = faction
	_apply_palette()


func _sync_options_from_settings() -> void:
	_master_slider.set_value_no_signal(Settings.master_volume)
	_music_slider.set_value_no_signal(Settings.music_volume)
	_sfx_slider.set_value_no_signal(Settings.sfx_volume)
	_update_volume_label(_master_value, Settings.master_volume)
	_update_volume_label(_music_value, Settings.music_volume)
	_update_volume_label(_sfx_value, Settings.sfx_volume)
	_mute_check.set_pressed_no_signal(Settings.muted)
	_fullscreen_check.set_pressed_no_signal(Settings.fullscreen)
	_vsync_check.set_pressed_no_signal(Settings.vsync)


func _on_master_changed(value: float) -> void:
	_update_volume_label(_master_value, value)
	Settings.set_master_volume(value)


func _on_music_changed(value: float) -> void:
	_update_volume_label(_music_value, value)
	Settings.set_music_volume(value)


func _on_sfx_changed(value: float) -> void:
	_update_volume_label(_sfx_value, value)
	Settings.set_sfx_volume(value)


func _update_volume_label(label: Label, value: float) -> void:
	label.text = "%d%%" % roundi(value)


func _on_mute_toggled(toggled_on: bool) -> void:
	Settings.set_muted(toggled_on)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	Settings.set_fullscreen(toggled_on)


func _on_vsync_toggled(toggled_on: bool) -> void:
	Settings.set_vsync(toggled_on)


func _apply_palette() -> void:
	var palette: Dictionary = PALETTES[_faction]
	var accent: Color = palette["accent"]
	var background: Color = palette["background"]
	var text: Color = palette["text"]

	_background.color = background
	_accent_top.color = accent
	_accent_bottom.color = palette["secondary"]

	_title_label.add_theme_color_override("font_color", text)
	_subtitle_label.add_theme_color_override("font_color", accent)
	_play_title.add_theme_color_override("font_color", accent)
	_options_title.add_theme_color_override("font_color", accent)
	_info_title.add_theme_color_override("font_color", accent)
	_info_message.add_theme_color_override("font_color", text)

	for button in _menu_buttons():
		_style_button(button, palette)

	for check in [_mute_check, _fullscreen_check, _vsync_check]:
		_style_check(check, palette)

	_style_faction_button(_btn_autobots, palette, _faction == Faction.AUTOBOTS)
	_style_faction_button(_btn_decepticons, palette, _faction == Faction.DECEPTICONS)


func _menu_buttons() -> Array[Button]:
	return [
		_btn_play, _btn_options, _btn_quit,
		_btn_campaign, _btn_vs_ai, _btn_online, _btn_play_back,
		_btn_options_back, _btn_info_back,
	]


func _style_button(button: Button, palette: Dictionary) -> void:
	var background: Color = palette["background"]
	var text: Color = palette["text"]
	var accent: Color = palette["accent"]

	var normal := _button_style(background.lightened(0.10), accent.darkened(0.35))
	var hover := _button_style(palette["accent_soft"], accent)
	var pressed := _button_style(accent, accent)
	var focus := _button_style(Color(0.0, 0.0, 0.0, 0.0), accent)
	focus.draw_center = false

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", text)
	button.add_theme_color_override("font_hover_color", text)
	button.add_theme_color_override("font_pressed_color", background)
	button.add_theme_color_override("font_focus_color", text)


func _style_faction_button(button: Button, palette: Dictionary, selected: bool) -> void:
	var accent: Color = palette["accent"]
	var background: Color = palette["background"]
	var text: Color = palette["text"]

	if selected:
		var filled := _button_style(accent, accent)
		var focus := _button_style(Color(0.0, 0.0, 0.0, 0.0), accent)
		focus.draw_center = false
		button.add_theme_stylebox_override("normal", filled)
		button.add_theme_stylebox_override("hover", filled)
		button.add_theme_stylebox_override("pressed", filled)
		button.add_theme_stylebox_override("focus", focus)
		button.add_theme_color_override("font_color", background)
		button.add_theme_color_override("font_hover_color", background)
		button.add_theme_color_override("font_pressed_color", background)
		button.add_theme_color_override("font_focus_color", background)
	else:
		var normal := _button_style(background.lightened(0.10), accent.darkened(0.45))
		var hover := _button_style(palette["accent_soft"], accent)
		var focus := _button_style(Color(0.0, 0.0, 0.0, 0.0), accent)
		focus.draw_center = false
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("focus", focus)
		button.add_theme_color_override("font_color", Color(text, 0.75))
		button.add_theme_color_override("font_hover_color", text)
		button.add_theme_color_override("font_pressed_color", text)
		button.add_theme_color_override("font_focus_color", text)


func _style_check(check: CheckButton, palette: Dictionary) -> void:
	check.add_theme_color_override("font_color", palette["text"])
	check.add_theme_color_override("font_hover_color", palette["accent"])
	check.add_theme_color_override("font_pressed_color", palette["accent"])
	check.add_theme_color_override("font_focus_color", palette["text"])


func _button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
