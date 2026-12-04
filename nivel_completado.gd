extends Control

const RUTA_PROGRESO = "user://progreso.cfg"

func _ready():
	# Sonido de victoria
	var sfx_victoria = AudioStreamPlayer.new()
	sfx_victoria.stream = load("res://audio/victoria.mp3")
	add_child(sfx_victoria)
	sfx_victoria.play()

	# Fondo oscuro
	var fondo = ColorRect.new()
	fondo.color = Color(0.08, 0.1, 0.15, 1.0)
	fondo.size = Vector2(1152, 648)
	add_child(fondo)
	
	# Trofeo
	var trofeo = TextureRect.new()
	trofeo.texture = load("res://images/06_Senales_UI/trofeo_1.png")
	trofeo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trofeo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trofeo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trofeo.size = Vector2(190, 190)
	trofeo.position = Vector2(481, 65)
	add_child(trofeo)
	
	# Detecta qué nivel acabas de terminar y desbloquea el siguiente
	var nivel_actual = get_tree().get_meta("nivel_actual", "res://nivel_1.tscn")
	var desbloqueado = get_tree().get_meta("nivel_desbloqueado", 1)
	var siguiente_escena = "res://menu_principal.tscn"
	var texto_subtitulo = "¡Juego completado! Regresando al menú principal..."
	
	if nivel_actual == "res://nivel_1.tscn":
		siguiente_escena = "res://nivel_2.tscn"
		texto_subtitulo = "Pasando al Nivel 2..."
		if desbloqueado < 2:
			desbloqueado = 2
			get_tree().set_meta("nivel_desbloqueado", desbloqueado)
			guardar_progreso(desbloqueado)
	elif nivel_actual == "res://nivel_2.tscn":
		siguiente_escena = "res://nivel_3.tscn"
		texto_subtitulo = "Pasando al Nivel 3..."
		if desbloqueado < 3:
			desbloqueado = 3
			get_tree().set_meta("nivel_desbloqueado", desbloqueado)
			guardar_progreso(desbloqueado)
	elif nivel_actual == "res://nivel_3.tscn":
		siguiente_escena = "res://menu_principal.tscn"
		texto_subtitulo = "¡Juego completado! Todos los niveles quedan abiertos por hoy..."
		desbloqueado = 3
		get_tree().set_meta("nivel_desbloqueado", desbloqueado)
		guardar_progreso(desbloqueado)
	
	# Cálculo de monedas, estrellas y récord de la sesión
	var monedas_nivel = get_tree().get_meta("monedas_guardadas", 0)
	var record_actual = get_tree().get_meta("record_monedas", 0)
	var es_nuevo_record = false
	
	if monedas_nivel > record_actual:
		record_actual = monedas_nivel
		get_tree().set_meta("record_monedas", record_actual)
		es_nuevo_record = true
		
	var estrellas = "Sin estrellas"
	if monedas_nivel >= 5:
		estrellas = "⭐⭐⭐"
	elif monedas_nivel >= 3:
		estrellas = "⭐⭐"
	elif monedas_nivel >= 1:
		estrellas = "⭐"
	
	# Título
	var titulo = Label.new()
	titulo.text = "¡NIVEL COMPLETADO!"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.size = Vector2(1152, 65)
	titulo.position = Vector2(0, 270)
	titulo.add_theme_font_size_override("font_size", 48)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	add_child(titulo)
	
	# Estrellas
	var label_estrellas = Label.new()
	label_estrellas.text = estrellas
	label_estrellas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_estrellas.size = Vector2(1152, 55)
	label_estrellas.position = Vector2(0, 340)
	label_estrellas.add_theme_font_size_override("font_size", 40)
	add_child(label_estrellas)
	
	# Monedas y Récord
	var texto_puntaje = "Monedas: " + str(monedas_nivel) + "   |   Récord de hoy: " + str(record_actual)
	if es_nuevo_record and monedas_nivel > 0:
		texto_puntaje += " (¡NUEVO RÉCORD!)"
		
	var label_puntaje = Label.new()
	label_puntaje.text = texto_puntaje
	label_puntaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_puntaje.size = Vector2(1152, 40)
	label_puntaje.position = Vector2(0, 410)
	label_puntaje.add_theme_font_size_override("font_size", 24)
	add_child(label_puntaje)
	
	# Subtítulo
	var subtitulo = Label.new()
	subtitulo.text = texto_subtitulo
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.size = Vector2(1152, 40)
	subtitulo.position = Vector2(0, 475)
	subtitulo.add_theme_font_size_override("font_size", 20)
	subtitulo.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	add_child(subtitulo)
	
	# Espera 5 segundos y pasa al siguiente nivel conservando las monedas acumuladas
	await get_tree().create_timer(5.0).timeout
	if siguiente_escena == "res://menu_principal.tscn":
		get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file(siguiente_escena)

func guardar_progreso(nivel_max: int):
	var config = ConfigFile.new()
	config.load(RUTA_PROGRESO)
	config.set_value("progreso", "fecha", Time.get_date_string_from_system())
	config.set_value("progreso", "nivel_desbloqueado", nivel_max)
	config.save(RUTA_PROGRESO)
