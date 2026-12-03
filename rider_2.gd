extends CharacterBody2D # Nodo físico 2D controlado por el jugador (la moto)

var carriles = [510, 580] # Coordenadas Y del carril superior (0) e inferior (1) en Nivel 2
var carril_actual = 1 # Índice del carril inicial (empieza abajo, en Y = 580)
var ancho_deseado = 110.0 # Ancho fijo en píxeles para que la moto mantenga su escala

@onready var anim_player = $AnimationPlayer # Referencia al nodo de animaciones de la moto
@onready var sprite = $Sprite2D # Referencia al sprite de la moto
@onready var fondo1 = $"../Fondo1" # Primer fondo para el desplazamiento infinito (parallax)
@onready var fondo2 = $"../Fondo2" # Segundo fondo que empata detrás del primero

# --- FONDOS DE CICLO DÍA / ATARDECER / NOCHE ---
var tex_atardecer = load("res://images/07_Fondos/nivel2atardecer.png") # Precarga el fondo de atardecer del Nivel 2
var tex_noche = load("res://images/07_Fondos/nivel2anochecer.png") # Precarga el fondo nocturno del Nivel 2

var tiempo_spawn = 0.0 # Acumulador de segundos para sacar el siguiente objeto
var elementos_activos = [] # Lista de obstáculos, NPCs, monedas y fachada en pantalla

var monedas = 0 # Contador de monedas acumuladas
var gasolina = 100.0 # Nivel actual de combustible (0 a 100)
var vidas = 3 # Vidas actuales del jugador
var tiene_turbo = false # Indica si el jugador recogió un turbo listo para usar
var tiempo_turbo = 0.0 # Segundos restantes mientras el turbo está activo
var cambiando_escena = false # Bandera de seguridad para evitar dobles colisiones al cambiar de escena

# --- AUDIO ---
var sfx_moto = AudioStreamPlayer.new() # Reproductor del sonido del motor con turbo
var sfx_moto_normal = AudioStreamPlayer.new() # Reproductor del sonido del motor normal
var sfx_moneda = AudioStreamPlayer.new() # Reproductor del sonido al recoger moneda

# -------------------------------------------------
# --- VARIABLES DE META Y DISTANCIA ---
# -------------------------------------------------
var distancia_recorrida = 0.0 # Distancia virtual avanzada desde el inicio del nivel
var distancia_meta = 20000.0 # Meta total del Nivel 2 (más larga que el Nivel 1)
var senal_utvm_creada = false # Evita crear más de un letrero de aviso al 90%
var recta_final_creada = false # Evita crear más de una fachada UTVM y bandera de meta
var nodo_utvm_ref = null # Referencia a la fachada UTVM para detectar cuándo frenar el fondo
var ancho_utvm_escalado = 0.0 # Ancho final de la fachada UTVM ya escalada a la ventana
var fondo_detenido = false # Se vuelve true cuando la fachada UTVM llena toda la pantalla
var estacionando_en_utvm = false # Activa el avance automático tras cruzar la bandera
var nivel_terminado = false # Marca que la moto ya se detuvo frente a la puerta UTVM
# -------------------------------------------------

var label_monedas_texto = Label.new() # Etiqueta del contador de monedas en el HUD
var barra_gasolina = ProgressBar.new() # Barra visual de gasolina en el HUD
var contenedor_corazones = Control.new() # Contenedor que recorta visualmente los corazones
var label_vidas_texto = Label.new() # Etiqueta numérica de vidas en el HUD
var label_turbo_estado = Label.new() # Etiqueta de estado del turbo en el HUD
# --- VARIABLES DE PROGRESO A LA META ---
var barra_progreso_meta = ProgressBar.new() # Barra verde de progreso hacia la UTVM
var label_progreso_meta = Label.new() # Texto del porcentaje de avance hacia la meta
var capa_pausa = CanvasLayer.new() # Capa superior que dibuja el menú de pausa

# --- CORAZONES EXTRA (MÁXIMO 2 POR NIVEL) ---
var corazones_generados = 0
var corazones_extra = 0
var capa_corazon = CanvasLayer.new()
var obstaculo_chocado = null

# --- OBSTÁCULOS Y NPCS DEL NIVEL 2 (SIN VACA) ---
var rutas_obstaculos = [ # Lista de obstáculos estáticos y NPCs animados del Nivel 2
	"res://images/02_Obstaculos_NPCs/maguey1.png", # Obstáculo estático: maguey
	"res://images/06_Senales_UI/tronco_1.png", # Obstáculo estático: tronco
	"res://images/03_Objetos_Interactivos/roca_obstaculo.png", # Obstáculo estático: roca
	"res://images/03_Objetos_Interactivos/cono_trafico.png", # Obstáculo estático: cono
	"res://images/sprites run/ciclista run.png", # NPC animado: ciclista
	"res://images/sprites run/trabajador obra run.png", # NPC animado: trabajador
	"res://images/sprites run/vendedor run.png" # NPC animado: vendedor
]

var rutas_coleccionables = [ # Lista de objetos recolectables del Nivel 2
	"res://images/03_Objetos_Interactivos/moneda_coleccionable.png", # Moneda
	"res://images/03_Objetos_Interactivos/galon_gasolina.png", # Galón de gasolina
	"res://images/03_Objetos_Interactivos/turbo_icono.png", # Ícono de turbo
	"res://images/03_Objetos_Interactivos/vidas.png" # Corazón extra
]

func _ready(): # Se ejecuta una vez al cargar el Nivel 2
	process_mode = Node.PROCESS_MODE_ALWAYS # Permite escuchar Enter/ESC/P incluso con el juego pausado
	get_tree().paused = false # Asegura que la escena arranque sin pausa
	get_tree().set_meta("nivel_actual", "res://nivel_2.tscn") # Guarda que estamos en Nivel 2
	
	if get_tree().has_meta("vidas_guardadas"): # Revisa si vienen vidas guardadas tras un choque
		vidas = get_tree().get_meta("vidas_guardadas") # Recupera las vidas restantes
	if get_tree().has_meta("monedas_guardadas"): # Revisa si vienen monedas acumuladas
		monedas = get_tree().get_meta("monedas_guardadas") # Recupera las monedas
		
	z_index = 10 # Dibuja la moto por encima del fondo, obstáculos y bandera
	position.x = 200 # Posición X fija de la moto durante el trayecto
	position.y = carriles[carril_actual] # Coloca la moto en el carril inicial
	anim_player.play("Idle") # Arranca con animación detenida
	ajustar_tamano() # Escala el sprite al ancho deseado
	crear_hud_completo() # Construye la barra superior del HUD
	crear_menu_pausa() # Construye el menú de pausa oculto
	crear_menu_corazon() # Construye la ventana de corazón extra
	configurar_audio() # Carga los sonidos del nivel

func _input(event): # Escucha eventos puntuales de teclado
	if nivel_terminado or cambiando_escena or capa_corazon.visible: # Bloquea la pausa si ya ganó, cambia de escena o pregunta por corazón
		return # Sale de la función
	if event is InputEventKey and event.pressed and not event.echo: # Detecta pulsación única (sin repetición)
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE or event.keycode == KEY_P: # Si presionó Enter, ESC o P
			alternar_pausa() # Pausa o reanuda la partida

func alternar_pausa(): # Activa o desactiva la pausa del juego
	var pausado = not get_tree().paused # Invierte el estado actual de pausa
	get_tree().paused = pausado # Congela o descongela los nodos del juego
	capa_pausa.visible = pausado # Muestra u oculta el menú de pausa
	if pausado: # Si entró en pausa
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE) # Muestra el cursor para usar los botones
		if sfx_moto.playing: # Si sonaba el turbo
			sfx_moto.stop() # Detiene el sonido del turbo
		if sfx_moto_normal.playing: # Si sonaba el motor normal
			sfx_moto_normal.stop() # Detiene el sonido del motor

func crear_menu_pausa(): # Crea el menú de pausa desde código
	capa_pausa.layer = 100 # Capa alta para aparecer sobre el HUD
	capa_pausa.process_mode = Node.PROCESS_MODE_ALWAYS # Sus botones funcionan estando pausado
	capa_pausa.visible = false # Inicia oculto
	add_child(capa_pausa) # Lo añade a la escena
	
	var fondo_pausa = ColorRect.new() # Rectángulo oscuro semitransparente
	fondo_pausa.color = Color(0, 0, 0, 0.72) # Negro con 72% de opacidad
	fondo_pausa.size = Vector2(1152, 648) # Cubre toda la ventana
	capa_pausa.add_child(fondo_pausa) # Lo añade a la capa de pausa
	
	var titulo_pausa = Label.new() # Etiqueta con el título "PAUSA"
	titulo_pausa.text = "PAUSA" # Asigna el texto
	titulo_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER # Centra horizontalmente
	titulo_pausa.size = Vector2(1152, 70) # Ancho completo para centrar bien
	titulo_pausa.position = Vector2(0, 175) # Posición vertical superior
	titulo_pausa.add_theme_font_size_override("font_size", 52) # Tamaño de fuente 52 px
	titulo_pausa.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Color dorado
	capa_pausa.add_child(titulo_pausa) # Lo añade a la capa de pausa
	
	var btn_continuar = Button.new() # Botón para reanudar la partida
	btn_continuar.text = "Continuar" # Texto del botón
	btn_continuar.size = Vector2(260, 52) # Dimensiones del botón
	btn_continuar.position = Vector2(446, 285) # Centrado horizontalmente
	btn_continuar.add_theme_font_size_override("font_size", 22) # Tamaño de letra 22 px
	btn_continuar.pressed.connect(func(): alternar_pausa()) # Al dar clic, quita la pausa
	capa_pausa.add_child(btn_continuar) # Añade el botón
	
	var btn_menu = Button.new() # Botón para salir al menú principal
	btn_menu.text = "Regresar al menú" # Texto del botón
	btn_menu.size = Vector2(260, 52) # Dimensiones del botón
	btn_menu.position = Vector2(446, 355) # Debajo del botón Continuar
	btn_menu.add_theme_font_size_override("font_size", 22) # Tamaño de letra 22 px
	btn_menu.pressed.connect(func(): # Conecta la acción al presionar el botón
		get_tree().paused = false # Despausa antes de cambiar de escena
		get_tree().set_meta("vidas_guardadas", 3) # Reinicia vidas a 3
		get_tree().set_meta("monedas_guardadas", 0) # Reinicia monedas a 0
		get_tree().change_scene_to_file("res://menu_principal.tscn") # Carga el menú principal
	) # Cierra la conexión del botón
	capa_pausa.add_child(btn_menu) # Añade el botón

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
	get_tree().set_meta("nivel_actual", "res://nivel_2.tscn")
	if vidas > 0:
		get_tree().call_deferred("change_scene_to_file", "res://choque.tscn")
	else:
		get_tree().set_meta("vidas_guardadas", 3)
		get_tree().set_meta("monedas_guardadas", 0)
		get_tree().call_deferred("change_scene_to_file", "res://game_over.tscn")

func configurar_audio(): # Carga y configura los reproductores de sonido
	sfx_moto.stream = load("res://audio/motocontinuo.mp3") # Audio del motor en turbo
	sfx_moto.volume_db = -6.0 # Baja 6 dB el volumen
	add_child(sfx_moto) # Lo añade a la escena
	
	sfx_moto_normal.stream = load("res://audio/motonormal.mp3") # Audio del motor normal
	sfx_moto_normal.volume_db = -8.0 # Baja 8 dB el volumen
	add_child(sfx_moto_normal) # Lo añade a la escena
	
	sfx_moneda.stream = load("res://audio/monedarecolectada.mp3") # Audio de moneda recogida
	add_child(sfx_moneda) # Lo añade a la escena

func actualizar_corazones_hud(): # Actualiza los corazones visibles y el número de vidas
	var vidas_visibles = clampi(vidas, 0, 3) # Limita el número de corazones entre 0 y 3
	contenedor_corazones.size.x = (42.0 / 3.0) * float(vidas_visibles) # Recorta 14 px por cada vida perdida
	label_vidas_texto.text = ": " + str(vidas) # Actualiza el contador numérico

func crear_hud_completo(): # Crea todos los elementos gráficos del HUD superior
	var canvas_layer = CanvasLayer.new() # Capa fija en pantalla para la interfaz
	add_child(canvas_layer) # La agrega al jugador
	
	var icon_moneda = TextureRect.new() # Ícono de moneda
	icon_moneda.texture = load("res://images/03_Objetos_Interactivos/moneda_coleccionable.png") # Carga textura
	icon_moneda.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_moneda.size = Vector2(25, 25) # Tamaño 25x25 px
	icon_moneda.position = Vector2(20, 15) # Esquina superior izquierda
	canvas_layer.add_child(icon_moneda) # Lo añade al HUD
	
	label_monedas_texto.text = ": " + str(monedas) # Texto inicial de monedas
	label_monedas_texto.position = Vector2(50, 18) # A la derecha del ícono
	label_monedas_texto.add_theme_font_size_override("font_size", 18) # Fuente 18 px
	canvas_layer.add_child(label_monedas_texto) # Lo añade al HUD
	
	var icon_gas = TextureRect.new() # Ícono del galón de gasolina
	icon_gas.texture = load("res://images/03_Objetos_Interactivos/galon_gasolina.png") # Carga textura
	icon_gas.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_gas.size = Vector2(25, 25) # Tamaño 25x25 px
	icon_gas.position = Vector2(150, 15) # Posición en el HUD
	canvas_layer.add_child(icon_gas) # Lo añade al HUD
	
	barra_gasolina.min_value = 0 # Valor mínimo de la barra
	barra_gasolina.max_value = 100 # Valor máximo de la barra
	barra_gasolina.value = 100 # Empieza llena
	barra_gasolina.size = Vector2(120, 18) # Tamaño de la barra
	barra_gasolina.position = Vector2(180, 18) # Posición junto al ícono
	canvas_layer.add_child(barra_gasolina) # La añade al HUD
	
	contenedor_corazones.clip_contents = true # Recorta lo que sobresalga de su ancho
	contenedor_corazones.position = Vector2(330, 17) # Posición en el HUD
	contenedor_corazones.size = Vector2(42, 20) # Ancho completo para 3 corazones
	canvas_layer.add_child(contenedor_corazones) # Lo añade al HUD
	
	var icon_vida = TextureRect.new() # Imagen con los 3 corazones
	icon_vida.texture = load("res://images/06_Senales_UI/vidas_corazones_1.png") # Carga textura
	icon_vida.expand_mode = TextureRect.EXPAND_IGNORE_SIZE # Mantiene tamaño fijo para recortarse bien
	icon_vida.size = Vector2(42, 20) # Tamaño fijo 42x20 px
	icon_vida.position = Vector2.ZERO # Alineado en (0,0) dentro del contenedor
	contenedor_corazones.add_child(icon_vida) # Lo mete al contenedor recortable
	
	label_vidas_texto.position = Vector2(378, 18) # Posición del texto de vidas
	label_vidas_texto.add_theme_font_size_override("font_size", 18) # Fuente 18 px
	canvas_layer.add_child(label_vidas_texto) # Lo añade al HUD
	actualizar_corazones_hud() # Sincroniza corazones y número inicial
	
	var icon_turbo = TextureRect.new() # Ícono del turbo
	icon_turbo.texture = load("res://images/03_Objetos_Interactivos/turbo_icono.png") # Carga textura
	icon_turbo.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_turbo.size = Vector2(25, 25) # Tamaño 25x25 px
	icon_turbo.position = Vector2(450, 15) # Posición en el HUD
	canvas_layer.add_child(icon_turbo) # Lo añade al HUD
	
	label_turbo_estado.text = ": SIN TURBO" # Estado inicial sin turbo
	label_turbo_estado.position = Vector2(480, 18) # Junto al ícono de turbo
	label_turbo_estado.add_theme_font_size_override("font_size", 16) # Fuente 16 px
	canvas_layer.add_child(label_turbo_estado) # Lo añade al HUD
	
	# --- INDICADOR DE NIVEL ACTUAL ---
	var label_nivel = Label.new() # Etiqueta del nivel actual
	label_nivel.text = "NIVEL 2" # Muestra Nivel 2
	label_nivel.position = Vector2(640, 16) # Posición en la barra superior
	label_nivel.add_theme_font_size_override("font_size", 20) # Fuente 20 px
	label_nivel.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Color dorado
	canvas_layer.add_child(label_nivel) # Lo añade al HUD

	# --- BOTÓN VISIBLE DE PAUSA ---
	var btn_pausa_hud = Button.new() # Botón visible para pausar
	btn_pausa_hud.text = "⏸ Pausa (Enter)" # Texto con atajo
	btn_pausa_hud.size = Vector2(138, 32) # Dimensiones del botón
	btn_pausa_hud.position = Vector2(732, 12) # Entre el nivel y la barra de meta
	btn_pausa_hud.focus_mode = Control.FOCUS_NONE # Evita que Enter lo active por foco accidental
	btn_pausa_hud.pressed.connect(func(): alternar_pausa()) # Abre/cierra pausa al dar clic
	canvas_layer.add_child(btn_pausa_hud) # Lo añade al HUD
	
	# --- PROGRESO DEL NIVEL (ESQUINA SUPERIOR DERECHA) ---
	var panel_meta = ColorRect.new() # Panel semitransparente para la barra de meta
	panel_meta.color = Color(0, 0, 0, 0.65) # Negro al 65% de opacidad
	panel_meta.size = Vector2(250, 52) # Tamaño del panel
	panel_meta.position = Vector2(882, 8) # Esquina superior derecha
	canvas_layer.add_child(panel_meta) # Lo añade al HUD
	
	label_progreso_meta.text = "META (UTVM): 0%" # Texto inicial del porcentaje
	label_progreso_meta.position = Vector2(895, 12) # Posición dentro del panel
	label_progreso_meta.add_theme_font_size_override("font_size", 14) # Fuente 14 px
	canvas_layer.add_child(label_progreso_meta) # Lo añade al HUD
	
	barra_progreso_meta.min_value = 0 # Mínimo 0%
	barra_progreso_meta.max_value = 100 # Máximo 100%
	barra_progreso_meta.value = 0 # Empieza en 0%
	barra_progreso_meta.show_percentage = false # Oculta porcentaje nativo de ProgressBar
	barra_progreso_meta.size = Vector2(225, 16) # Dimensiones de la barra
	barra_progreso_meta.position = Vector2(895, 36) # Debajo del texto
	
	var estilo_fondo_meta = StyleBoxFlat.new() # Estilo del fondo vacío de la barra
	estilo_fondo_meta.bg_color = Color(0.2, 0.2, 0.2, 1.0) # Gris oscuro
	estilo_fondo_meta.set_corner_radius_all(4) # Bordes redondeados 4 px
	
	var estilo_lleno_meta = StyleBoxFlat.new() # Estilo del relleno de avance
	estilo_lleno_meta.bg_color = Color(0.18, 0.85, 0.35, 1.0) # Color verde
	estilo_lleno_meta.set_corner_radius_all(4) # Bordes redondeados 4 px
	
	barra_progreso_meta.add_theme_stylebox_override("background", estilo_fondo_meta) # Aplica estilo de fondo
	barra_progreso_meta.add_theme_stylebox_override("fill", estilo_lleno_meta) # Aplica estilo de relleno
	canvas_layer.add_child(barra_progreso_meta) # Añade la barra al HUD
	
	var icon_bandera = TextureRect.new() # Mini ícono de bandera de meta
	icon_bandera.texture = load("res://images/06_Senales_UI/meta_1.png") # Carga textura
	icon_bandera.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_bandera.size = Vector2(22, 22) # Tamaño 22x22 px
	icon_bandera.position = Vector2(1098, 10) # Esquina derecha del panel
	canvas_layer.add_child(icon_bandera) # Lo añade al HUD

func _process(delta): # Bucle principal ejecutado cada frame (delta = segundos del frame)
	if get_tree().paused or cambiando_escena: # Si está pausado o saliendo de la escena, detiene lógica
		return # Sale sin actualizar

	# Si ya terminó y quedó estacionado frente a la puerta UTVM
	if nivel_terminado: # Estado final estacionado
		if sfx_moto.playing: # Si seguía sonando turbo
			sfx_moto.stop() # Lo detiene
		if sfx_moto_normal.playing: # Si seguía sonando motor normal
			sfx_moto_normal.stop() # Lo detiene
		if anim_player.current_animation != "Idle": # Mantiene animación quieta
			anim_player.play("Idle") # Reproduce Idle
		ajustar_tamano() # Mantiene la escala correcta para que no crezca
		return # Termina el frame
		
	# Si ya cruzó la bandera de meta, avanza suave hasta pararse justo frente a la puerta UTVM
	if estacionando_en_utvm: # Cinemática de llegada a la UTVM
		var destino_puerta_x = 850.0 # Posición X final frente a la puerta
		position.y = move_toward(position.y, carriles[0], 260.0 * delta) # Sube suave al carril superior (510) para no cortarse abajo
		if position.x < destino_puerta_x: # Si aún no llega al punto de estacionado
			position.x = min(position.x + 380.0 * delta, destino_puerta_x) # Avanza suave sin pasarse de 850
			if anim_player.current_animation != "Run": # Si no estaba corriendo
				anim_player.play("Run") # Reproduce Run
		else: # Ya llegó frente a la puerta
			nivel_terminado = true # Marca nivel completado
			if sfx_moto.playing: # Apaga sonido turbo
				sfx_moto.stop()
			if sfx_moto_normal.playing: # Apaga sonido normal
				sfx_moto_normal.stop()
			anim_player.play("Idle") # Detiene animación en Idle
			finalizar_nivel_utvm() # Espera 2.2s y pasa a pantalla de trofeo
		ajustar_tamano() # Ajusta escala del sprite
		return # No procesa controles manuales
		
	var velocidad_base = 650 # Velocidad normal en píxeles por segundo
	
	if tiene_turbo and Input.is_key_pressed(KEY_X): # Activa turbo solo con la tecla X
		tiempo_turbo = 3.0 # Duración de 3 segundos
		tiene_turbo = false # Consume el turbo
		label_turbo_estado.text = ": ¡TURBO ACTIVO!" # Avisa en el HUD
		
	if tiempo_turbo > 0: # Si el turbo está corriendo
		tiempo_turbo -= delta # Descuenta tiempo restante
		velocidad_base = 1100 # Sube velocidad a 1100 px/s
		if tiempo_turbo <= 0: # Cuando se acaba el turbo
			label_turbo_estado.text = ": SIN TURBO" # Restaura etiqueta

	var velocidad = 0 # Velocidad efectiva del frame actual
	
	if Input.is_action_pressed("ui_right"): # Si mantiene flecha derecha (acelerar)
		velocidad = velocidad_base # Aplica velocidad normal o turbo
		if anim_player.current_animation != "Run": # Pone animación de manejo
			anim_player.play("Run")
			
		gasolina -= delta * 1.0 # Consume 1 unidad de gasolina por segundo
		if gasolina <= 0: # Si se vacía el tanque
			cambiando_escena = true # Bloquea nuevas colisiones
			get_tree().set_meta("vidas_guardadas", 3) # Restaura vidas
			get_tree().set_meta("monedas_guardadas", 0) # Reinicia monedas
			get_tree().set_meta("nivel_actual", "res://nivel_2.tscn") # Registra que perdió en Nivel 2
			get_tree().call_deferred("change_scene_to_file", "res://game_over.tscn") # Cambia a Game Over sin error
		barra_gasolina.value = gasolina # Actualiza barra en el HUD
		
	# Flecha izquierda - Frena completamente
	elif Input.is_action_pressed("ui_left"): # Si mantiene flecha izquierda (freno)
		velocidad = 0 # Frena a 0
		if anim_player.current_animation != "Idle": # Pone animación detenida
			anim_player.play("Idle")
	else: # Si no presiona flechas horizontales
		velocidad = 0 # Queda quieta
		if anim_player.current_animation != "Idle": # Pone animación detenida
			anim_player.play("Idle")

	# Audio del motor: solo suena mientras la moto acelera
	if velocidad > 0 and tiempo_turbo > 0: # Si acelera con turbo
		if not sfx_moto.playing:
			sfx_moto.play()
	else:
		if sfx_moto.playing:
			sfx_moto.stop()

	if velocidad > 0 and tiempo_turbo <= 0: # Si avanza sin turbo
		if not sfx_moto_normal.playing: # Prende audio normal
			sfx_moto_normal.play()
	else: # Si frena o usa turbo
		if sfx_moto_normal.playing: # Apaga audio normal
			sfx_moto_normal.stop()

	ajustar_tamano() # Mantiene la escala de la moto consistente

	if not fondo_detenido: # Mientras la fachada UTVM no haya llenado la pantalla
		if velocidad > 0 and fondo1 and fondo2: # Si la moto acelera y los fondos existen
			fondo1.position.x -= velocidad * delta # Desplaza fondo 1 a la izquierda
			fondo2.position.x -= velocidad * delta # Desplaza fondo 2 a la izquierda
			
			var porcentaje_actual = (distancia_recorrida / distancia_meta) * 100.0 # Porcentaje actual del trayecto
			
			if fondo1.position.x <= -1152: # Cuando fondo 1 sale por la izquierda
				fondo1.position.x = fondo2.position.x + 1152 # Lo recicla detrás de fondo 2
				if porcentaje_actual >= 50.0: # Desde el 50% cambia a noche
					fondo1.texture = tex_noche
				elif porcentaje_actual >= 20.0: # Entre 20% y 49% cambia a atardecer
					fondo1.texture = tex_atardecer
					
			if fondo2.position.x <= -1152: # Cuando fondo 2 sale por la izquierda
				fondo2.position.x = fondo1.position.x + 1152 # Lo recicla detrás de fondo 1
				if porcentaje_actual >= 50.0: # Desde el 50% cambia a noche
					fondo2.texture = tex_noche
				elif porcentaje_actual >= 20.0: # Entre 20% y 49% cambia a atardecer
					fondo2.texture = tex_atardecer

			distancia_recorrida += velocidad * delta # Suma avance de este frame
			
			var porcentaje_meta = clampf((distancia_recorrida / distancia_meta) * 100.0, 0.0, 100.0) # Limita entre 0 y 100%
			barra_progreso_meta.value = porcentaje_meta # Actualiza barra verde
			label_progreso_meta.text = "META (UTVM): " + str(int(porcentaje_meta)) + "%" # Actualiza texto de porcentaje
			
			if distancia_recorrida >= (distancia_meta * 0.90) and not senal_utvm_creada: # Al 90% saca letrero UTVM
				crear_senal_utvm() # Crea el letrero
				senal_utvm_creada = true # Marca que ya salió
				
			if distancia_recorrida >= (distancia_meta - 1152.0) and not recta_final_creada: # A una pantalla de la meta
				generar_recta_final_utvm() # Genera fachada UTVM y bandera
				recta_final_creada = true # Detiene spawn de obstáculos

		# --- EXPLICACIÓN PARA EL PROFESOR: MOVIMIENTO INDEPENDIENTE ---
		for elem in elementos_activos: # Recorre todos los objetos activos en pista
			if is_instance_valid(elem): # Verifica que el nodo no haya sido borrado
				var velocidad_movimiento = velocidad # Por defecto se mueven a la velocidad de la moto
				if elem.has_meta("velocidad_propia"): # Si el elemento es un NPC que corre/avanza solo
					velocidad_movimiento -= elem.get_meta("velocidad_propia") # Resta su velocidad propia para avanzar hacia la derecha respecto al fondo
				elem.position.x -= velocidad_movimiento * delta # Aplica el desplazamiento resultante
				if not elem.has_meta("es_fachada_utvm") and elem.position.x < -150: # Si salió de pantalla y no es la fachada
					elem.queue_free() # Elimina el nodo para liberar memoria
					elementos_activos.erase(elem) # Lo quita de la lista

		if is_instance_valid(nodo_utvm_ref): # Si la fachada UTVM ya entró a escena
			var limite_x = 1152.0 - ancho_utvm_escalado # Posición exacta donde su borde derecho empata con la pantalla
			if nodo_utvm_ref.position.x <= limite_x: # Si ya alcanzó el tope derecho
				var exceso = limite_x - nodo_utvm_ref.position.x # Calcula píxeles sobrantes de este frame
				for elem in elementos_activos: # Compensa el exceso en todos los objetos
					if is_instance_valid(elem):
						elem.position.x += exceso # Encuadra la fachada sin bordes negros
				fondo_detenido = true # Frena el scroll del fondo
	else: # Cuando el fondo ya está detenido frente a la UTVM
		position.x += velocidad * delta # Ahora avanza la moto físicamente hacia la meta

	if velocidad > 0 and not recta_final_creada: # Genera obstáculos solo mientras avanza antes de la recta final
		tiempo_spawn += delta # Acumula tiempo
		if tiempo_spawn >= 0.6: # En Nivel 2 genera un objeto cada 0.6 segundos
			tiempo_spawn = 0.0 # Reinicia temporizador
			crear_elemento_aleatorio() # Crea obstáculo, NPC o coleccionable

	if Input.is_action_just_pressed("ui_up"): # Al pulsar flecha arriba
		carril_actual = 0 # Cambia al carril superior
		position.y = carriles[carril_actual] # Mueve moto a Y = 510
		anim_player.play("Jump") # Reproduce animación Jump
		ajustar_tamano() # Recalcula escala
		
	elif Input.is_action_just_pressed("ui_down"): # Al pulsar flecha abajo
		carril_actual = 1 # Cambia al carril inferior
		position.y = carriles[carril_actual] # Mueve moto a Y = 580
		anim_player.play("Fall") # Reproduce animación Fall
		ajustar_tamano() # Recalcula escala

func crear_senal_utvm(): # Crea el letrero decorativo de la UTVM al 90%
	var sprite_senal = Sprite2D.new() # Crea sprite
	sprite_senal.texture = load("res://images/06_Senales_UI/utvm_1.png") # Carga textura
	sprite_senal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Evita borrosidad
	sprite_senal.scale = Vector2(0.24, 0.24) # Escala del letrero
	sprite_senal.z_index = 3 # Detrás de la moto y delante del fondo
	sprite_senal.position = Vector2(1220.0, 455.0) # Aparece por la derecha sobre la banqueta
	get_parent().add_child(sprite_senal) # Lo agrega al nivel
	elementos_activos.append(sprite_senal) # Lo registra para el desplazamiento

func generar_recta_final_utvm(): # Crea la fachada final de la UTVM (utvm2.png) y el arco de meta
	var tex_utvm = load("res://images/07_Fondos/utvm2.png") # Carga fachada del Nivel 2
	var escala_y = 656.0 / float(tex_utvm.get_height()) # Escala proporcional a 656 px de alto
	ancho_utvm_escalado = float(tex_utvm.get_width()) * escala_y # Guarda ancho resultante en píxeles
	
	var x_inicio_utvm = max(fondo1.position.x, fondo2.position.x) + 1152.0 # Empata exacto al borde derecho del último fondo
	
	var nodo_utvm = Node2D.new() # Contenedor de la fachada
	nodo_utvm.z_index = 1 # Delante de Fondo1/Fondo2
	nodo_utvm.position = Vector2(x_inicio_utvm, -8.0) # Sube 8 px en Y para empatar el asfalto
	nodo_utvm.set_meta("es_fachada_utvm", true) # Evita que el limpiador la borre
	
	var sprite_utvm = Sprite2D.new() # Sprite de la fachada
	sprite_utvm.texture = tex_utvm # Asigna textura
	sprite_utvm.centered = false # Origen en esquina superior izquierda
	sprite_utvm.scale = Vector2(escala_y, escala_y) # Aplica escala uniforme
	nodo_utvm.add_child(sprite_utvm) # Mete el sprite en el contenedor
	
	get_parent().add_child(nodo_utvm) # Añade fachada al nivel
	elementos_activos.append(nodo_utvm) # La agrega al scroll
	nodo_utvm_ref = nodo_utvm # Guarda referencia para detener el scroll
	
	var area = Area2D.new() # Área detectora de la meta
	area.z_index = 5 # Delante de fachada y detrás de la moto
	var sprite_elem = Sprite2D.new() # Sprite de la bandera
	sprite_elem.texture = load("res://images/06_Senales_UI/meta_1.png") # Carga textura
	sprite_elem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Pixel art nítido
	sprite_elem.scale = Vector2(0.75, 0.75) # Tamaño de la bandera
	
	var col = CollisionShape2D.new() # Colisionador de meta
	var shape = RectangleShape2D.new() # Rectángulo vertical
	shape.size = Vector2(50, 320) # Cubre ambos carriles
	
	var pos_x_meta = x_inicio_utvm + (ancho_utvm_escalado * 0.56) # Posiciona la meta al 56% de la fachada
	area.position = Vector2(pos_x_meta, 535.0) # Centrada verticalmente en los carriles del Nivel 2
	
	area.add_child(sprite_elem) # Añade sprite al Area2D
	col.shape = shape # Asigna rectángulo al colisionador
	area.add_child(col) # Añade colisionador al Area2D
	
	area.body_entered.connect(func(body): # Señal al cruzar la bandera
		if body == self: # Verifica que sea la moto del jugador
			if not estacionando_en_utvm and not nivel_terminado: # Evita doble disparo
				estacionando_en_utvm = true # Inicia estacionamiento automático
				barra_progreso_meta.value = 100.0 # Marca 100% en la barra
				label_progreso_meta.text = "META (UTVM): 100%" # Marca 100% en el texto
				print("¡NIVEL COMPLETADO!") # Registro en consola
	) # Cierra la señal de meta
	
	get_parent().add_child(area) # Añade meta al nivel
	elementos_activos.append(area) # La mueve junto con la fachada

func finalizar_nivel_utvm(): # Pausa breve frente a la puerta antes de cambiar a victoria
	await get_tree().create_timer(2.2).timeout # Espera 2.2 segundos
	get_tree().set_meta("vidas_guardadas", 3) # Restaura 3 vidas para el Nivel 3
	get_tree().call_deferred("change_scene_to_file", "res://nivel_completado.tscn") # Cambia de escena de forma segura

func crear_elemento_aleatorio(): # Genera obstáculos estáticos, NPCs animados o coleccionables
	var area = Area2D.new() # Área de colisión del objeto
	area.z_index = 4 # Capa de pista
	var es_coleccionable = randi() % 2 == 0 # 50% coleccionable, 50% obstáculo/NPC
	
	var ruta_txt = "" # Ruta de la textura elegida
	if es_coleccionable: # Si toca coleccionable
		ruta_txt = rutas_coleccionables[randi() % rutas_coleccionables.size()] # Elige uno al azar
		if "vidas.png" in ruta_txt:
			if corazones_generados >= 2:
				ruta_txt = "res://images/03_Objetos_Interactivos/moneda_coleccionable.png"
			else:
				corazones_generados += 1
	else: # Si toca obstáculo o NPC
		ruta_txt = rutas_obstaculos[randi() % rutas_obstaculos.size()] # Elige uno al azar
		
	var sprite_elem = Sprite2D.new() # Sprite del objeto
	sprite_elem.texture = load(ruta_txt) # Carga la imagen
	
	var es_animado = false # Bandera para saber si es hoja de sprites (NPC)
	var frames_totales = 8 # Total de frames por hoja de NPC
	var velocidad_npc = 0 # Velocidad propia (0 = estático)
	
	if "ciclista run" in ruta_txt: # Configuración del ciclista
		es_animado = true # Activa animación
		sprite_elem.scale = Vector2(0.20, 0.20) # Escala visual
		sprite_elem.position.y = 8 # Ajuste vertical al asfalto
		velocidad_npc = 200 # Velocidad rápida
	elif "trabajador obra run" in ruta_txt: # Configuración del trabajador
		es_animado = true # Activa animación
		sprite_elem.scale = Vector2(0.18, 0.18) # Escala visual
		sprite_elem.position.y = 8 # Ajuste vertical
		velocidad_npc = 150 # Velocidad media-alta
	elif "vendedor run" in ruta_txt: # Configuración del vendedor
		es_animado = true # Activa animación
		sprite_elem.scale = Vector2(0.18, 0.18) # Escala visual
		sprite_elem.position.y = 8 # Ajuste vertical
		velocidad_npc = 120 # Velocidad media
	elif "maguey" in ruta_txt: # Configuración del maguey
		sprite_elem.scale = Vector2(0.06, 0.06) # Escala pequeña
		sprite_elem.position.y = 15 # Ajuste al piso
	elif "tronco" in ruta_txt: # Configuración del tronco
		sprite_elem.scale = Vector2(0.14, 0.14) # Escala del tronco
		sprite_elem.position.y = 15 # Ajuste al piso
	elif "vidas.png" in ruta_txt: # Configuración del corazón extra
		sprite_elem.scale = Vector2(0.15, 0.15) # Más grande para que se vea bien
		sprite_elem.position.y = 10 # Ajuste vertical
	else: # Resto de objetos (roca, cono, moneda, gasolina, turbo)
		sprite_elem.scale = Vector2(0.06, 0.06) # Escala estándar
		sprite_elem.position.y = 15 # Ajuste al piso

	
	if velocidad_npc > 0: # Si es un NPC con movimiento propio
		area.set_meta("velocidad_propia", velocidad_npc) # Guarda su velocidad como metadato

	if es_animado: # Si requiere animación por frames
		sprite_elem.hframes = frames_totales # Divide la imagen en 8 columnas
		sprite_elem.frame = 0 # Empieza en el frame 0
		
		var timer = Timer.new() # Temporizador para cambiar de frame
		timer.wait_time = 0.08 # Cambia cada 0.08 segundos
		timer.autostart = true # Arranca automáticamente
		timer.timeout.connect(func(): # Al cumplirse el tiempo
			if is_instance_valid(sprite_elem): # Comprueba que siga vivo
				sprite_elem.frame = (sprite_elem.frame + 1) % frames_totales # Avanza frame en bucle (0 a 7)
		) # Cierra la señal del timer
		area.add_child(timer) # Vincula el timer al NPC
		
	area.add_child(sprite_elem) # Añade el sprite al área
	
	var col = CollisionShape2D.new() # Colisionador
	var shape = CircleShape2D.new() # Forma circular
	shape.radius = 22.0 # Radio de 22 px
	col.shape = shape # Asigna forma
	area.add_child(col) # Añade colisionador
	
	var y_elegido = carriles[randi() % carriles.size()] # Escoge carril superior o inferior al azar
	area.position = Vector2(1200, y_elegido) # Aparece por el borde derecho
	
	area.body_entered.connect(func(body): # Señal cuando la moto toca el objeto
		if body == self and not cambiando_escena and not estacionando_en_utvm and not nivel_terminado: # Inmune al cruzar la meta
			if es_coleccionable: # Si es objeto bueno
				if "moneda" in ruta_txt: # Moneda
					sfx_moneda.play() # Reproduce sonido
					monedas += 1 # Suma 1 moneda
					get_tree().set_meta("monedas_guardadas", monedas) # Actualiza memoria global
					label_monedas_texto.text = ": " + str(monedas) # Actualiza HUD
				elif "gasolina" in ruta_txt: # Gasolina
					gasolina = min(100.0, gasolina + 35.0) # Suma 35 sin pasar de 100
					barra_gasolina.value = gasolina # Actualiza barra
				elif "turbo" in ruta_txt: # Turbo
					tiene_turbo = true # Habilita turbo
					label_turbo_estado.text = ": ¡LISTO (Presiona X)!" # Avisa en el HUD
				elif "vidas.png" in ruta_txt: # Corazón extra
					corazones_extra += 1 # Guarda 1 comodín
				
				area.queue_free() # Borra el objeto recolectado
				elementos_activos.erase(area) # Lo quita de la lista
			else: # Si chocó con obstáculo o NPC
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
	) # Cierra la señal de colisión
	
	get_parent().add_child(area) # Agrega el elemento a la escena
	elementos_activos.append(area) # Lo registra para el scroll

func ajustar_tamano(): # Calcula la escala exacta para que la moto siempre mida 110 px de ancho
	if sprite and sprite.texture: # Valida que tenga textura cargada
		var ancho_frame = float(sprite.texture.get_width()) / float(sprite.hframes) # Ancho real de un fotograma
		if ancho_frame > 0: # Evita división entre cero
			var escala = ancho_deseado / ancho_frame # Factor de escala necesario
			sprite.scale = Vector2(escala, escala) # Aplica escala uniforme
