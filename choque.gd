extends Control

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Corrige ortografía de los botones si estaban en minúsculas
	for btn in find_children("*", "Button", true, false):
		var txt = btn.text.to_lower()
		if "reintentar" in txt:
			btn.text = "Reintentar"
		elif "regresar" in txt or "menu" in txt or "menú" in txt:
			btn.text = "Regresar al menú"
	
	# Sonido de choque
	var sfx_choque = AudioStreamPlayer.new()
	sfx_choque.stream = load("res://audio/choque.mp3")
	add_child(sfx_choque)
	sfx_choque.play()
	
	# Creamos una etiqueta temporal para mostrar cuántos intentos quedan
	if get_tree().has_meta("vidas_guardadas"):
		var vidas_restantes = get_tree().get_meta("vidas_guardadas")
		var label_intentos = Label.new()
		label_intentos.text = "Te quedan " + str(vidas_restantes) + " vidas (intentos)."
		label_intentos.add_theme_font_size_override("font_size", 26)
		# Lo centramos en la pantalla
		label_intentos.position = Vector2(380, 260)
		add_child(label_intentos)

func _on_reintentar_pressed():
	var nivel_a_cargar = get_tree().get_meta("nivel_actual", "res://nivel_1.tscn")
	get_tree().change_scene_to_file(nivel_a_cargar)

func _on_regresaralmenu_pressed():
	get_tree().set_meta("vidas_guardadas", 3)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://menu_principal.tscn")
