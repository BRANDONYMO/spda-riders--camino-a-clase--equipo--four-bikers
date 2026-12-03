extends Control

const RUTA_PROGRESO = "user://progreso.cfg"

func _ready():
	# Asegurarnos de que el mouse sea visible para poder darle clic a los botones
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Música de fondo del lobby en bucle
	var audio_lobby = AudioStreamPlayer.new()
	audio_lobby.stream = load("res://audio/fondolobby.mp3")
	audio_lobby.volume_db = -6.0
	audio_lobby.finished.connect(func(): audio_lobby.play())
	add_child(audio_lobby)
	audio_lobby.play()
	
	# Carga el nivel desbloqueado desde disco y lo sincroniza con memoria
	var desbloqueado_disco = cargar_progreso()
	var desbloqueado_memoria = get_tree().get_meta("nivel_desbloqueado", 1)
	var desbloqueado = max(desbloqueado_disco, desbloqueado_memoria)
	get_tree().set_meta("nivel_desbloqueado", desbloqueado)
	
	# Bloquea por completo (visual y de clics) los niveles no alcanzados
	for btn in find_children("*", "BaseButton", true, false):
		var texto = btn.text if btn is Button else ""
		if "2" in texto or "2" in btn.name:
			if desbloqueado < 2:
				btn.disabled = true
				btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if btn is Button:
					btn.text = "🔒 Nivel 2"
			else:
				btn.disabled = false
				btn.mouse_filter = Control.MOUSE_FILTER_STOP
				if btn is Button:
					btn.text = "🔓 Nivel 2"
		elif "3" in texto or "3" in btn.name:
			if desbloqueado < 3:
				btn.disabled = true
				btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if btn is Button:
					btn.text = "🔒 Nivel 3"
			else:
				btn.disabled = false
				btn.mouse_filter = Control.MOUSE_FILTER_STOP
				if btn is Button:
					btn.text = "🔓 Nivel 3"

	# Aviso discreto de progreso diario
	var aviso_diario = Label.new()
	aviso_diario.text = "Progreso diario (" + Time.get_date_string_from_system() + "): se reinicia cada día"
	aviso_diario.position = Vector2(20, 615)
	aviso_diario.add_theme_font_size_override("font_size", 14)
	aviso_diario.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.85))
	add_child(aviso_diario)

func cargar_progreso() -> int:
	var fecha_hoy = Time.get_date_string_from_system()
	var config = ConfigFile.new()
	if config.load(RUTA_PROGRESO) == OK:
		var fecha_guardada = str(config.get_value("progreso", "fecha", ""))
		if fecha_guardada == fecha_hoy:
			return int(config.get_value("progreso", "nivel_desbloqueado", 1))
	
	# Si es un día distinto o no existe el archivo, reinicia al Nivel 1
	config.set_value("progreso", "fecha", fecha_hoy)
	config.set_value("progreso", "nivel_desbloqueado", 1)
	config.save(RUTA_PROGRESO)
	get_tree().set_meta("nivel_desbloqueado", 1)
	return 1

func _on_btn_nivel_1_pressed():
	get_tree().set_meta("vidas_guardadas", 3)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://nivel_1.tscn")

func _on_btn_nivel_2_pressed():
	if get_tree().get_meta("nivel_desbloqueado", 1) < 2:
		return
	get_tree().set_meta("vidas_guardadas", 3)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://nivel_2.tscn")

func _on_btn_nivel_3_pressed():
	if get_tree().get_meta("nivel_desbloqueado", 1) < 3:
		return
	get_tree().set_meta("vidas_guardadas", 3)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://nivel_3.tscn")

func _on_btn_salir_pressed():
	get_tree().quit()
