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
	
	# Aplica estilos neón a los desbloqueados y bloquea por completo los no alcanzados
	for btn in find_children("*", "BaseButton", true, false):
		var texto = btn.text if btn is Button else ""
		var nombre_lower = btn.name.to_lower()
		var texto_lower = texto.to_lower()
		
		if "1" in texto or "1" in btn.name:
			btn.disabled = false
			btn.mouse_filter = Control.MOUSE_FILTER_STOP
			if btn is Button:
				btn.text = "▶ Nivel 1"
				aplicar_estilo_desbloqueado(btn, Color(1.0, 0.98, 0.92), Color(1.0, 0.88, 0.55), Color(1.0, 0.72, 0.25, 0.55))
				
		elif "2" in texto or "2" in btn.name:
			if desbloqueado < 2:
				btn.disabled = true
				btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if btn is Button:
					btn.text = "🔒 Nivel 2"
					aplicar_estilo_bloqueado(btn)
			else:
				btn.disabled = false
				btn.mouse_filter = Control.MOUSE_FILTER_STOP
				if btn is Button:
					btn.text = "▶ Nivel 2"
					aplicar_estilo_desbloqueado(btn, Color(1.0, 0.85, 0.35), Color(1.0, 0.72, 0.2), Color(1.0, 0.55, 0.1, 0.6))
					
		elif "3" in texto or "3" in btn.name:
			if desbloqueado < 3:
				btn.disabled = true
				btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if btn is Button:
					btn.text = "🔒 Nivel 3"
					aplicar_estilo_bloqueado(btn)
			else:
				btn.disabled = false
				btn.mouse_filter = Control.MOUSE_FILTER_STOP
				if btn is Button:
					btn.text = "▶ Nivel 3"
					aplicar_estilo_desbloqueado(btn, Color(1.0, 0.85, 0.35), Color(1.0, 0.72, 0.2), Color(1.0, 0.55, 0.1, 0.6))
					
		elif "salir" in texto_lower or "salir" in nombre_lower:
			if btn is Button:
				aplicar_estilo_salir(btn)

	# Aviso discreto de progreso diario
	var aviso_diario = Label.new()
	aviso_diario.text = "Progreso diario (" + Time.get_date_string_from_system() + "): se reinicia cada día"
	aviso_diario.position = Vector2(20, 615)
	aviso_diario.add_theme_font_size_override("font_size", 14)
	aviso_diario.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.85))
	add_child(aviso_diario)

func crear_caja_estilo(fondo: Color, borde: Color, brillo: Color, tamano_brillo: int) -> StyleBoxFlat:
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.shadow_color = brillo
	estilo.shadow_size = tamano_brillo
	return estilo

func aplicar_estilo_desbloqueado(btn: Button, color_texto: Color, color_borde: Color, color_brillo: Color):
	var normal = crear_caja_estilo(Color(0.12, 0.10, 0.12, 0.82), color_borde, color_brillo, 10)
	var hover = crear_caja_estilo(Color(0.20, 0.15, 0.12, 0.90), Color(1.0, 0.95, 0.7), color_brillo, 14)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", color_texto)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))

func aplicar_estilo_bloqueado(btn: Button):
	var bloqueado = crear_caja_estilo(Color(0.15, 0.15, 0.18, 0.55), Color(0.45, 0.45, 0.50, 0.5), Color(0, 0, 0, 0), 0)
	btn.add_theme_stylebox_override("disabled", bloqueado)
	btn.add_theme_stylebox_override("normal", bloqueado)
	btn.add_theme_color_override("font_disabled_color", Color(0.60, 0.60, 0.65, 0.85))
	btn.add_theme_color_override("font_color", Color(0.60, 0.60, 0.65, 0.85))

func aplicar_estilo_salir(btn: Button):
	var normal = crear_caja_estilo(Color(0.10, 0.10, 0.14, 0.78), Color(0.95, 0.95, 0.95, 0.9), Color(0, 0, 0, 0.35), 4)
	var hover = crear_caja_estilo(Color(0.20, 0.18, 0.24, 0.90), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.35), 8)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))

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
	get_tree().set_meta("vidas_guardadas", 0)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://nivel_1.tscn")

func _on_btn_nivel_2_pressed():
	if get_tree().get_meta("nivel_desbloqueado", 1) < 2:
		return
	get_tree().set_meta("vidas_guardadas", 0)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://nivel_2.tscn")

func _on_btn_nivel_3_pressed():
	if get_tree().get_meta("nivel_desbloqueado", 1) < 3:
		return
	get_tree().set_meta("vidas_guardadas", 0)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://nivel_3.tscn")

func _on_btn_salir_pressed():
	get_tree().quit()
