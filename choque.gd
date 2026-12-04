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
	
	# Muestra cuántos corazones (reintentos) te quedan
	var vidas_restantes = get_tree().get_meta("vidas_guardadas", 0)
	var label_intentos = Label.new()
	if vidas_restantes == 1:
		label_intentos.text = "Usaste un corazón. Te queda 1 corazón extra."
	else:
		label_intentos.text = "Usaste un corazón. Te quedan " + str(vidas_restantes) + " corazones extra."
	label_intentos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_intentos.size = Vector2(1152, 40)
	label_intentos.add_theme_font_size_override("font_size", 26)
	label_intentos.position = Vector2(0, 260)
	add_child(label_intentos)

func _on_reintentar_pressed():
	var nivel_a_cargar = get_tree().get_meta("nivel_actual", "res://nivel_1.tscn")
	get_tree().change_scene_to_file(nivel_a_cargar)

func _on_regresaralmenu_pressed():
	get_tree().set_meta("vidas_guardadas", 0)
	get_tree().set_meta("monedas_guardadas", 0)
	get_tree().change_scene_to_file("res://menu_principal.tscn")
