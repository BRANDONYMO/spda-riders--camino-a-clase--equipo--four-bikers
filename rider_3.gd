extends CharacterBody2D # Nodo físico 2D controlado por el jugador (la moto)

var carriles = [510, 580] # Coordenadas Y del carril superior (0) e inferior (1) en Nivel 3
var carril_actual = 1 # Índice del carril inicial (abajo, en Y = 580)
var ancho_deseado = 115.0 # Ancho objetivo en píxeles de la moto nueva del Nivel 3

@onready var anim_player = $AnimationPlayer # Referencia al AnimationPlayer (aquí se desactiva para animar por código)
@onready var sprite = $Sprite2D # Referencia al sprite de la moto
@onready var fondo1 = $"../Fondo1" # Primer fondo del parallax
@onready var fondo2 = $"../Fondo2" # Segundo fondo del parallax

# --- FONDOS DE CICLO NOCHE / AMANECER / ATARDECER ---
var tex_amanecer = load("res://images/07_Fondos/nivel3amanecer.png") # Precarga el fondo de amanecer del Nivel 3
var tex_atardecer = load("res://images/07_Fondos/nivel3atardecer.png") # Precarga el fondo de atardecer del Nivel 3

var tiempo_spawn = 0.0 # Acumulador de tiempo para generar el siguiente objeto
var elementos_activos = [] # Lista de obstáculos, NPCs, señales y fachada activos

# Variables para animar la moto nueva de forma fluida
var frame_moto = 0 # Índice del frame actual de la moto (0 a 7)
var timer_moto = 0.0 # Temporizador para avanzar el frame de la moto
var esta_corriendo = false # Indica si la moto está avanzando para animarla
var rects_moto = [] # Lista de recortes Rect2 calculados por escaneo de píxeles

var monedas = 0 # Contador de monedas acumuladas
var gasolina = 100.0 # Combustible actual (0 a 100)
var vidas = 3 # Vidas actuales
var tiene_turbo = false # Indica si tiene turbo listo
var tiempo_turbo = 0.0 # Segundos restantes de turbo activo
var cambiando_escena = false # Candado contra dobles colisiones al cambiar de escena

# --- AUDIO ---
var sfx_moto = AudioStreamPlayer.new() # Sonido del motor en turbo
var sfx_moto_normal = AudioStreamPlayer.new() # Sonido del motor normal
var sfx_moneda = AudioStreamPlayer.new() # Sonido de moneda recolectada

# -------------------------------------------------
# --- VARIABLES DE META Y DISTANCIA ---
# -------------------------------------------------
var distancia_recorrida = 0.0 # Distancia virtual recorrida
var distancia_meta = 28000.0 # Distancia total del Nivel 3
var senal_utvm_creada = false # Evita duplicar el letrero UTVM al 90%
var recta_final_creada = false # Evita duplicar la fachada UTVM y la meta
var nodo_utvm_ref = null # Referencia a la fachada UTVM para frenar el scroll
var ancho_utvm_escalado = 0.0 # Ancho real en pantalla de la fachada escalada
var fondo_detenido = false # Se activa al encuadrar la fachada UTVM
var estacionando_en_utvm = false # Activa el estacionamiento automático al cruzar meta
var nivel_terminado = false # Marca que la moto ya se paró frente a la puerta
# -------------------------------------------------

var label_monedas_texto = Label.new() # Texto de monedas en el HUD
var barra_gasolina = ProgressBar.new() # Barra de gasolina en el HUD
var contenedor_corazones = Control.new() # Contenedor recortable para los corazones
var label_vidas_texto = Label.new() # Texto numérico de vidas
var label_turbo_estado = Label.new() # Texto de estado del turbo
# --- VARIABLES DE PROGRESO A LA META ---
var barra_progreso_meta = ProgressBar.new() # Barra verde de progreso a la UTVM
var label_progreso_meta = Label.new() # Porcentaje de avance hacia la meta
var capa_pausa = CanvasLayer.new() # Capa del menú de pausa

# --- CORAZONES EXTRA (MÁXIMO 2 POR NIVEL) ---
var corazones_generados = 0
var corazones_extra = 0
var capa_corazon = CanvasLayer.new()
var obstaculo_chocado = null

# --- LISTA DE OBSTÁCULOS DEL NIVEL 3 (SIN VACA) ---
var rutas_obstaculos = [ # Los NPCs nuevos se repiten 2 veces para salir con mayor frecuencia
	"res://images/sprites run/automovil run.png", # Automóvil (doble peso)
	"res://images/sprites run/automovil run.png", # Automóvil
	"res://images/sprites run/muchacho en el telefonno run.png", # Peatón en teléfono (doble peso)
	"res://images/sprites run/muchacho en el telefonno run.png", # Peatón en teléfono
	"res://images/sprites run/muchacho run.png", # Muchacho corriendo (doble peso)
	"res://images/sprites run/muchacho run.png", # Muchacho corriendo
	"res://images/sprites run/ebrio run.png", # Persona ebria
	"res://images/sprites run/muchacha en el fon run.png", # Muchacha en teléfono
	"res://images/sprites run/muchacha run.png", # Muchacha corriendo
	"res://images/sprites run/viejito run run.png", # Adulto mayor variante 1
	"res://images/sprites run/viejito run.png", # Adulto mayor variante 2
	"res://images/sprites run/ciclista run.png", # Ciclista
	"res://images/sprites run/trabajador obra run.png", # Trabajador de obra
	"res://images/sprites run/vendedor run.png", # Vendedor
	"res://images/02_Obstaculos_NPCs/maguey1.png", # Maguey estático
	"res://images/06_Senales_UI/tronco_1.png", # Tronco estático
	"res://images/03_Objetos_Interactivos/roca_obstaculo.png", # Roca estática
	"res://images/03_Objetos_Interactivos/cono_trafico.png", # Cono estático
	"res://images/06_Senales_UI/charco_aceite_1.png", # Charco de aceite (genera señal previa)
	"res://images/06_Senales_UI/senal_peligro_1.png", # Señal decorativa en banqueta
	"res://images/06_Senales_UI/stop_1.png" # Señal STOP decorativa en banqueta
]

var rutas_coleccionables = [ # Lista de coleccionables del Nivel 3
	"res://images/03_Objetos_Interactivos/moneda_coleccionable.png", # Moneda
	"res://images/03_Objetos_Interactivos/galon_gasolina.png", # Gasolina
	"res://images/03_Objetos_Interactivos/turbo_icono.png", # Turbo
	"res://images/03_Objetos_Interactivos/vidas.png" # Corazón extra
]

func _ready(): # Inicialización al cargar el Nivel 3
	process_mode = Node.PROCESS_MODE_ALWAYS # Permite escuchar Enter/ESC/P estando pausado
	get_tree().paused = false # Asegura arrancar sin pausa
	get_tree().set_meta("nivel_actual", "res://nivel_3.tscn") # Registra que estamos en Nivel 3
	
	if get_tree().has_meta("vidas_guardadas"): # Recupera vidas si viene de choque
		vidas = get_tree().get_meta("vidas_guardadas")
	if get_tree().has_meta("monedas_guardadas"): # Recupera monedas acumuladas de Nivel 1 y 2
		monedas = get_tree().get_meta("monedas_guardadas")
		
	z_index = 10 # Moto siempre por encima de la pista y obstáculos
	position.x = 200 # Posición horizontal fija durante el trayecto
	position.y = carriles[carril_actual] # Posición en el carril inicial
	
	if anim_player: # Si el nodo AnimationPlayer existe en la escena
		anim_player.stop() # Detiene cualquier animación heredada
		anim_player.active = false # Lo desactiva porque aquí usamos recorte manual
		
	sprite.texture = load("res://images/sprites run/motociclista npc run.png") # Carga hoja de la moto nueva
	sprite.hframes = 1 # Sin división automática horizontal
	sprite.vframes = 1 # Sin división vertical
	sprite.region_enabled = true # Activa el modo región para recortar cada frame exacto
	
	preparar_frames_moto() # Escanea los píxeles de la imagen para calcular los 8 Rect2
	actualizar_recorte_moto() # Dibuja el frame inicial (frame 0)
	crear_hud_completo() # Crea el HUD superior
	crear_menu_pausa() # Crea el menú de pausa
	crear_menu_corazon() # Crea la ventana de corazón extra
	configurar_audio() # Configura los sonidos

func _input(event): # Detecta pulsaciones puntuales de teclado
	if nivel_terminado or cambiando_escena or capa_corazon.visible: # Ignora pausa si ya terminó, cambia de escena o pregunta por corazón
		return
	if event is InputEventKey and event.pressed and not event.echo: # Pulsación única sin repetición
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE or event.keycode == KEY_P: # Si pulsa Enter, ESC o P
			alternar_pausa() # Pausa o reanuda

func alternar_pausa(): # Cambia entre pausado y activo
	var pausado = not get_tree().paused # Invierte el estado actual
	get_tree().paused = pausado # Pausa o despausa el árbol de escenas
	capa_pausa.visible = pausado # Muestra u oculta el menú de pausa
	if pausado: # Si entró en pausa
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE) # Muestra el cursor
		if sfx_moto.playing: # Apaga sonido turbo
			sfx_moto.stop()
		if sfx_moto_normal.playing: # Apaga sonido normal
			sfx_moto_normal.stop()

func crear_menu_pausa(): # Construye el menú de pausa por código
	capa_pausa.layer = 100 # Capa superior a todo el HUD
	capa_pausa.process_mode = Node.PROCESS_MODE_ALWAYS # Sus botones responden en pausa
	capa_pausa.visible = false # Comienza oculto
	add_child(capa_pausa) # Lo añade al nodo
	
	var fondo_pausa = ColorRect.new() # Fondo oscuro semitransparente
	fondo_pausa.color = Color(0, 0, 0, 0.72) # Negro al 72%
	fondo_pausa.size = Vector2(1152, 648) # Cubre toda la ventana
	capa_pausa.add_child(fondo_pausa) # Lo añade a la capa
	
	var titulo_pausa = Label.new() # Título "PAUSA"
	titulo_pausa.text = "PAUSA" # Texto visible
	titulo_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER # Centrado horizontal
	titulo_pausa.size = Vector2(1152, 70) # Ancho completo
	titulo_pausa.position = Vector2(0, 175) # Posición superior
	titulo_pausa.add_theme_font_size_override("font_size", 52) # Tamaño 52 px
	titulo_pausa.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Color dorado
	capa_pausa.add_child(titulo_pausa) # Lo añade a la capa
	
	var btn_continuar = Button.new() # Botón Continuar
	btn_continuar.text = "Continuar" # Texto
	btn_continuar.size = Vector2(260, 52) # Dimensiones
	btn_continuar.position = Vector2(446, 285) # Centrado
	btn_continuar.add_theme_font_size_override("font_size", 22) # Letra 22 px
	btn_continuar.pressed.connect(func(): alternar_pausa()) # Reanuda el juego al dar clic
	capa_pausa.add_child(btn_continuar) # Añade botón
	
	var btn_menu = Button.new() # Botón Regresar al menú
	btn_menu.text = "Regresar al menú" # Texto
	btn_menu.size = Vector2(260, 52) # Dimensiones
	btn_menu.position = Vector2(446, 355) # Debajo de Continuar
	btn_menu.add_theme_font_size_override("font_size", 22) # Letra 22 px
	btn_menu.pressed.connect(func(): # Acción al dar clic
		get_tree().paused = false # Quita pausa antes de salir
		get_tree().set_meta("vidas_guardadas", 3) # Reinicia vidas
		get_tree().set_meta("monedas_guardadas", 0) # Reinicia monedas
		get_tree().change_scene_to_file("res://menu_principal.tscn") # Regresa al menú principal
	) # Cierra la conexión
	capa_pausa.add_child(btn_menu) # Añade botón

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
	get_tree().set_meta("nivel_actual", "res://nivel_3.tscn")
	if vidas > 0:
		get_tree().call_deferred("change_scene_to_file", "res://choque.tscn")
	else:
		get_tree().set_meta("vidas_guardadas", 3)
		get_tree().set_meta("monedas_guardadas", 0)
		get_tree().call_deferred("change_scene_to_file", "res://game_over.tscn")

func configurar_audio(): # Configura los 3 sonidos del nivel
	sfx_moto.stream = load("res://audio/motocontinuo.mp3") # Audio motor con turbo
	sfx_moto.volume_db = -6.0 # Volumen -6 dB
	add_child(sfx_moto) # Añade reproductor
	
	sfx_moto_normal.stream = load("res://audio/motonormal.mp3") # Audio motor normal
	sfx_moto_normal.volume_db = -8.0 # Volumen -8 dB
	add_child(sfx_moto_normal) # Añade reproductor
	
	sfx_moneda.stream = load("res://audio/monedarecolectada.mp3") # Audio moneda
	add_child(sfx_moneda) # Añade reproductor

func actualizar_corazones_hud(): # Actualiza el recorte visual de corazones y el texto de vidas
	var vidas_visibles = clampi(vidas, 0, 3) # Mantiene vidas visibles entre 0 y 3
	contenedor_corazones.size.x = (42.0 / 3.0) * float(vidas_visibles) # 14 px por cada corazón
	label_vidas_texto.text = ": " + str(vidas) # Actualiza el texto numérico

func preparar_frames_moto(): # Escanea la imagen de la moto para centrar los 8 frames sin temblor
	if not sprite or not sprite.texture: # Valida que la textura exista
		return
	var img = sprite.texture.get_image() # Obtiene los datos de píxeles de la textura
	var tex_w = img.get_width() # Ancho total en píxeles
	var tex_h = img.get_height() # Alto total en píxeles
	
	var inicios = [] # Coordenadas X donde inicia cada moto
	var finales = [] # Coordenadas X donde termina cada moto
	var dentro = false # Bandera de si el escáner está sobre píxeles visibles
	
	for x in range(tex_w): # Recorre cada columna de izquierda a derecha
		var tiene_pixel = false # Supone columna vacía
		for y in range(0, tex_h, 2): # Revisa verticalmente de 2 en 2 píxeles
			if img.get_pixel(x, y).a > 0.1: # Si el píxel no es transparente (alpha > 0.1)
				tiene_pixel = true # Hay dibujo en esta columna
				break # Deja de revisar esta columna
		if tiene_pixel and not dentro: # Acaba de entrar a un nuevo sprite
			dentro = true # Marca que está dentro
			inicios.append(x) # Registra el borde izquierdo
		elif not tiene_pixel and dentro: # Acaba de salir a zona transparente
			dentro = false # Marca que salió
			finales.append(x) # Registra el borde derecho
	if dentro: # Si el último sprite tocaba el borde derecho de la imagen
		finales.append(tex_w) # Cierra su borde final
		
	rects_moto.clear() # Limpia recortes anteriores
	if inicios.size() == 8: # Si encontró exactamente las 8 motos separadas
		var ancho_fijo = 0.0 # Acumulador para el ancho promedio
		for i in range(8): # Suma el ancho de cada moto detectada
			ancho_fijo += float(finales[i] - inicios[i])
		ancho_fijo /= 8.0 # Calcula un ancho fijo único para evitar cambios de tamaño
		
		for i in range(8): # Genera los 8 rectángulos centrados
			var centro = float(inicios[i] + finales[i]) / 2.0 # Centro horizontal del frame i
			var rx = clampf(centro - (ancho_fijo / 2.0), 0.0, float(tex_w) - ancho_fijo) # Posición X segura dentro de la textura
			rects_moto.append(Rect2(rx, 0, ancho_fijo, tex_h)) # Guarda el recorte
	else: # Respaldo si las motos vinieran pegadas sin separación transparente
		var celda = float(tex_w) / 8.0 # Divide el ancho en 8 partes iguales
		for i in range(8): # Crea 8 recortes uniformes
			rects_moto.append(Rect2(i * celda + 2.0, 0, celda - 4.0, tex_h)) # Recorta 2 px por lado para evitar bordes vecinos

func actualizar_recorte_moto(): # Aplica el Rect2 del frame actual y ajusta la escala a 115 px
	if not sprite or not sprite.texture or rects_moto.is_empty(): # Valida datos disponibles
		return
	var rect_actual = rects_moto[frame_moto % rects_moto.size()] # Obtiene el rectángulo del frame actual
	sprite.region_rect = rect_actual # Asigna la región visible al Sprite2D
	
	if rect_actual.size.x > 0: # Evita división entre cero
		var escala = ancho_deseado / rect_actual.size.x # Calcula escala para lograr 115 px de ancho
		sprite.scale = Vector2(escala, escala) # Aplica escala uniforme

func crear_hud_completo(): # Construye toda la barra superior del HUD
	var canvas_layer = CanvasLayer.new() # Capa fija de interfaz
	add_child(canvas_layer) # La agrega al jugador
	
	var icon_moneda = TextureRect.new() # Ícono de moneda
	icon_moneda.texture = load("res://images/03_Objetos_Interactivos/moneda_coleccionable.png") # Carga textura
	icon_moneda.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_moneda.size = Vector2(25, 25) # Tamaño 25x25
	icon_moneda.position = Vector2(20, 15) # Posición izquierda
	canvas_layer.add_child(icon_moneda) # Lo añade al HUD
	
	label_monedas_texto.text = ": " + str(monedas) # Texto inicial de monedas
	label_monedas_texto.position = Vector2(50, 18) # Junto al ícono
	label_monedas_texto.add_theme_font_size_override("font_size", 18) # Fuente 18 px
	canvas_layer.add_child(label_monedas_texto) # Lo añade al HUD
	
	var icon_gas = TextureRect.new() # Ícono de gasolina
	icon_gas.texture = load("res://images/03_Objetos_Interactivos/galon_gasolina.png") # Carga textura
	icon_gas.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_gas.size = Vector2(25, 25) # Tamaño 25x25
	icon_gas.position = Vector2(150, 15) # Posición en el HUD
	canvas_layer.add_child(icon_gas) # Lo añade al HUD
	
	barra_gasolina.min_value = 0 # Mínimo 0
	barra_gasolina.max_value = 100 # Máximo 100
	barra_gasolina.value = 100 # Inicia llena
	barra_gasolina.size = Vector2(120, 18) # Tamaño de barra
	barra_gasolina.position = Vector2(180, 18) # Junto al galón
	canvas_layer.add_child(barra_gasolina) # La añade al HUD
	
	contenedor_corazones.clip_contents = true # Recorta corazones según su ancho
	contenedor_corazones.position = Vector2(330, 17) # Posición en HUD
	contenedor_corazones.size = Vector2(42, 20) # Ancho para 3 corazones
	canvas_layer.add_child(contenedor_corazones) # Lo añade al HUD
	
	var icon_vida = TextureRect.new() # Tira de 3 corazones
	icon_vida.texture = load("res://images/06_Senales_UI/vidas_corazones_1.png") # Carga textura
	icon_vida.expand_mode = TextureRect.EXPAND_IGNORE_SIZE # Tamaño fijo para recorte
	icon_vida.size = Vector2(42, 20) # 42x20 px
	icon_vida.position = Vector2.ZERO # Origen en (0,0) del contenedor
	contenedor_corazones.add_child(icon_vida) # Lo mete al contenedor
	
	label_vidas_texto.position = Vector2(378, 18) # Posición del número de vidas
	label_vidas_texto.add_theme_font_size_override("font_size", 18) # Fuente 18 px
	canvas_layer.add_child(label_vidas_texto) # Lo añade al HUD
	actualizar_corazones_hud() # Sincroniza corazones con las vidas actuales
	
	var icon_turbo = TextureRect.new() # Ícono de turbo
	icon_turbo.texture = load("res://images/03_Objetos_Interactivos/turbo_icono.png") # Carga textura
	icon_turbo.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_turbo.size = Vector2(25, 25) # Tamaño 25x25
	icon_turbo.position = Vector2(450, 15) # Posición en HUD
	canvas_layer.add_child(icon_turbo) # Lo añade al HUD
	
	label_turbo_estado.text = ": SIN TURBO" # Estado inicial del turbo
	label_turbo_estado.position = Vector2(480, 18) # Junto al ícono
	label_turbo_estado.add_theme_font_size_override("font_size", 16) # Fuente 16 px
	canvas_layer.add_child(label_turbo_estado) # Lo añade al HUD
	
	# --- INDICADOR DE NIVEL ACTUAL ---
	var label_nivel = Label.new() # Etiqueta del nivel actual
	label_nivel.text = "NIVEL 3" # Muestra Nivel 3
	label_nivel.position = Vector2(640, 16) # Posición en el HUD
	label_nivel.add_theme_font_size_override("font_size", 20) # Fuente 20 px
	label_nivel.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Color dorado
	canvas_layer.add_child(label_nivel) # Lo añade al HUD

	# --- BOTÓN VISIBLE DE PAUSA ---
	var btn_pausa_hud = Button.new() # Botón visible para pausar
	btn_pausa_hud.text = "⏸ Pausa (Enter)" # Texto con atajo
	btn_pausa_hud.size = Vector2(138, 32) # Dimensiones
	btn_pausa_hud.position = Vector2(732, 12) # Posición en el HUD
	btn_pausa_hud.focus_mode = Control.FOCUS_NONE # Evita activación accidental por foco
	btn_pausa_hud.pressed.connect(func(): alternar_pausa()) # Abre/cierra pausa
	canvas_layer.add_child(btn_pausa_hud) # Lo añade al HUD
	
	# --- PROGRESO DEL NIVEL (ESQUINA SUPERIOR DERECHA) ---
	var panel_meta = ColorRect.new() # Panel oscuro para la meta
	panel_meta.color = Color(0, 0, 0, 0.65) # Negro al 65%
	panel_meta.size = Vector2(250, 52) # Tamaño del panel
	panel_meta.position = Vector2(882, 8) # Esquina superior derecha
	canvas_layer.add_child(panel_meta) # Lo añade al HUD
	
	label_progreso_meta.text = "META (UTVM): 0%" # Texto inicial
	label_progreso_meta.position = Vector2(895, 12) # Dentro del panel
	label_progreso_meta.add_theme_font_size_override("font_size", 14) # Fuente 14 px
	canvas_layer.add_child(label_progreso_meta) # Lo añade al HUD
	
	barra_progreso_meta.min_value = 0 # Mínimo 0%
	barra_progreso_meta.max_value = 100 # Máximo 100%
	barra_progreso_meta.value = 0 # Inicia vacía
	barra_progreso_meta.show_percentage = false # Oculta porcentaje por defecto
	barra_progreso_meta.size = Vector2(225, 16) # Tamaño de la barra
	barra_progreso_meta.position = Vector2(895, 36) # Debajo del texto
	
	var estilo_fondo_meta = StyleBoxFlat.new() # Estilo de fondo vacío
	estilo_fondo_meta.bg_color = Color(0.2, 0.2, 0.2, 1.0) # Gris oscuro
	estilo_fondo_meta.set_corner_radius_all(4) # Esquinas redondeadas
	
	var estilo_lleno_meta = StyleBoxFlat.new() # Estilo de relleno verde
	estilo_lleno_meta.bg_color = Color(0.18, 0.85, 0.35, 1.0) # Verde brillante
	estilo_lleno_meta.set_corner_radius_all(4) # Esquinas redondeadas
	
	barra_progreso_meta.add_theme_stylebox_override("background", estilo_fondo_meta) # Aplica fondo
	barra_progreso_meta.add_theme_stylebox_override("fill", estilo_lleno_meta) # Aplica relleno
	canvas_layer.add_child(barra_progreso_meta) # Añade barra al HUD
	
	var icon_bandera = TextureRect.new() # Mini bandera de meta
	icon_bandera.texture = load("res://images/06_Senales_UI/meta_1.png") # Carga textura
	icon_bandera.expand_mode = TextureRect.EXPAND_FIT_WIDTH # Ajusta al ancho
	icon_bandera.size = Vector2(22, 22) # Tamaño 22x22
	icon_bandera.position = Vector2(1098, 10) # Derecha del panel
	canvas_layer.add_child(icon_bandera) # Lo añade al HUD

func _process(delta): # Bucle principal de cada fotograma
	if get_tree().paused or cambiando_escena: # Si está pausado o cambiando de escena, no actualiza nada
		return

	# Si ya terminó y quedó estacionado frente a la puerta UTVM
	if nivel_terminado: # Estado final detenido
		if sfx_moto.playing: # Apaga sonido turbo
			sfx_moto.stop()
		if sfx_moto_normal.playing: # Apaga sonido normal
			sfx_moto_normal.stop()
		frame_moto = 0 # Deja la moto en el primer frame (quieta)
		actualizar_recorte_moto() # Mantiene recorte y escala correctos
		return # Termina el frame
		
	# Si ya cruzó la bandera de meta, avanza suave hasta pararse justo frente a la puerta UTVM
	if estacionando_en_utvm: # Cinemática automática de llegada
		var destino_puerta_x = 850.0 # Coordenada X frente a la puerta
		position.y = move_toward(position.y, carriles[0], 260.0 * delta) # Sube suave al carril superior (510)
		if position.x < destino_puerta_x: # Si aún no llega a la puerta
			position.x = min(position.x + 380.0 * delta, destino_puerta_x) # Avanza suave sin pasarse
			timer_moto += delta # Acumula tiempo de animación
			if timer_moto >= 0.07: # Cambia frame cada 0.07 segundos
				timer_moto = 0.0 # Reinicia reloj
				frame_moto = (frame_moto + 1) % 8 # Siguiente frame (0 a 7)
				actualizar_recorte_moto() # Actualiza imagen
		else: # Ya llegó a la puerta
			nivel_terminado = true # Marca nivel completado
			if sfx_moto.playing: # Apaga sonido turbo
				sfx_moto.stop()
			if sfx_moto_normal.playing: # Apaga sonido normal
				sfx_moto_normal.stop()
			frame_moto = 0 # Frame de reposo
			actualizar_recorte_moto() # Aplica recorte
			finalizar_nivel_utvm() # Espera 2.2s y manda a pantalla de victoria
		return # Bloquea controles manuales
		
	var velocidad_base = 820 # Nivel 3 es más rápido (820 px/s vs 650 en Nivel 1 y 2)
	
	if tiene_turbo and Input.is_key_pressed(KEY_X): # Activa turbo solo con la tecla X
		tiempo_turbo = 3.0 # Dura 3 segundos
		tiene_turbo = false # Consume el turbo
		label_turbo_estado.text = ": ¡TURBO ACTIVO!" # Actualiza HUD
		
	if tiempo_turbo > 0: # Si el turbo está activo
		tiempo_turbo -= delta # Descuenta tiempo
		velocidad_base = 1300 # Velocidad máxima con turbo en Nivel 3
		if tiempo_turbo <= 0: # Al terminar el turbo
			label_turbo_estado.text = ": SIN TURBO" # Restaura etiqueta

	var velocidad = 0 # Velocidad efectiva del frame
	
	if Input.is_action_pressed("ui_right"): # Flecha derecha: acelerar
		velocidad = velocidad_base # Aplica velocidad normal o turbo
		esta_corriendo = true # Activa animación manual de la moto
			
		gasolina -= delta * 1.3 # Gasta gasolina 30% más rápido que en Nivel 1 y 2
		if gasolina <= 0: # Si se queda sin combustible
			cambiando_escena = true # Evita dobles disparos
			get_tree().set_meta("vidas_guardadas", 3) # Restaura vidas
			get_tree().set_meta("monedas_guardadas", 0) # Reinicia monedas
			get_tree().set_meta("nivel_actual", "res://nivel_3.tscn") # Guarda que perdió en Nivel 3
			get_tree().call_deferred("change_scene_to_file", "res://game_over.tscn") # Va a Game Over sin error
		barra_gasolina.value = gasolina # Actualiza barra en el HUD
		
	# Flecha izquierda - Frena completamente
	elif Input.is_action_pressed("ui_left"): # Flecha izquierda: freno total
		velocidad = 0 # Velocidad en 0
		esta_corriendo = false # Detiene animación de la moto
	else: # Sin teclas horizontales
		velocidad = 0 # Detenida
		esta_corriendo = false # Sin animación

	# Audio del motor: solo suena mientras la moto acelera
	if velocidad > 0 and tiempo_turbo > 0: # Si acelera con turbo
		if not sfx_moto.playing:
			sfx_moto.play()
	else:
		if sfx_moto.playing:
			sfx_moto.stop()

	if velocidad > 0 and tiempo_turbo <= 0: # Si avanza sin turbo
		if not sfx_moto_normal.playing: # Prende sonido normal
			sfx_moto_normal.play()
	else: # Si frena o tiene turbo
		if sfx_moto_normal.playing: # Apaga sonido normal
			sfx_moto_normal.stop()

	if esta_corriendo: # Anima manualmente los 8 frames de la moto nueva
		timer_moto += delta # Acumula tiempo
		if timer_moto >= 0.07: # Cada 0.07 segundos cambia de frame
			timer_moto = 0.0 # Reinicia reloj
			frame_moto = (frame_moto + 1) % 8 # Avanza del 0 al 7 en bucle
			actualizar_recorte_moto() # Aplica el nuevo recorte
	else: # Si está frenada
		frame_moto = 0 # Regresa al frame 0
		actualizar_recorte_moto() # Aplica el frame de reposo

	if not fondo_detenido: # Mientras la fachada UTVM no haya llenado la pantalla
		if velocidad > 0 and fondo1 and fondo2: # Si avanza y los fondos existen
			fondo1.position.x -= velocidad * delta # Mueve fondo 1 a la izquierda
			fondo2.position.x -= velocidad * delta # Mueve fondo 2 a la izquierda
			
			var porcentaje_actual = (distancia_recorrida / distancia_meta) * 100.0 # Porcentaje recorrido
			
			if fondo1.position.x <= -1152: # Recicla fondo 1 al salir por la izquierda
				fondo1.position.x = fondo2.position.x + 1152 # Lo pega detrás de fondo 2
				if porcentaje_actual >= 50.0: # Desde 50% cambia a atardecer
					fondo1.texture = tex_atardecer
				elif porcentaje_actual >= 20.0: # Desde 20% cambia a amanecer
					fondo1.texture = tex_amanecer
					
			if fondo2.position.x <= -1152: # Recicla fondo 2 al salir por la izquierda
				fondo2.position.x = fondo1.position.x + 1152 # Lo pega detrás de fondo 1
				if porcentaje_actual >= 50.0: # Desde 50% cambia a atardecer
					fondo2.texture = tex_atardecer
				elif porcentaje_actual >= 20.0: # Desde 20% cambia a amanecer
					fondo2.texture = tex_amanecer

			distancia_recorrida += velocidad * delta # Suma avance de este frame
			
			var porcentaje_meta = clampf((distancia_recorrida / distancia_meta) * 100.0, 0.0, 100.0) # Porcentaje entre 0 y 100
			barra_progreso_meta.value = porcentaje_meta # Actualiza barra verde
			label_progreso_meta.text = "META (UTVM): " + str(int(porcentaje_meta)) + "%" # Actualiza porcentaje escrito
			
			if distancia_recorrida >= (distancia_meta * 0.90) and not senal_utvm_creada: # Al 90% saca letrero UTVM
				crear_senal_utvm() # Crea el letrero
				senal_utvm_creada = true # Evita duplicarlo
				
			if distancia_recorrida >= (distancia_meta - 1152.0) and not recta_final_creada: # A una pantalla de la meta
				generar_recta_final_utvm() # Crea fachada UTVM y bandera
				recta_final_creada = true # Detiene generación de obstáculos

		# --- EXPLICACIÓN PARA EL PROFESOR: MOVIMIENTO INDEPENDIENTE ---
		for elem in elementos_activos: # Desplaza todos los objetos activos
			if is_instance_valid(elem): # Verifica que el nodo exista
				var velocidad_movimiento = velocidad # Velocidad base (igual a la moto)
				if elem.has_meta("velocidad_propia"): # Si es auto o peatón/NPC con movimiento propio
					velocidad_movimiento -= elem.get_meta("velocidad_propia") # Resta su velocidad para que avance en el mismo sentido que la moto
				elem.position.x -= velocidad_movimiento * delta # Aplica el movimiento
				if not elem.has_meta("es_fachada_utvm") and elem.position.x < -150: # Si salió por la izquierda y no es fachada
					elem.queue_free() # Libera memoria
					elementos_activos.erase(elem) # Quita de la lista

		if is_instance_valid(nodo_utvm_ref): # Si la fachada UTVM ya está en pantalla
			var limite_x = 1152.0 - ancho_utvm_escalado # Tope donde el borde derecho empata exacto
			if nodo_utvm_ref.position.x <= limite_x: # Si ya llegó al tope
				var exceso = limite_x - nodo_utvm_ref.position.x # Calcula píxeles excedidos
				for elem in elementos_activos: # Corrige todos los objetos
					if is_instance_valid(elem):
						elem.position.x += exceso # Encuadra sin cortes negros
				fondo_detenido = true # Detiene el scroll del mundo
	else: # Cuando el fondo ya se detuvo
		position.x += velocidad * delta # La moto avanza físicamente hacia la meta

	if velocidad > 0 and not recta_final_creada: # Genera obstáculos antes de la recta final
		tiempo_spawn += delta # Acumula tiempo
		if tiempo_spawn >= 0.85: # Espaciado equilibrado para que no se amontonen los obstáculos
			tiempo_spawn = 0.0 # Reinicia reloj
			crear_elemento_aleatorio() # Crea nuevo elemento

	if Input.is_action_just_pressed("ui_up"): # Flecha arriba: carril superior
		carril_actual = 0 # Índice 0
		position.y = carriles[carril_actual] # Mueve a Y = 510
		actualizar_recorte_moto() # Mantiene escala correcta
		
	elif Input.is_action_just_pressed("ui_down"): # Flecha abajo: carril inferior
		carril_actual = 1 # Índice 1
		position.y = carriles[carril_actual] # Mueve a Y = 580
		actualizar_recorte_moto() # Mantiene escala correcta

func crear_senal_utvm(): # Crea el letrero decorativo UTVM al 90%
	var sprite_senal = Sprite2D.new() # Sprite del letrero
	sprite_senal.texture = load("res://images/06_Senales_UI/utvm_1.png") # Carga textura
	sprite_senal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Pixel art nítido
	sprite_senal.scale = Vector2(0.24, 0.24) # Escala
	sprite_senal.z_index = 3 # Capa intermedia
	sprite_senal.position = Vector2(1220.0, 455.0) # Aparece por la derecha en la banqueta
	get_parent().add_child(sprite_senal) # Añade al nivel
	elementos_activos.append(sprite_senal) # Registra para el scroll

func generar_recta_final_utvm(): # Crea la fachada final utvm3.png y el arco de meta
	var tex_utvm = load("res://images/07_Fondos/utvm3.png") # Carga fachada del Nivel 3
	var escala_y = 648.0 / float(tex_utvm.get_height()) # Escala exacta a 648 px de alto
	ancho_utvm_escalado = float(tex_utvm.get_width()) * escala_y # Ancho resultante en pantalla
	
	var x_inicio_utvm = max(fondo1.position.x, fondo2.position.x) + 1152.0 # Empata al borde derecho del último fondo
	
	var nodo_utvm = Node2D.new() # Contenedor de fachada
	nodo_utvm.z_index = 1 # Delante de Fondo1/Fondo2
	nodo_utvm.position = Vector2(x_inicio_utvm, 5.0) # Ajuste vertical de 5 px para empatar pista
	nodo_utvm.set_meta("es_fachada_utvm", true) # Protege contra borrado automático
	
	var sprite_utvm = Sprite2D.new() # Sprite de fachada
	sprite_utvm.texture = tex_utvm # Asigna textura
	sprite_utvm.centered = false # Origen esquina superior izquierda
	sprite_utvm.scale = Vector2(escala_y, escala_y) # Escala uniforme
	nodo_utvm.add_child(sprite_utvm) # Añade al contenedor
	
	get_parent().add_child(nodo_utvm) # Añade al nivel
	elementos_activos.append(nodo_utvm) # Agrega al scroll
	nodo_utvm_ref = nodo_utvm # Guarda referencia
	
	var area = Area2D.new() # Área detectora de meta
	area.z_index = 5 # Detrás de la moto, delante de fachada
	var sprite_elem = Sprite2D.new() # Sprite de bandera
	sprite_elem.texture = load("res://images/06_Senales_UI/meta_1.png") # Carga textura
	sprite_elem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Pixel art nítido
	sprite_elem.scale = Vector2(0.75, 0.75) # Tamaño de bandera
	
	var col = CollisionShape2D.new() # Colisionador
	var shape = RectangleShape2D.new() # Rectángulo vertical
	shape.size = Vector2(50, 320) # Cubre ambos carriles
	
	var pos_x_meta = x_inicio_utvm + (ancho_utvm_escalado * 0.56) # Colocada al 56% de la fachada
	area.position = Vector2(pos_x_meta, 535.0) # Altura centrada en pista
	
	area.add_child(sprite_elem) # Añade imagen
	col.shape = shape # Asigna forma
	area.add_child(col) # Añade colisionador
	
	area.body_entered.connect(func(body): # Señal al cruzar la bandera
		if body == self: # Verifica que sea el jugador
			if not estacionando_en_utvm and not nivel_terminado: # Evita doble disparo
				estacionando_en_utvm = true # Activa estacionado
				barra_progreso_meta.value = 100.0 # Barra al 100%
				label_progreso_meta.text = "META (UTVM): 100%" # Texto al 100%
				print("¡NIVEL 3 COMPLETADO!") # Registro en consola
	) # Cierra la conexión
	
	get_parent().add_child(area) # Añade meta al nivel
	elementos_activos.append(area) # Registra en scroll

func finalizar_nivel_utvm(): # Espera breve frente a la puerta antes de ir a la victoria final
	await get_tree().create_timer(2.2).timeout # Espera 2.2 segundos
	get_tree().set_meta("vidas_guardadas", 3) # Restaura vidas
	get_tree().call_deferred("change_scene_to_file", "res://nivel_completado.tscn") # Cambia a pantalla de trofeo

func crear_elemento_aleatorio(): # Genera obstáculos, NPCs con escala automática, señales o coleccionables
	var area = Area2D.new() # Contenedor del elemento
	area.z_index = 4 # Capa de pista
	var es_coleccionable = randi() % 3 == 0 # Solo 1 de cada 3 objetos es coleccionable (mayor dificultad)
	
	var ruta_txt = "" # Ruta de imagen elegida
	if es_coleccionable: # Si toca coleccionable
		ruta_txt = rutas_coleccionables[randi() % rutas_coleccionables.size()] # Elige uno al azar
		if "vidas.png" in ruta_txt:
			if corazones_generados >= 2:
				ruta_txt = "res://images/03_Objetos_Interactivos/moneda_coleccionable.png"
			else:
				corazones_generados += 1
	else: # Si toca obstáculo, NPC o señal
		ruta_txt = rutas_obstaculos[randi() % rutas_obstaculos.size()] # Elige uno al azar
		
	var sprite_elem = Sprite2D.new() # Sprite del objeto
	sprite_elem.texture = load(ruta_txt) # Carga textura
	
	var es_animado = false # Bandera de spritesheet animado
	var frames_totales = 8 # Por defecto 8 frames horizontales
	var velocidad_npc = 0 # Velocidad propia (0 = estático)
	var es_letrero_banqueta = false # Bandera para señales decorativas sin colisión
	var ancho_objetivo_npc = 0.0 # Ancho exacto deseado en píxeles reales
	var radio_colision = 24.0 # Radio estándar del círculo de colisión
	
	if "automovil run" in ruta_txt: # Configuración del automóvil
		es_animado = true # Animado
		frames_totales = 6 # Su hoja tiene 6 frames
		ancho_objetivo_npc = 135.0 # Un poco más chico para que no invada el otro carril
		sprite_elem.position.y = 5 # Ajuste verticals
		velocidad_npc = 320 # Vehículo más rápido del juegos
		radio_colision = 24.0 # Hitbox ajustada a su carrilll

	elif "ciclista run" in ruta_txt: # Configuración del ciclista
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 92.0 # 92 px de ancho
		sprite_elem.position.y = 6 # Ajuste vertical
		velocidad_npc = 220 # Velocidad rápida
	elif "muchacho en el telefonno run" in ruta_txt: # Peatón distraído con celular
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 68.0 # Escala de persona real
		sprite_elem.position.y = 4 # Ajuste vertical
		velocidad_npc = 130 # Velocidad de caminata
	elif "muchacho run" in ruta_txt: # Muchacho corriendo
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 68.0 # Escala de persona
		sprite_elem.position.y = 4 # Ajuste vertical
		velocidad_npc = 160 # Velocidad trotando
	elif "trabajador obra run" in ruta_txt: # Trabajador de obra
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 68.0 # Escala de persona
		sprite_elem.position.y = 4 # Ajuste vertical
		velocidad_npc = 150 # Velocidad media-alta
	elif "vendedor run" in ruta_txt: # Vendedor ambulante
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 68.0 # Escala de persona
		sprite_elem.position.y = 4 # Ajuste vertical
		velocidad_npc = 120 # Velocidad media
	elif "ebrio run" in ruta_txt: # Persona ebria
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 68.0 # Escala de persona
		sprite_elem.position.y = 4 # Ajuste vertical
		velocidad_npc = 90 # Velocidad lenta
	elif "muchacha" in ruta_txt: # Cualquiera de las 2 variantes de muchacha
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 68.0 # Escala de persona
		sprite_elem.position.y = 4 # Ajuste vertical
		velocidad_npc = 140 # Velocidad media
	elif "viejito" in ruta_txt: # Cualquiera de las 2 variantes de adulto mayor
		es_animado = true # Animado
		frames_totales = 8 # 8 frames
		ancho_objetivo_npc = 66.0 # Escala de persona
		sprite_elem.position.y = 6 # Ajuste vertical
		velocidad_npc = 70 # El NPC más lento
	elif "maguey" in ruta_txt: # Maguey estático
		sprite_elem.scale = Vector2(0.06, 0.06) # Escala fija
		sprite_elem.position.y = 15 # Al piso
	elif "tronco" in ruta_txt: # Tronco estático
		sprite_elem.scale = Vector2(0.14, 0.14) # Escala fija
		sprite_elem.position.y = 15 # Al piso
	elif "charco_aceite" in ruta_txt: # Charco de aceite en pista
		sprite_elem.scale = Vector2(0.12, 0.12) # Escala fija
		sprite_elem.position.y = 20 # Pegado al asfalto
	elif "senal_peligro" in ruta_txt or "stop_1" in ruta_txt: # Señales decorativas
		sprite_elem.scale = Vector2(0.11, 0.11) # Escala de letrero
		sprite_elem.position.y = 0 # Sin desplazamiento extra
		es_letrero_banqueta = true # Marca para ponerlo en banqueta sin colisión
	elif "vidas.png" in ruta_txt: # Configuración del corazón extra
		sprite_elem.scale = Vector2(0.15, 0.15) # Más grande para que se vea bien
		sprite_elem.position.y = 10 # Ajuste vertical
	else: # Objetos restantes (roca, cono, moneda, gasolina, turbo)
		sprite_elem.scale = Vector2(0.06, 0.06) # Escala estándar
		sprite_elem.position.y = 15 # Al piso

	
	if velocidad_npc > 0: # Si el NPC tiene movimiento propio
		area.set_meta("velocidad_propia", velocidad_npc) # Lo guarda en metadatos

	if es_animado and sprite_elem.texture: # Configura animación y escala real para NPCs
		sprite_elem.hframes = frames_totales # Divide hoja en 6 u 8 frames
		sprite_elem.frame = 0 # Empieza en frame 0
		
		var ancho_un_frame = float(sprite_elem.texture.get_width()) / float(frames_totales) # Ancho real de un frame
		if ancho_un_frame > 0 and ancho_objetivo_npc > 0: # Evita división entre cero
			var esc_npc = ancho_objetivo_npc / ancho_un_frame # Escala exacta para lograr los píxeles objetivo
			sprite_elem.scale = Vector2(esc_npc, esc_npc) # Aplica escala uniforme
		
		var timer = Timer.new() # Temporizador propio del NPC
		timer.wait_time = 0.08 # Cambia frame cada 0.08 s
		timer.autostart = true # Arranca solo
		timer.timeout.connect(func(): # Al dispararse el timer
			if is_instance_valid(sprite_elem): # Comprueba que exista
				sprite_elem.frame = (sprite_elem.frame + 1) % frames_totales # Cicla los frames
		) # Cierra la conexión
		area.add_child(timer) # Vincula el timer al NPC
		
	area.add_child(sprite_elem) # Añade el sprite al área
	
	var y_elegido = carriles[randi() % carriles.size()] # Escoge carril superior o inferior al azar
	
	if es_letrero_banqueta: # Si es señal decorativa de banqueta
		y_elegido = 478 # Lo sube a la banqueta y omite crear colisionador
	else: # Para obstáculos, NPCs y coleccionables en pista
		var col = CollisionShape2D.new() # Crea colisionador
		var shape = CircleShape2D.new() # Forma circular
		shape.radius = radio_colision # Radio 24 (o 40 si es auto)
		col.shape = shape # Asigna forma
		area.add_child(col) # Añade colisionador
		
		area.body_entered.connect(func(body): # Señal de choque con la moto
			if body == self and not cambiando_escena and not estacionando_en_utvm and not nivel_terminado: # Inmune al cruzar la meta
				if es_coleccionable: # Si es objeto recolectable
					if "moneda" in ruta_txt: # Moneda
						sfx_moneda.play() # Sonido
						monedas += 1 # Suma moneda
						get_tree().set_meta("monedas_guardadas", monedas) # Actualiza memoria
						label_monedas_texto.text = ": " + str(monedas) # Actualiza HUD
					elif "gasolina" in ruta_txt: # Gasolina
						gasolina = min(100.0, gasolina + 35.0) # Suma 35 sin pasar de 100
						barra_gasolina.value = gasolina # Actualiza barra
					elif "turbo" in ruta_txt: # Turbo
						tiene_turbo = true # Habilita turbo
						label_turbo_estado.text = ": ¡LISTO (Presiona X)!" # Avisa en HUD
					elif "vidas.png" in ruta_txt: # Corazón extra
						corazones_extra += 1 # Guarda 1 comodín
					
					area.queue_free() # Elimina el objeto recolectado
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
	
	area.position = Vector2(1200, y_elegido) # Aparece por fuera del borde derecho
	get_parent().add_child(area) # Añade a la escena del nivel
	elementos_activos.append(area) # Lo registra para moverse con el scroll
	
	if "charco_aceite" in ruta_txt: # Si se generó un charco de aceite
		var aviso = Sprite2D.new() # Crea señal decorativa de advertencia previa
		aviso.texture = load("res://images/06_Senales_UI/senal_peligro_1.png") # Triángulo de peligro
		aviso.scale = Vector2(0.11, 0.11) # Escala de señal
		aviso.z_index = 4 # Capa de pista
		aviso.position = Vector2(1110, y_elegido + 15) # Aparece 90 px antes del charco (1110 vs 1200)
		get_parent().add_child(aviso) # Añade al nivel
		elementos_activos.append(aviso) # Lo mueve con el scroll
