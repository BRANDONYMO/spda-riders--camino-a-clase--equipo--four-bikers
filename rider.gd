extends CharacterBody2D

var carriles = [480, 550]
var carril_actual = 1 
var ancho_deseado = 110.0

@onready var anim_player = $AnimationPlayer
@onready var sprite = $Sprite2D
@onready var fondo1 = $"../Fondo1"
@onready var fondo2 = $"../Fondo2"

# --- FONDOS DE CICLO DÍA / ATARDECER / NOCHE ---
var tex_atardecer = load("res://images/07_Fondos/04_atardecer.png")
var tex_noche = load("res://images/07_Fondos/05_noche.png")

var tiempo_spawn = 0.0
var elementos_activos = []

var monedas = 0
var gasolina = 100.0
var vidas = 3
var tiene_turbo = false
var tiempo_turbo = 0.0
var cambiando_escena = false

# --- AUDIO ---
var sfx_moto = AudioStreamPlayer.new()
var sfx_moto_normal = AudioStreamPlayer.new()
var sfx_moneda = AudioStreamPlayer.new()

# -------------------------------------------------
# --- VARIABLES DE META Y DISTANCIA (AJUSTADAS) ---
# -------------------------------------------------
var distancia_recorrida = 0.0
var distancia_meta = 18000.0 
var senal_utvm_creada = false
var recta_final_creada = false
var nodo_utvm_ref = null
var ancho_utvm_escalado = 0.0
var fondo_detenido = false
var estacionando_en_utvm = false
var nivel_terminado = false
# -------------------------------------------------

var label_monedas_texto = Label.new()
var barra_gasolina = ProgressBar.new()
var contenedor_corazones = Control.new()
var label_vidas_texto = Label.new()
var label_turbo_estado = Label.new()
var barra_progreso_meta = ProgressBar.new()
var label_progreso_meta = Label.new()
var capa_pausa = CanvasLayer.new()

# --- CORAZONES EXTRA (MÁXIMO 2 POR NIVEL) ---
var corazones_generados = 0
var corazones_extra = 0
var capa_corazon = CanvasLayer.new()
var obstaculo_chocado = null

var rutas_obstaculos = [
	"res://images/03_Objetos_Interactivos/roca_obstaculo.png",
	"res://images/03_Objetos_Interactivos/cono_trafico.png",
	"res://images/03_Objetos_Interactivos/llantas_apiladas.png",
	"res://images/03_Objetos_Interactivos/caja_madera.png",
	"res://images/03_Objetos_Interactivos/barrera_construccion.png"
]

var rutas_coleccionables = [
	"res://images/03_Objetos_Interactivos/moneda_coleccionable.png",
	"res://images/03_Objetos_Interactivos/moneda_coleccionable.png",
	"res://images/03_Objetos_Interactivos/galon_gasolina.png",
	"res://images/03_Objetos_Interactivos/turbo_icono.png",
	"res://images/03_Objetos_Interactivos/vidas.png"
]

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	get_tree().set_meta("nivel_actual", "res://nivel_1.tscn")
	
	if get_tree().has_meta("vidas_guardadas"):
		vidas = get_tree().get_meta("vidas_guardadas")
	if get_tree().has_meta("monedas_guardadas"):
		monedas = get_tree().get_meta("monedas_guardadas")
		
	z_index = 10
	position.x = 200
	position.y = carriles[carril_actual]
	anim_player.play("Idle")
	ajustar_tamano()
	crear_hud_completo()
	crear_menu_pausa()
	crear_menu_corazon()
	configurar_audio()

func _input(event):
	if nivel_terminado or cambiando_escena or capa_corazon.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			alternar_pausa()

func alternar_pausa():
	var pausado = not get_tree().paused
	get_tree().paused = pausado
	capa_pausa.visible = pausado
	if pausado:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if sfx_moto.playing:
			sfx_moto.stop()
		if sfx_moto_normal.playing:
			sfx_moto_normal.stop()

func crear_menu_pausa():
	capa_pausa.layer = 100
	capa_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	capa_pausa.visible = false
	add_child(capa_pausa)
	
	var fondo_pausa = ColorRect.new()
	fondo_pausa.color = Color(0, 0, 0, 0.72)
	fondo_pausa.size = Vector2(1152, 648)
	capa_pausa.add_child(fondo_pausa)
	
	var titulo_pausa = Label.new()
	titulo_pausa.text = "PAUSA"
	titulo_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_pausa.size = Vector2(1152, 70)
	titulo_pausa.position = Vector2(0, 175)
	titulo_pausa.add_theme_font_size_override("font_size", 52)
	titulo_pausa.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	capa_pausa.add_child(titulo_pausa)
	
	var btn_continuar = Button.new()
	btn_continuar.text = "Continuar"
	btn_continuar.size = Vector2(260, 52)
	btn_continuar.position = Vector2(446, 285)
	btn_continuar.add_theme_font_size_override("font_size", 22)
	btn_continuar.pressed.connect(func(): alternar_pausa())
	capa_pausa.add_child(btn_continuar)
	
	var btn_menu = Button.new()
	btn_menu.text = "Regresar al menú"
	btn_menu.size = Vector2(260, 52)
	btn_menu.position = Vector2(446, 355)
	btn_menu.add_theme_font_size_override("font_size", 22)
	btn_menu.pressed.connect(func():
		get_tree().paused = false
		get_tree().set_meta("vidas_guardadas", 3)
		get_tree().set_meta("monedas_guardadas", 0)
		get_tree().change_scene_to_file("res://menu_principal.tscn")
	)
	capa_pausa.add_child(btn_menu)

func crear_menu_corazon():
	capa_corazon.layer = 110
	capa_corazon.process_mode = Node.PROCESS_MODE_ALWAYS
	capa_corazon.visible = false
	add_child(capa_corazon)

	var fondo_c = ColorRect.new()
	fondo_c.color = Color(0, 0, 0, 0.78)
	fondo_c.size = Vector2(1152, 648)
	capa_corazon.add_child(fondo_c)

	var titulo_c = Label.new()
	titulo_c.text = "¡CHOCASTE!\n¿Usar tu corazón extra para seguir aquí?"
	titulo_c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_c.size = Vector2(1152, 110)
	titulo_c.position = Vector2(0, 170)
	titulo_c.add_theme_font_size_override("font_size", 34)
	titulo_c.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	capa_corazon.add_child(titulo_c)

	var btn_usar = Button.new()
	btn_usar.text = "❤️ Usar corazón y seguir"
	btn_usar.size = Vector2(300, 52)
	btn_usar.position = Vector2(426, 300)
	btn_usar.add_theme_font_size_override("font_size", 20)
	btn_usar.pressed.connect(func():
		corazones_extra -= 1
		if is_instance_valid(obstaculo_chocado):
			elementos_activos.erase(obstaculo_chocado)
			obstaculo_chocado.queue_free()
		obstaculo_chocado = null
		capa_corazon.visible = false
		get_tree().paused = false
	)
	capa_corazon.add_child(btn_usar)

	var btn_intentos = Button.new()
	btn_intentos.text = "Ir a mis intentos (-1 vida)"
	btn_intentos.size = Vector2(300, 52)
	btn_intentos.position = Vector2(426, 370)
	btn_intentos.add_theme_font_size_override("font_size", 20)
	btn_intentos.pressed.connect(func():
		capa_corazon.visible = false
		get_tree().paused = false
		aplicar_choque_normal()
	)
	capa_corazon.add_child(btn_intentos)

func aplicar_choque_normal():
	cambiando_escena = true
	vidas -= 1
	actualizar_corazones_hud()
	get_tree().set_meta("vidas_guardadas", vidas)
	get_tree().set_meta("nivel_actual", "res://nivel_1.tscn")
	if vidas > 0:
		get_tree().call_deferred("change_scene_to_file", "res://choque.tscn")
	else:
		get_tree().set_meta("vidas_guardadas", 3)
		get_tree().set_meta("monedas_guardadas", 0)
		get_tree().call_deferred("change_scene_to_file", "res://game_over.tscn")

func configurar_audio():
	sfx_moto.stream = load("res://audio/motocontinuo.mp3")
	sfx_moto.volume_db = -6.0
	add_child(sfx_moto)
	
	sfx_moto_normal.stream = load("res://audio/motonormal.mp3")
	sfx_moto_normal.volume_db = -8.0
	add_child(sfx_moto_normal)
	
	sfx_moneda.stream = load("res://audio/monedarecolectada.mp3")
	add_child(sfx_moneda)

func actualizar_corazones_hud():
	var vidas_visibles = clampi(vidas, 0, 3)
	contenedor_corazones.size.x = (42.0 / 3.0) * float(vidas_visibles)
	label_vidas_texto.text = ": " + str(vidas)

func crear_hud_completo():
	var canvas_layer = CanvasLayer.new()
	add_child(canvas_layer)
	
	var icon_moneda = TextureRect.new()
	icon_moneda.texture = load("res://images/03_Objetos_Interactivos/moneda_coleccionable.png")
	icon_moneda.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	icon_moneda.size = Vector2(25, 25)
	icon_moneda.position = Vector2(20, 15)
	canvas_layer.add_child(icon_moneda)
	
	label_monedas_texto.text = ": " + str(monedas)
	label_monedas_texto.position = Vector2(50, 18)
	label_monedas_texto.add_theme_font_size_override("font_size", 18)
	canvas_layer.add_child(label_monedas_texto)
	
	var icon_gas = TextureRect.new()
	icon_gas.texture = load("res://images/03_Objetos_Interactivos/galon_gasolina.png")
	icon_gas.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	icon_gas.size = Vector2(25, 25)
	icon_gas.position = Vector2(150, 15)
	canvas_layer.add_child(icon_gas)
	
	barra_gasolina.min_value = 0
	barra_gasolina.max_value = 100
	barra_gasolina.value = 100
	barra_gasolina.size = Vector2(120, 18)
	barra_gasolina.position = Vector2(180, 18)
	canvas_layer.add_child(barra_gasolina)
	
	contenedor_corazones.clip_contents = true
	contenedor_corazones.position = Vector2(330, 17)
	contenedor_corazones.size = Vector2(42, 20)
	canvas_layer.add_child(contenedor_corazones)
	
	var icon_vida = TextureRect.new()
	icon_vida.texture = load("res://images/06_Senales_UI/vidas_corazones_1.png")
	icon_vida.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_vida.size = Vector2(42, 20)
	icon_vida.position = Vector2.ZERO
	contenedor_corazones.add_child(icon_vida)
	
	label_vidas_texto.position = Vector2(378, 18)
	label_vidas_texto.add_theme_font_size_override("font_size", 18)
	canvas_layer.add_child(label_vidas_texto)
	actualizar_corazones_hud()
	
	var icon_turbo = TextureRect.new()
	icon_turbo.texture = load("res://images/03_Objetos_Interactivos/turbo_icono.png")
	icon_turbo.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	icon_turbo.size = Vector2(25, 25)
	icon_turbo.position = Vector2(450, 15)
	canvas_layer.add_child(icon_turbo)
	
	label_turbo_estado.text = ": SIN TURBO"
	label_turbo_estado.position = Vector2(480, 18)
	label_turbo_estado.add_theme_font_size_override("font_size", 16)
	canvas_layer.add_child(label_turbo_estado)
	
	# --- INDICADOR DE NIVEL ACTUAL ---
	var label_nivel = Label.new()
	label_nivel.text = "NIVEL 1"
	label_nivel.position = Vector2(640, 16)
	label_nivel.add_theme_font_size_override("font_size", 20)
	label_nivel.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	canvas_layer.add_child(label_nivel)

	# --- BOTÓN VISIBLE DE PAUSA ---
	var btn_pausa_hud = Button.new()
	btn_pausa_hud.text = "⏸ Pausa (Enter)"
	btn_pausa_hud.size = Vector2(138, 32)
	btn_pausa_hud.position = Vector2(732, 12)
	btn_pausa_hud.focus_mode = Control.FOCUS_NONE
	btn_pausa_hud.pressed.connect(func(): alternar_pausa())
	canvas_layer.add_child(btn_pausa_hud)
	
	# --- PROGRESO DEL NIVEL (ESQUINA SUPERIOR DERECHA) ---
	var panel_meta = ColorRect.new()
	panel_meta.color = Color(0, 0, 0, 0.65)
	panel_meta.size = Vector2(250, 52)
	panel_meta.position = Vector2(882, 8)
	canvas_layer.add_child(panel_meta)
	
	label_progreso_meta.text = "META (UTVM): 0%"
	label_progreso_meta.position = Vector2(895, 12)
	label_progreso_meta.add_theme_font_size_override("font_size", 14)
	canvas_layer.add_child(label_progreso_meta)
	
	barra_progreso_meta.min_value = 0
	barra_progreso_meta.max_value = 100
	barra_progreso_meta.value = 0
	barra_progreso_meta.show_percentage = false
	barra_progreso_meta.size = Vector2(225, 16)
	barra_progreso_meta.position = Vector2(895, 36)
	
	var estilo_fondo_meta = StyleBoxFlat.new()
	estilo_fondo_meta.bg_color = Color(0.2, 0.2, 0.2, 1.0)
	estilo_fondo_meta.set_corner_radius_all(4)
	
	var estilo_lleno_meta = StyleBoxFlat.new()
	estilo_lleno_meta.bg_color = Color(0.18, 0.85, 0.35, 1.0)
	estilo_lleno_meta.set_corner_radius_all(4)
	
	barra_progreso_meta.add_theme_stylebox_override("background", estilo_fondo_meta)
	barra_progreso_meta.add_theme_stylebox_override("fill", estilo_lleno_meta)
	canvas_layer.add_child(barra_progreso_meta)
	
	var icon_bandera = TextureRect.new()
	icon_bandera.texture = load("res://images/06_Senales_UI/meta_1.png")
	icon_bandera.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	icon_bandera.size = Vector2(22, 22)
	icon_bandera.position = Vector2(1098, 10)
	canvas_layer.add_child(icon_bandera)

func _process(delta):
	if get_tree().paused or cambiando_escena:
		return

	# Si ya terminó y quedó estacionado frente a la puerta UTVM
	if nivel_terminado:
		if sfx_moto.playing:
			sfx_moto.stop()
		if sfx_moto_normal.playing:
			sfx_moto_normal.stop()
		if anim_player.current_animation != "Idle":
			anim_player.play("Idle")
		ajustar_tamano()
		return
		
	# Si ya cruzó la bandera de meta, avanza suave hasta pararse justo frente a la puerta UTVM
	if estacionando_en_utvm:
		var destino_puerta_x = 850.0
		position.y = move_toward(position.y, carriles[0], 260.0 * delta)
		if position.x < destino_puerta_x:
			position.x = min(position.x + 380.0 * delta, destino_puerta_x)
			if anim_player.current_animation != "Run":
				anim_player.play("Run")
		else:
			nivel_terminado = true
			if sfx_moto.playing:
				sfx_moto.stop()
			if sfx_moto_normal.playing:
				sfx_moto_normal.stop()
			anim_player.play("Idle")
			finalizar_nivel_utvm()
		ajustar_tamano()
		return
		
	var velocidad_base = 650
	
	# Lógica para activar el turbo solo con la tecla X
	if tiene_turbo and Input.is_key_pressed(KEY_X):
		tiempo_turbo = 3.0
		tiene_turbo = false
		label_turbo_estado.text = ": ¡TURBO ACTIVO!"
		
	if tiempo_turbo > 0:
		tiempo_turbo -= delta
		velocidad_base = 1100
		if tiempo_turbo <= 0:
			label_turbo_estado.text = ": SIN TURBO"

	var velocidad = 0
	
	# Movimiento hacia adelante (derecha)
	if Input.is_action_pressed("ui_right"):
		velocidad = velocidad_base
		if anim_player.current_animation != "Run":
			anim_player.play("Run")
			
		gasolina -= delta * 1.0
		if gasolina <= 0:
			cambiando_escena = true
			get_tree().set_meta("vidas_guardadas", 3)
			get_tree().set_meta("monedas_guardadas", 0)
			get_tree().set_meta("nivel_actual", "res://nivel_1.tscn")
			get_tree().call_deferred("change_scene_to_file", "res://game_over.tscn")
		barra_gasolina.value = gasolina
		
	# Flecha izquierda - Frena completamente
	elif Input.is_action_pressed("ui_left"):
		velocidad = 0
		if anim_player.current_animation != "Idle":
			anim_player.play("Idle")
	else:
		velocidad = 0
		if anim_player.current_animation != "Idle":
			anim_player.play("Idle")

	# Audio del motor: solo suena mientras la moto acelera
	if velocidad > 0 and tiempo_turbo > 0:
		if not sfx_moto.playing:
			sfx_moto.play()
	else:
		if sfx_moto.playing:
			sfx_moto.stop()

	if velocidad > 0 and tiempo_turbo <= 0:
		if not sfx_moto_normal.playing:
			sfx_moto_normal.play()
	else:
		if sfx_moto_normal.playing:
			sfx_moto_normal.stop()

	ajustar_tamano()

	# Movimiento del fondo (Parallax básico) mientras la UTVM no haya llenado la pantalla
	if velocidad > 0 and fondo1 and fondo2:
		if not fondo_detenido:
			fondo1.position.x -= velocidad * delta
			fondo2.position.x -= velocidad * delta
			
			var porcentaje_actual = (distancia_recorrida / distancia_meta) * 100.0
			
			if fondo1.position.x <= -1152:
				fondo1.position.x = fondo2.position.x + 1152
				if porcentaje_actual >= 50.0:
					fondo1.texture = tex_noche
				elif porcentaje_actual >= 20.0:
					fondo1.texture = tex_atardecer
					
			if fondo2.position.x <= -1152:
				fondo2.position.x = fondo1.position.x + 1152
				if porcentaje_actual >= 50.0:
					fondo2.texture = tex_noche
				elif porcentaje_actual >= 20.0:
					fondo2.texture = tex_atardecer

			distancia_recorrida += velocidad * delta
			
			var porcentaje_meta = clampf((distancia_recorrida / distancia_meta) * 100.0, 0.0, 100.0)
			barra_progreso_meta.value = porcentaje_meta
			label_progreso_meta.text = "META (UTVM): " + str(int(porcentaje_meta)) + "%"
			
			if distancia_recorrida >= (distancia_meta * 0.90) and not senal_utvm_creada:
				crear_senal_utvm()
				senal_utvm_creada = true
			
			if distancia_recorrida >= (distancia_meta - 1152.0) and not recta_final_creada:
				generar_recta_final_utvm()
				recta_final_creada = true

			for elem in elementos_activos:
				if is_instance_valid(elem):
					elem.position.x -= velocidad * delta
					if not elem.has_meta("es_fachada_utvm") and elem.position.x < -150:
						elem.queue_free()
						elementos_activos.erase(elem)
						
			if is_instance_valid(nodo_utvm_ref):
				var limite_x = 1152.0 - ancho_utvm_escalado
				if nodo_utvm_ref.position.x <= limite_x:
					var exceso = limite_x - nodo_utvm_ref.position.x
					for elem in elementos_activos:
						if is_instance_valid(elem):
							elem.position.x += exceso
					fondo_detenido = true
		else:
			position.x += velocidad * delta

	if velocidad > 0 and not recta_final_creada:
		tiempo_spawn += delta
		if tiempo_spawn >= 1.15:
			tiempo_spawn = 0.0
			crear_elemento_aleatorio()

	if Input.is_action_just_pressed("ui_up"):
		carril_actual = 0
		position.y = carriles[carril_actual]
		anim_player.play("Jump")
		ajustar_tamano()
		
	elif Input.is_action_just_pressed("ui_down"):
		carril_actual = 1
		position.y = carriles[carril_actual]
		anim_player.play("Fall")
		ajustar_tamano()

func crear_senal_utvm():
	var sprite_senal = Sprite2D.new()
	sprite_senal.texture = load("res://images/06_Senales_UI/utvm_1.png")
	sprite_senal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite_senal.scale = Vector2(0.24, 0.24)
	sprite_senal.z_index = 3
	sprite_senal.position = Vector2(1220.0, 432.0)
	get_parent().add_child(sprite_senal)
	elementos_activos.append(sprite_senal)

func generar_recta_final_utvm():
	var tex_utvm = load("res://images/07_Fondos/nivel1utvm.png")
	var escala_y = 646.0 / float(tex_utvm.get_height())
	ancho_utvm_escalado = float(tex_utvm.get_width()) * escala_y
	
	var x_inicio_utvm = max(fondo1.position.x, fondo2.position.x) + 1152.0
	
	var nodo_utvm = Node2D.new()
	nodo_utvm.z_index = 1
	nodo_utvm.position = Vector2(x_inicio_utvm, 0.0)
	nodo_utvm.set_meta("es_fachada_utvm", true)
	
	var sprite_utvm = Sprite2D.new()
	sprite_utvm.texture = tex_utvm
	sprite_utvm.centered = false
	sprite_utvm.scale = Vector2(escala_y, escala_y)
	nodo_utvm.add_child(sprite_utvm)
	
	get_parent().add_child(nodo_utvm)
	elementos_activos.append(nodo_utvm)
	nodo_utvm_ref = nodo_utvm
	
	var area = Area2D.new()
	area.z_index = 5
	var sprite_elem = Sprite2D.new()
	sprite_elem.texture = load("res://images/06_Senales_UI/meta_1.png")
	sprite_elem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite_elem.scale = Vector2(0.75, 0.75)
	
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(50, 320)
	
	var pos_x_meta = x_inicio_utvm + (ancho_utvm_escalado * 0.56)
	area.position = Vector2(pos_x_meta, 505.0)
	
	area.add_child(sprite_elem)
	col.shape = shape
	area.add_child(col)
	
	area.body_entered.connect(func(body):
		if body == self:
			if not estacionando_en_utvm and not nivel_terminado:
				estacionando_en_utvm = true
				barra_progreso_meta.value = 100.0
				label_progreso_meta.text = "META (UTVM): 100%"
				print("¡NIVEL COMPLETADO!")
	)
	
	get_parent().add_child(area)
	elementos_activos.append(area)

func finalizar_nivel_utvm():
	await get_tree().create_timer(2.2).timeout
	get_tree().set_meta("vidas_guardadas", 3)
	get_tree().call_deferred("change_scene_to_file", "res://nivel_completado.tscn")

func crear_elemento_aleatorio():
	var area = Area2D.new()
	area.z_index = 4
	var es_coleccionable = randi() % 2 == 0
	
	var ruta_txt = ""
	if es_coleccionable:
		ruta_txt = rutas_coleccionables[randi() % rutas_coleccionables.size()]
		if "vidas.png" in ruta_txt:
			if corazones_generados >= 2:
				ruta_txt = "res://images/03_Objetos_Interactivos/moneda_coleccionable.png"
			else:
				corazones_generados += 1
	else:
		ruta_txt = rutas_obstaculos[randi() % rutas_obstaculos.size()]
		
	var sprite_elem = Sprite2D.new()
	sprite_elem.texture = load(ruta_txt)
	if "vidas.png" in ruta_txt:
		sprite_elem.scale = Vector2(0.15, 0.15)
	else:
		sprite_elem.scale = Vector2(0.06, 0.06)
	area.add_child(sprite_elem)

	
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 22.0
	col.shape = shape
	area.add_child(col)
	
	var y_elegido = carriles[randi() % carriles.size()]
	area.position = Vector2(1200, y_elegido)
	
	area.body_entered.connect(func(body):
		if body == self and not cambiando_escena and not estacionando_en_utvm and not nivel_terminado:
			if es_coleccionable:
				if "moneda" in ruta_txt:
					sfx_moneda.play()
					monedas += 1
					get_tree().set_meta("monedas_guardadas", monedas)
					label_monedas_texto.text = ": " + str(monedas)
				elif "gasolina" in ruta_txt:
					gasolina = min(100.0, gasolina + 35.0)
					barra_gasolina.value = gasolina
				elif "turbo" in ruta_txt:
					tiene_turbo = true
					label_turbo_estado.text = ": ¡LISTO (Presiona X)!"
				elif "vidas.png" in ruta_txt:
					corazones_extra += 1
				
				area.queue_free()
				elementos_activos.erase(area)
			else:
				if corazones_extra > 0:
					obstaculo_chocado = area
					get_tree().paused = true
					capa_corazon.visible = true
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
					if sfx_moto.playing:
						sfx_moto.stop()
					if sfx_moto_normal.playing:
						sfx_moto_normal.stop()
				else:
					aplicar_choque_normal()
	)
	
	get_parent().add_child(area)
	elementos_activos.append(area)

func ajustar_tamano():
	if sprite and sprite.texture:
		var ancho_frame = float(sprite.texture.get_width()) / float(sprite.hframes)
		if ancho_frame > 0:
			var escala = ancho_deseado / ancho_frame
			sprite.scale = Vector2(escala, escala)
