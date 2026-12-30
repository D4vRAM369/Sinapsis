# Datos de las cartas. Añadir o equilibrar una carta = tocar solo este archivo.
# Stats provisionales. Unidades: speed px/s · range px más allá del borde · hit s entre golpes.
# sprite = retrato del personaje en assets/units/
#
# Ataque compuesto por piezas, mismo método que usa el género:
#   style        animación de ataque (whip, cast, bash, zap, slam, lob, spit, lull)
#   load         s de preparación antes de que salga el golpe
#   projectile   {speed, color, size, arc, trail}: si existe, el golpe viaja y persigue
#   splash       radio de daño en área en el punto de impacto
#   chain        nº total de objetivos (rayo en cadena)
#   chain_damage fracción del daño que reciben los objetivos a los que salta el rayo (1.0 si falta)
#   buff         {type: slow|stun, time}: efecto en cada objetivo golpeado
#   heal         {radius, amount}: cura aliados alrededor al atacar
#   buildings_only  ignora unidades, va a por torres
#   death_spawn  {card, count}: al morir suelta minis (MINIS)
#   aura         {radius, kind: slow|shield|bond, time, regen}: pulso cada 0,5 s (enemigos si slow, aliados si no)
#   charge       {dist, mult}: tras andar dist px acelera ×mult y el primer golpe hace doble daño
#   thorns       {type, time}: quien le golpea cuerpo a cuerpo recibe ese efecto
#   rage         {max}: ritmo de golpe hasta ×max según la vida perdida
#   invisible    {after, blink}: no se le puede apuntar tras `after` s sin atacar; salta al objetivo a `blink` px
#   buff.type también puede ser "confuse": el afectado ataca a sus aliados
#   family       receptor que puede activar al entrar en la neurona rival; "" = ninguno
#   fact         dato científico de la molécula (para mostrar en la colección)
#   aura.kind    además: haste (aliados se mueven más rápido y pierden la ralentización),
#                command (aliados golpean más rápido), cleanse (aliados pierden aturdimiento,
#                confusión y ralentización)
#   decay        vida que pierde por segundo ella sola
#   gas          segundos tras aparecer en los que no se le puede apuntar; ella sí ataca
#   condense     siendo gas no va a los receptores: da tiempo a pararla
#   infiltrate   al invocarla aparece delante de la compuerta rival, no donde se toca
#   vs_enzyme    multiplicador de daño contra enzimas (la harmina de la Serpiente inhibe la MAO)
extends RefCounted

const DECK_SIZE := 8   # mínimo de cartas del mazo del jugador (4 en mano + 4 en cola); el máximo son todas
const DECK_SIZES := [8, 12, 16]   # mazos que se pueden montar; 0 = todas las cartas
const HEAVY_COST := 5  # carta "cara" para la mano garantizada
const MAX_HEAVY := 2   # caras a la vez en la mano
const CHEAP_COST := 3  # siempre hay en la mano una carta de este coste o menos
const HUGE_COST := 6   # nunca dos cartas de este coste o más a la vez


# Reparte un mazo ya barajado: 4 a la mano y el resto en cola, con las mismas reglas que al jugar.
static func deal_into(order: Array, hand: Array, queue: Array) -> void:
	hand.clear()
	queue.assign(order)
	for i in 4:
		_choose_next(hand, queue)
		hand.append(queue.pop_front())
	_choose_next(hand, queue)


static func _count(hand: Array, from: int, to: int) -> int:
	return hand.filter(func(c): return LIST[c].cost >= from and LIST[c].cost <= to).size()


# La carta jugada va al fondo y entra la siguiente (la que el jugador ve en la vista previa).
static func cycle(hand: Array, queue: Array, slot: int) -> void:
	queue.push_back(hand[slot])
	hand[slot] = queue.pop_front()
	_choose_next(hand, queue)


# Mano garantizada. Adelanta en la cola la primera carta que cumple:
# siempre una de CHEAP_COST o menos, nunca dos de HUGE_COST o más y como mucho MAX_HEAVY caras.
# Se decide antes de jugar, sin saber qué carta saldrá, para que la vista previa nunca mienta:
# por eso con una sola barata en la mano la siguiente ya tiene que ser barata.
static func _choose_next(hand: Array, queue: Array) -> void:
	var limits := []   # de más a menos exigente: si el mazo no puede cumplir una, vale la siguiente
	if _count(hand, 0, CHEAP_COST) < hand.size() - 2:   # al repartir solo obliga a la cuarta carta
		limits.append(CHEAP_COST)
	if _count(hand, HEAVY_COST, 99) >= MAX_HEAVY:
		limits.append(HEAVY_COST - 1)
	if _count(hand, HUGE_COST, 99) >= 1:
		limits.append(HUGE_COST - 1)
	for limit in limits:
		var found := queue.find_custom(func(c): return LIST[c].cost <= limit)
		if found >= 0:
			queue.push_front(queue.pop_at(found))
			return


const LIST := [
	{"sprite": preload("res://assets/units/dopamina.png"), "name": "Miss Dopamina", "fact": "Más que placer, la dopamina da ganas: señala que algo merece el esfuerzo y te empuja a ir a por ello.", "role": "Trío veloz", "description": "Un pequeño escuadrón de látigos rápidos que rodea al rival. Su fuerza está en atacar juntos, no en resistir golpes.", "family": "dopamina", "letter": "D", "color": Color("fee440"), "cost": 2,
		"hp": 220.0, "damage": 60.0, "hit": 0.7, "speed": 110.0, "range": 14.0, "radius": 12.0, "count": 3,
		"style": "whip", "load": 0.25},
	{"sprite": preload("res://assets/units/serotonina.png"), "name": "Serotonina", "fact": "La serotonina ayuda a regular el ánimo, el sueño y el apetito. Curiosamente, la mayor parte se fabrica en el intestino, no en el cerebro.", "role": "Apoyo sanador", "description": "Lanza un orbe a distancia y cura a los aliados cercanos cada vez que ataca. Mantenerla acompañada aprovecha su lado protector.", "family": "serotonina", "letter": "S", "color": Color("3dffb0"), "cost": 4,
		"hp": 600.0, "damage": 40.0, "hit": 1.2, "speed": 70.0, "range": 110.0, "radius": 16.0, "count": 1,
		"style": "cast", "load": 0.5, "projectile": {"speed": 420.0, "color": Color("3dffb0"), "size": 7.0},
		"heal": {"radius": 110.0, "amount": 70.0}},
	{"sprite": preload("res://assets/units/gaba.png"), "name": "GABA", "fact": "El GABA ayuda a que las neuronas no se activen con demasiada facilidad. Por eso se le llama el freno del cerebro.", "role": "Tanque inhibidor", "description": "Avanza con calma y aguanta en primera línea. Sus golpes ralentizan al objetivo y dificultan que responda.", "family": "gaba", "letter": "G", "color": Color("00bbf9"), "cost": 4,
		"hp": 1500.0, "damage": 70.0, "hit": 1.5, "speed": 50.0, "range": 10.0, "radius": 20.0, "count": 1,
		"style": "bash", "load": 0.6, "buff": {"type": "slow", "time": 2.5}},
	{"sprite": preload("res://assets/units/glutamato.png"), "name": "Glutamato", "fact": "Las neuronas usan el glutamato para enviarse mensajes. Cuando una neurona lo recibe, es más fácil que envíe su propia señal.", "role": "Descarga en cadena", "description": "Su rayo salta entre objetivos cercanos y los aturde brevemente. Castiga a los enemigos que avanzan demasiado juntos.", "family": "glutamato", "letter": "Gl", "color": Color("ff7b00"), "cost": 3,
		"hp": 430.0, "damage": 78.0, "hit": 1.1, "speed": 90.0, "range": 100.0, "radius": 15.0, "count": 1,
		"style": "zap", "load": 0.4, "chain": 2, "chain_damage": 0.5, "buff": {"type": "stun", "time": 0.5}},
	{"sprite": preload("res://assets/units/hongo_sabio.png"), "name": "Hongo Sabio", "fact": "Personaje inventado. En Mesoamérica, algunos hongos se usaban en ceremonias: contienen psilocibina, que el cuerpo convierte en psilocina.", "role": "Asedio fúngico", "description": "Un gigante de paso lento que busca las defensas e ignora a las unidades al elegir objetivo. Su puñetazo sacude una zona alrededor del impacto.", "family": "serotonina", "letter": "H", "color": Color("b5ff3b"), "cost": 6,
		"hp": 3000.0, "damage": 150.0, "hit": 1.8, "speed": 40.0, "range": 10.0, "radius": 24.0, "count": 1,
		"style": "slam", "load": 0.9, "splash": 70.0, "buildings_only": true},
	{"sprite": preload("res://assets/units/psilocina.png"), "name": "Psilocina", "fact": "La psilocina se parece tanto a la serotonina que encaja en algunos de sus receptores, como el 5-HT2A, y altera la percepción.", "role": "Artillería de esporas", "description": "Lanza esporas en arco que estallan en área. Al caer en combate libera pequeñas Psilocinas que continúan la pelea.", "family": "serotonina", "letter": "P", "color": Color("ff4fd8"), "cost": 3,
		"hp": 350.0, "damage": 68.0, "hit": 1.2, "speed": 80.0, "range": 90.0, "radius": 14.0, "count": 1,
		"style": "lob", "load": 0.45, "projectile": {"speed": 300.0, "color": Color("ff4fd8"), "size": 9.0, "arc": 60.0},
		"splash": 55.0, "death_spawn": {"card": "psilocina_mini", "count": 2}},
	{"sprite": preload("res://assets/units/serpiente.png"), "name": "Serpiente", "fact": "La enzima MAO descompone mensajeros como la serotonina. La harmina, una molécula de una liana amazónica, frena esa tarea.", "role": "Cazadora de enzimas", "description": "Escupe a larga distancia y hace daño extra a las enzimas defensivas. Abre camino para el equipo, pero no puede activar los receptores de la partida.", "family": "", "letter": "Sp", "color": Color("39ff14"), "cost": 5,
		"hp": 700.0, "damage": 130.0, "hit": 1.4, "speed": 60.0, "range": 170.0, "radius": 16.0, "count": 1,
		"style": "spit", "load": 0.5, "vs_enzyme": 2.0, "projectile": {"speed": 520.0, "color": Color("39ff14"), "size": 8.0, "trail": true}},
	{"sprite": preload("res://assets/units/melatonina.png"), "name": "Melatonina", "fact": "Al caer la noche, el cerebro libera melatonina. No te duerme de golpe: avisa al cuerpo de que llega la hora de descansar.", "role": "Sueño cercano", "description": "Se acerca al rival y lo deja aturdido con cada golpe. Necesita llegar al cuerpo a cuerpo para interrumpir su avance.", "family": "", "letter": "M", "color": Color("6c7bff"), "cost": 3,
		"hp": 400.0, "damage": 70.0, "hit": 1.3, "speed": 70.0, "range": 12.0, "radius": 15.0, "count": 1,
		"style": "lull", "load": 0.55, "buff": {"type": "stun", "time": 1.5}},
	# --- cartas 9-16 ---
	{"sprite": preload("res://assets/units/cannabyll.png"), "name": "Cannabyll", "fact": "El cerebro fabrica sus propios cannabinoides. Con ellos, las neuronas bajan el volumen de otras. Influyen en el dolor, el apetito y la memoria.", "role": "Aura ralentizadora", "description": "Flota lentamente mientras su aura frena a los enemigos cercanos. Ayuda a que el resto del equipo controle el ritmo del combate.", "family": "cannabinoide", "letter": "C", "color": Color("17c3b2"), "cost": 3,
		"hp": 900.0, "damage": 50.0, "hit": 1.5, "speed": 45.0, "range": 60.0, "radius": 18.0, "count": 1,
		"style": "float", "load": 0.6, "aura": {"radius": 110.0, "kind": "slow", "time": 0.6}},
	{"sprite": preload("res://assets/units/endorfium.png"), "name": "Endorfium", "fact": "Las endorfinas son analgésicos del propio cuerpo. Se unen a los receptores opioides y rebajan el dolor, por ejemplo tras un gran esfuerzo.", "role": "Protección de grupo", "description": "Envuelve de protección a los aliados cercanos y reduce el daño que reciben. Rinde mejor en el corazón de un grupo.", "family": "opioide", "letter": "E", "color": Color("ff6f91"), "cost": 3,
		"hp": 650.0, "damage": 55.0, "hit": 1.0, "speed": 80.0, "range": 12.0, "radius": 16.0, "count": 1,
		"style": "cheer", "load": 0.3, "aura": {"radius": 110.0, "kind": "shield", "time": 0.6}},
	{"sprite": preload("res://assets/units/powerfriend.png"), "name": "Powerfriend", "fact": "La anfetamina se parece a la dopamina. Entra en la neurona por la misma puerta, su transportador, y hace que salga más dopamina.", "role": "Carga explosiva", "description": "Toma impulso al avanzar y acelera hacia su objetivo. El primer golpe tras cargar llega con fuerza duplicada.", "family": "dopamina", "letter": "Pf", "color": Color("ff2e3b"), "cost": 2,
		"hp": 420.0, "damage": 85.0, "hit": 0.9, "speed": 75.0, "range": 10.0, "radius": 13.0, "count": 1,
		"style": "dash", "load": 0.15, "charge": {"dist": 90.0, "mult": 2.2}},
	{"sprite": preload("res://assets/units/lisergic.png"), "name": "Lisérgic", "fact": "El LSD encaja en receptores de serotonina como el 5-HT2A. Parte de su esqueleto de cuatro anillos, la ergolina, recuerda a la serotonina.", "role": "Confusión en área", "description": "Proyecta un prisma que golpea en área y confunde a los alcanzados. Los enemigos confundidos buscan atacar a sus propios aliados.", "family": "serotonina", "letter": "L", "color": Color("e6e6ff"), "cost": 5,
		"hp": 500.0, "damage": 70.0, "hit": 1.6, "speed": 60.0, "range": 140.0, "radius": 15.0, "count": 1,
		"style": "prism", "load": 0.6, "projectile": {"speed": 360.0, "color": Color("e6e6ff"), "size": 9.0, "arc": 40.0, "rainbow": true},
		"splash": 60.0, "buff": {"type": "confuse", "time": 1.2}},
	{"sprite": preload("res://assets/units/oppiunman.png"), "name": "Oppiunman", "fact": "La morfina encaja en los receptores opioides, los mismos que usan las endorfinas. Al activarlos, la señal de dolor llega más débil.", "role": "Tanque de sueño", "description": "Su enorme resistencia le permite absorber presión en primera línea. Quien lo golpea cuerpo a cuerpo recibe un breve aturdimiento.", "family": "opioide", "letter": "O", "color": Color("9d0b3b"), "cost": 6,
		"hp": 3400.0, "damage": 90.0, "hit": 2.0, "speed": 35.0, "range": 12.0, "radius": 26.0, "count": 1,
		"style": "yawn", "load": 0.8, "thorns": {"type": "stun", "time": 0.7}},
	{"sprite": preload("res://assets/units/krystal.png"), "name": "Amy", "fact": "Las neuronas recogen la serotonina con una especie de bomba. La MDMA la hace funcionar al revés, y la serotonina sale en lugar de entrar.", "role": "Vínculo protector", "description": "Dispara cristales a distancia y enlaza a los aliados cercanos. Los regenera y absorbe parte del daño que reciben mientras el vínculo sigue activo.", "family": "serotonina", "letter": "Am", "color": Color("a0f0ff"), "cost": 4,
		"hp": 700.0, "damage": 45.0, "hit": 1.2, "speed": 65.0, "range": 100.0, "radius": 15.0, "count": 1,
		"style": "glow", "load": 0.4, "projectile": {"speed": 480.0, "color": Color("a0f0ff"), "size": 6.0, "trail": true},
		"aura": {"radius": 120.0, "kind": "bond", "time": 0.6, "regen": 12.0}},
	{"sprite": preload("res://assets/units/catecolaminoso.png"), "name": "Catecolaminoso", "fact": "Dopamina, noradrenalina y adrenalina son familia: el cuerpo fabrica cada una a partir de la anterior. Comparten una pieza, el anillo catecol.", "role": "Furia creciente", "description": "Un luchador de primera línea que se vuelve más feroz al perder vida. Su preparación y recarga de ataque se aceleran cuanto más herido está.", "family": "dopamina", "letter": "Ct", "color": Color("d4a017"), "cost": 5,
		"hp": 1300.0, "damage": 110.0, "hit": 1.6, "speed": 60.0, "range": 12.0, "radius": 20.0, "count": 1,
		"style": "smash", "load": 0.5, "rage": {"max": 2.5}},
	{"sprite": preload("res://assets/units/dimetiltriptaminiko.png"), "name": "Portalius", "fact": "La DMT está en muchas plantas. Es una triptamina, como la serotonina, y por ese parecido encaja en algunos de sus receptores.", "role": "Infiltración dimensional", "description": "Se vuelve invisible cuando lleva un tiempo sin atacar y salta junto a su objetivo al acercarse. Su golpe rompe el ocultamiento y vuelve a dejarlo expuesto.", "family": "serotonina", "letter": "Po", "color": Color("7b2cff"), "cost": 3,
		"hp": 450.0, "damage": 140.0, "hit": 1.3, "speed": 85.0, "range": 12.0, "radius": 15.0, "count": 1,
		"style": "phase", "load": 0.3, "invisible": {"after": 3.0, "blink": 160.0}},
	# --- cartas 17-24. Stats provisionales, sin partidas de equilibrio ---
	{"sprite": preload("res://assets/units/ketanima.png"), "name": "Ketya", "fact": "El receptor NMDA es un canal que el glutamato ayuda a abrir. La ketamina lo tapona, como un corcho. En medicina se usa como anestésico.", "role": "Desconexión de defensas", "description": "Flota hacia las defensas rivales e ignora a las unidades. Cada disparo deja la defensa desconectada un momento, sin poder atacar.", "family": "glutamato", "letter": "Kt", "color": Color("a9b0d6"), "cost": 4,
		"hp": 600.0, "damage": 50.0, "hit": 2.6, "speed": 55.0, "range": 150.0, "radius": 16.0, "count": 1,
		"style": "float", "load": 0.7, "buildings_only": true, "projectile": {"speed": 260.0, "color": Color("a9b0d6"), "size": 9.0}, "buff": {"type": "stun", "time": 1.2}},
	{"sprite": preload("res://assets/units/roxy.png"), "name": "Roxy", "fact": "La oxicodona es un analgésico opioide. Activa los mismos receptores que las endorfinas y así debilita la señal de dolor.", "role": "Nana en área", "description": "Su acorde viaja a distancia y estalla en una zona pequeña. Los alcanzados se quedan adormecidos un instante.", "family": "opioide", "letter": "Rx", "color": Color("3046ff"), "cost": 3,
		"hp": 550.0, "damage": 52.0, "hit": 1.5, "speed": 65.0, "range": 120.0, "radius": 15.0, "count": 1,
		"style": "lull", "load": 0.5, "projectile": {"speed": 300.0, "color": Color("3046ff"), "size": 10.0}, "splash": 45.0, "buff": {"type": "stun", "time": 0.6}},
	{"sprite": preload("res://assets/units/cafeina.png"), "name": "Cafeína", "fact": "La adenosina da sueño al encajar en sus receptores. La cafeína ocupa ese hueco sin activarlo, y el aviso de sueño pierde fuerza.", "role": "Prisa para el grupo", "description": "Pequeña y rápida. Los aliados cercanos se mueven más deprisa y dejan de estar ralentizados.", "family": "", "letter": "Cf", "color": Color("b5651d"), "cost": 2,
		"hp": 300.0, "damage": 35.0, "hit": 0.6, "speed": 105.0, "range": 10.0, "radius": 12.0, "count": 1,
		"style": "dash", "load": 0.15, "aura": {"radius": 110.0, "kind": "haste", "time": 0.6}},
	{"sprite": preload("res://assets/units/anandanamius.png"), "name": "Anandanamius", "fact": "La anandamida es un cannabinoide que fabrica el propio cerebro. Su nombre viene de «ananda», que en sánscrito significa felicidad.", "role": "Mensajero al revés", "description": "No aparece donde tocas: surge delante de la compuerta rival, al alcance de sus defensas. Resistente y lento.", "family": "cannabinoide", "letter": "An", "color": Color("ffb38a"), "cost": 3,
		"hp": 1100.0, "damage": 80.0, "hit": 1.4, "speed": 50.0, "range": 12.0, "radius": 18.0, "count": 1,
		"style": "float", "load": 0.5, "infiltrate": true, "gas": 2.0},
	{"sprite": preload("res://assets/units/acetilcolina.png"), "name": "Acetilcolina", "fact": "Para mover un músculo, el nervio libera acetilcolina: es la orden de contraerse. En el cerebro ayuda a prestar atención y a recordar.", "role": "Orden de ataque", "description": "Dirige desde atrás con disparos ligeros. Los aliados cercanos golpean más rápido mientras ella marca el ritmo.", "family": "", "letter": "Ac", "color": Color("dfff00"), "cost": 2,
		"hp": 380.0, "damage": 45.0, "hit": 1.1, "speed": 70.0, "range": 110.0, "radius": 13.0, "count": 1,
		"style": "prism", "load": 0.4, "projectile": {"speed": 440.0, "color": Color("dfff00"), "size": 6.0}, "aura": {"radius": 120.0, "kind": "command", "time": 0.6}},
	{"sprite": preload("res://assets/units/naloxono.png"), "name": "Naloxono", "fact": "La naloxona entra en el receptor opioide como una llave que encaja pero no gira. Mientras ocupa el sitio, los opioides no pueden actuar.", "role": "Guardián que despierta", "description": "Avanza en primera línea. Los aliados cercanos se libran del aturdimiento, la confusión y la ralentización.", "family": "opioide", "letter": "Nx", "color": Color("ff5a1f"), "cost": 4,
		"hp": 1200.0, "damage": 75.0, "hit": 1.3, "speed": 60.0, "range": 12.0, "radius": 19.0, "count": 1,
		"style": "bash", "load": 0.5, "aura": {"radius": 120.0, "kind": "cleanse", "time": 0.6}},
	{"sprite": preload("res://assets/units/diazepino.png"), "name": "Diazepino", "fact": "El GABA es el freno de las neuronas. El diazepam no lo sustituye: se une al receptor GABA-A y hace que cada señal de GABA frene más.", "role": "Calma prolongada", "description": "Un muro paciente. Los enemigos cercanos se mueven y atacan más despacio, y la calma les dura un rato después de alejarse.", "family": "gaba", "letter": "Dz", "color": Color("a8e6b0"), "cost": 5,
		"hp": 1800.0, "damage": 60.0, "hit": 1.6, "speed": 45.0, "range": 10.0, "radius": 20.0, "count": 1,
		"style": "bash", "load": 0.6, "aura": {"radius": 120.0, "kind": "slow", "time": 2.0, "gaba_bonus": 0.5}},
	{"sprite": preload("res://assets/units/baby_blue.png"), "name": "Metaxelerón", "fact": "La metanfetamina es anfetamina con una pieza más, un grupo metilo. Hace que las neuronas suelten la dopamina que tenían guardada.", "role": "Cuerda pasada de vueltas", "description": "El que más rápido golpea, pero se desgasta solo: pierde vida cada segundo aunque nadie le toque.", "family": "dopamina", "letter": "Mx", "color": Color("89cff0"), "cost": 1,
		"hp": 500.0, "damage": 55.0, "hit": 0.35, "speed": 120.0, "range": 10.0, "radius": 12.0, "count": 1,
		"style": "dash", "load": 0.1, "decay": 30.0},
	# --- cartas 25-40. Retratos recortados de las láminas de arte del autor ---
	# ponytail: alineaciones a 1344x756 ampliadas x1,65 (Lanczos) antes de cortar; regenerar en alta si se ven blandas ---
	{"sprite": preload("res://assets/units/adrenalina.png"), "name": "Adrenalina", "fact": "Ante un susto, la adrenalina acelera el corazón y prepara los músculos en segundos. Es la reacción de lucha o huida.", "role": "Chispa de alarma", "description": "Pequeña y rapidísima, se lanza directa al choque por muy poco elixir. Cuanta más vida pierde, más deprisa encadena sus golpes.", "family": "dopamina", "letter": "Ad", "color": Color("ff3b30"), "cost": 1,
		"hp": 180.0, "damage": 70.0, "hit": 0.8, "speed": 115.0, "range": 10.0, "radius": 11.0, "count": 1,
		"style": "dash", "load": 0.1, "rage": {"max": 2.0}},
	{"sprite": preload("res://assets/units/glicina.png"), "name": "Glicina", "fact": "La glicina frena neuronas, sobre todo en la médula espinal y el tronco del encéfalo. Además, es una de las llaves del receptor NMDA.", "role": "Enjambre de frenos", "description": "Cuatro figuras diminutas que rodean al objetivo a latigazos. Cada golpe frena el movimiento y el ataque del rival.", "family": "gaba", "letter": "Gy", "color": Color("72efdd"), "cost": 2,
		"hp": 120.0, "damage": 20.0, "hit": 0.8, "speed": 90.0, "range": 10.0, "radius": 9.0, "count": 4,
		"style": "whip", "load": 0.2, "buff": {"type": "slow", "time": 1.0}},
	{"sprite": preload("res://assets/units/orexina.png"), "name": "Orexina", "fact": "La orexina mantiene estable la vigilia. Cuando se pierden las neuronas que la fabrican aparece la narcolepsia, con ataques de sueño.", "role": "Despertador", "description": "Dispara chispas desde atrás mientras mantiene despiertos a los compañeros cercanos. Su pulso les quita el aturdimiento, la confusión y la lentitud.", "family": "", "letter": "Or", "color": Color("ffd60a"), "cost": 2,
		"hp": 320.0, "damage": 40.0, "hit": 1.3, "speed": 75.0, "range": 100.0, "radius": 13.0, "count": 1,
		"style": "zap", "load": 0.3, "projectile": {"speed": 460.0, "color": Color("ffd60a"), "size": 6.0}, "aura": {"radius": 90.0, "kind": "cleanse", "time": 0.6}},
	{"sprite": preload("res://assets/units/histamina.png"), "name": "Histamina", "fact": "La histamina no solo interviene en las alergias: en el cerebro te mantiene despierto. Por eso algunos antihistamínicos dan sueño.", "role": "Ronchas en área", "description": "Lanza un proyectil en parábola que estalla sobre grupos enemigos y los ralentiza. No activa los receptores de la partida, pero controla el paso del carril.", "family": "", "letter": "Hi", "color": Color("ff758f"), "cost": 3,
		"hp": 450.0, "damage": 55.0, "hit": 1.3, "speed": 70.0, "range": 120.0, "radius": 14.0, "count": 1,
		"style": "lob", "load": 0.45, "projectile": {"speed": 320.0, "color": Color("ff758f"), "size": 9.0, "arc": 55.0}, "splash": 55.0, "buff": {"type": "slow", "time": 1.0}},
	{"sprite": preload("res://assets/units/noradrenalina.png"), "name": "Noradrenalina", "fact": "La noradrenalina es la alarma del cerebro: sube la alerta y te ayuda a fijarte en lo importante. Sale sobre todo del locus coeruleus.", "role": "Pareja en guardia", "description": "Dos velocistas que toman carrerilla juntos antes de chocar contra la línea rival. Su primer impacto tras cargar golpea con el doble de fuerza.", "family": "dopamina", "letter": "Na", "color": Color("ff6b35"), "cost": 4,
		"hp": 520.0, "damage": 60.0, "hit": 1.0, "speed": 95.0, "range": 12.0, "radius": 15.0, "count": 2,
		"style": "dash", "load": 0.2, "charge": {"dist": 80.0, "mult": 1.8}},
	{"sprite": preload("res://assets/units/araquidonia.png"), "name": "Araquidonia", "fact": "El 2-AG es el cannabinoide natural más abundante del cerebro. La neurona no lo guarda: lo fabrica justo cuando lo necesita.", "role": "Semillero", "description": "Avanza flotando a media distancia mientras hostiga al rival. Cuando cae en combate libera dos brotes rápidos que siguen avanzando.", "family": "cannabinoide", "letter": "Ar", "color": Color("52b788"), "cost": 4,
		"hp": 800.0, "damage": 60.0, "hit": 1.2, "speed": 50.0, "range": 60.0, "radius": 17.0, "count": 1,
		"style": "float", "load": 0.5, "projectile": {"speed": 360.0, "color": Color("52b788"), "size": 6.5}, "death_spawn": {"card": "araquidonia_mini", "count": 2}},
	{"sprite": preload("res://assets/units/oxitocina.png"), "name": "Oxitocina", "fact": "La oxitocina interviene en el parto, la lactancia y los vínculos. Su efecto social depende de la situación y de cada persona.", "role": "Lazo de grupo", "description": "Acompaña al grupo curando a los aliados cercanos cada vez que dispara y acelerando su ritmo de golpe. No activa los receptores de la partida.", "family": "", "letter": "Ox", "color": Color("ff8fab"), "cost": 5,
		"hp": 650.0, "damage": 40.0, "hit": 1.0, "speed": 65.0, "range": 90.0, "radius": 16.0, "count": 1,
		"style": "cheer", "load": 0.4, "projectile": {"speed": 420.0, "color": Color("ff8fab"), "size": 7.0}, "heal": {"radius": 130.0, "amount": 30.0}, "aura": {"radius": 120.0, "kind": "command", "time": 0.6}},
	{"sprite": preload("res://assets/units/neurotrofina.png"), "name": "Neurotrofina", "fact": "El BDNF es como un abono para las neuronas: las ayuda a sobrevivir y a crear y reforzar sus conexiones, las sinapsis.", "role": "Raíz que crece", "description": "Un coloso lento que avanza directo hacia las defensas e ignora a las unidades rivales. Cada pisotón sacude un área amplia alrededor del impacto.", "family": "", "letter": "Bd", "color": Color("9ef01a"), "cost": 7,
		"hp": 3300.0, "damage": 190.0, "hit": 2.0, "speed": 35.0, "range": 10.0, "radius": 26.0, "count": 1,
		"style": "slam", "load": 0.9, "splash": 90.0, "buildings_only": true},
	{"sprite": preload("res://assets/units/aspartato.png"), "name": "Aspartato", "fact": "El aspartato es un aminoácido que excita a las neuronas. En el receptor NMDA puede ocupar el mismo sitio que el glutamato.", "role": "Chispa lejana", "description": "Dispara pequeños pulsos eléctricos desde lejos por muy poco elixir. Resiste muy poco, pero acompaña cualquier ataque desde atrás.", "family": "glutamato", "letter": "As", "color": Color("ff9e00"), "cost": 1,
		"hp": 150.0, "damage": 36.0, "hit": 1.0, "speed": 85.0, "range": 95.0, "radius": 10.0, "count": 1,
		"style": "zap", "load": 0.25, "projectile": {"speed": 450.0, "color": Color("ff9e00"), "size": 5.0}},
	{"sprite": preload("res://assets/units/virodamina.png"), "name": "Virodamina", "fact": "La virodamina tiene las mismas piezas que la anandamida, unidas al revés. Según el receptor cannabinoide, puede activarlo o frenarlo.", "role": "Cebo pegajoso", "description": "Avanza flotando despacio para interponerse en el camino rival. Quien la golpea de cerca queda ralentizado por su capa viscosa.", "family": "cannabinoide", "letter": "Vi", "color": Color("2ec4b6"), "cost": 1,
		"hp": 360.0, "damage": 14.0, "hit": 1.4, "speed": 55.0, "range": 10.0, "radius": 13.0, "count": 1,
		"style": "float", "load": 0.4, "thorns": {"type": "slow", "time": 2.0}},
	{"sprite": preload("res://assets/units/noladina.png"), "name": "Noladina", "fact": "El éter de noladina se une a receptores cannabinoides. Un estudio lo halló en el cerebro y otros no: la ciencia aún lo discute.", "role": "Dúo de niebla", "description": "Dos tiradoras ligeras que se reparten el espacio y atacan a media distancia. Al ir en pareja resisten mejor frente a disparos sueltos.", "family": "cannabinoide", "letter": "No", "color": Color("56cfe1"), "cost": 2,
		"hp": 170.0, "damage": 22.0, "hit": 1.0, "speed": 75.0, "range": 95.0, "radius": 11.0, "count": 2,
		"style": "cast", "load": 0.35, "projectile": {"speed": 400.0, "color": Color("56cfe1"), "size": 5.5}},
	{"sprite": preload("res://assets/units/d_serina.png"), "name": "D-Serina", "fact": "El receptor NMDA es como una puerta con dos cerraduras. El glutamato es una llave; la D-serina, su coagonista, es la otra. Hacen falta las dos.", "role": "Tormenta sináptica", "description": "Lanza un pulso luminoso a gran distancia que salta hasta tres enemigos cercanos. Además castiga con daño extra a las enzimas defensivas.", "family": "glutamato", "letter": "Ds", "color": Color("ffd166"), "cost": 6,
		"hp": 840.0, "damage": 114.0, "hit": 1.5, "speed": 55.0, "range": 150.0, "radius": 16.0, "count": 1,
		"style": "zap", "load": 0.55, "projectile": {"speed": 420.0, "color": Color("ffd166"), "size": 8.0, "trail": true}, "chain": 3, "vs_enzyme": 1.5},
	{"sprite": preload("res://assets/units/taurina.png"), "name": "Taurina", "fact": "La taurina es un aminoácido con azufre que fabrica el cuerpo. Puede activar receptores de glicina y de GABA, dos frenos de la neurona.", "role": "Ariete sereno", "description": "Toma carrerilla por el carril y descarga un testarazo que sacude una zona corta. Tras chocar mantiene la pelea cuerpo a cuerpo con buen aguante.", "family": "gaba", "letter": "Ta", "color": Color("48cae4"), "cost": 6,
		"hp": 1500.0, "damage": 144.0, "hit": 1.5, "speed": 65.0, "range": 12.0, "radius": 21.0, "count": 1,
		"style": "bash", "load": 0.45, "splash": 45.0, "charge": {"dist": 100.0, "mult": 1.7}},
	{"sprite": preload("res://assets/units/oleamida.png"), "name": "Oleamida", "fact": "En animales, la oleamida aumenta cuando falta sueño y ayuda a dormir. Es una grasa del cerebro y aún se investiga cómo actúa.", "role": "Niebla protectora", "description": "Un guardián flotante de gran aguante que envuelve con escudo a todos los aliados cercanos. Dispara ondas pesadas a corta distancia mientras encabeza el avance.", "family": "cannabinoide", "letter": "Ol", "color": Color("80ed99"), "cost": 7,
		"hp": 2800.0, "damage": 98.0, "hit": 1.5, "speed": 40.0, "range": 70.0, "radius": 24.0, "count": 1,
		"style": "float", "load": 0.6, "projectile": {"speed": 340.0, "color": Color("80ed99"), "size": 9.0}, "aura": {"radius": 135.0, "kind": "shield", "time": 0.6}},
	{"sprite": preload("res://assets/units/dinorfina.png"), "name": "Dinorfina", "fact": "Las dinorfinas son opioides del propio cerebro. Actúan sobre todo en el receptor kappa e intervienen en el dolor y el estrés.", "role": "Guardia triple", "description": "Tres luchadoras resistentes que avanzan en formación y reparten el castigo enemigo. Cuanta más vida pierde cada una, más rápido descarga sus golpes.", "family": "opioide", "letter": "Dy", "color": Color("c77dff"), "cost": 7,
		"hp": 540.0, "damage": 70.0, "hit": 1.2, "speed": 70.0, "range": 12.0, "radius": 15.0, "count": 3,
		"style": "smash", "load": 0.35, "rage": {"max": 1.8}},
	{"sprite": preload("res://assets/units/mnemósine.png"), "name": "Mnemósine", "fact": "En la mitología griega, Mnemósine es la memoria. Al aprender, algunas conexiones de glutamato se refuerzan, como un sendero muy pisado.", "role": "Coloso de ecos", "description": "Una gigante solemne que aguanta toda la presión del carril con mazazos pesados. Al caer en combate libera dos ecos veloces que continúan hacia la neurona rival.", "family": "glutamato", "letter": "Mn", "color": Color("ffbe0b"), "cost": 8,
		"hp": 3200.0, "damage": 160.0, "hit": 1.8, "speed": 38.0, "range": 14.0, "radius": 26.0, "count": 1,
		"style": "slam", "load": 0.85, "death_spawn": {"card": "mnemosine_mini", "count": 2}},
	# Cartas 41-46: las seis de cofre. Van al final para no mover los índices guardados.
	{"sprite": preload("res://assets/units/euterpe.png"), "name": "Euterpe", "fact": "En la mitología griega, Euterpe es la musa de la música. Una canción que te emociona puede liberar dopamina en el circuito de la recompensa.", "role": "Ritmo contagioso", "description": "Una musa ligera que dispara notas rápidas a media distancia. Los aliados que la rodean se contagian de su ritmo y avanzan más deprisa.", "family": "dopamina", "letter": "Eu", "color": Color("4cc9f0"), "cost": 2,
		"hp": 300.0, "damage": 45.0, "hit": 0.9, "speed": 95.0, "range": 110.0, "radius": 13.0, "count": 1,
		"style": "zap", "load": 0.2, "projectile": {"speed": 480.0, "color": Color("4cc9f0"), "size": 6.0}, "aura": {"radius": 100.0, "kind": "haste", "time": 0.6}},
	{"sprite": preload("res://assets/units/morfeo.png"), "name": "Morfeo", "fact": "En un poema de Ovidio, Morfeo da forma a los sueños. Al dormirte, neuronas de GABA del hipotálamo apagan los centros de la vigilia.", "role": "Sueño a distancia", "description": "Un hechicero encapuchado que lanza esferas de sueño desde lejos. Cada impacto deja al rival un instante aturdido, más corto que el abrazo de Melatonina pero sin tener que acercarse.", "family": "gaba", "letter": "Mf", "color": Color("9d7bff"), "cost": 3,
		"hp": 380.0, "damage": 55.0, "hit": 1.5, "speed": 70.0, "range": 105.0, "radius": 14.0, "count": 1,
		"style": "cast", "load": 0.5, "projectile": {"speed": 380.0, "color": Color("9d7bff"), "size": 8.0}, "buff": {"type": "stun", "time": 0.8}},
	{"sprite": preload("res://assets/units/araquidon.png"), "name": "2-Araquidon", "fact": "El 2-araquidonoilglicerol viaja al revés que la mayoría de mensajeros: lo libera la neurona que recibe la señal y frena a la que la envía.", "role": "Freno retrógrado", "description": "Un ajolote ágil que se lanza al cuerpo a cuerpo. Sus manos brillantes frenan a cada rival que toca y lo dejan ralentizado un momento.", "family": "cannabinoide", "letter": "2A", "color": Color("a7f432"), "cost": 3,
		"hp": 650.0, "damage": 50.0, "hit": 1.0, "speed": 75.0, "range": 12.0, "radius": 15.0, "count": 1,
		"style": "whip", "load": 0.25, "buff": {"type": "slow", "time": 1.5}},
	{"sprite": preload("res://assets/units/harmalina.png"), "name": "Harmalina", "fact": "La harmalina, de la planta harmala, frena a la MAO-A. Esa enzima descompone la serotonina y en Sinapsis defiende cada neurona.", "role": "Guardiana de la calma", "description": "Lanza chispas a media distancia y cura a los aliados cercanos con cada ataque. Su presencia les quita también aturdimientos y ralentizaciones.", "family": "serotonina", "letter": "Hm", "color": Color("5ee6a0"), "cost": 4,
		"hp": 650.0, "damage": 35.0, "hit": 1.3, "speed": 70.0, "range": 100.0, "radius": 15.0, "count": 1,
		"style": "cast", "load": 0.5, "projectile": {"speed": 420.0, "color": Color("5ee6a0"), "size": 7.0},
		"heal": {"radius": 120.0, "amount": 45.0}, "aura": {"radius": 100.0, "kind": "cleanse", "time": 0.6}},
	{"sprite": preload("res://assets/units/agmatin.png"), "name": "Agmatín", "fact": "El cuerpo obtiene agmatina de la arginina. En el laboratorio tapona el receptor NMDA, la puerta por la que el glutamato excita a la neurona.", "role": "Tridente en arco", "description": "Un caballero de armadura que lanza descargas en arco desde lejos. Cada impacto sacude a todos los rivales de una zona pequeña, ideal contra grupos.", "family": "glutamato", "letter": "Ag", "color": Color("f4a261"), "cost": 5,
		"hp": 650.0, "damage": 115.0, "hit": 1.7, "speed": 60.0, "range": 130.0, "radius": 17.0, "count": 1,
		"style": "lob", "load": 0.5, "projectile": {"speed": 300.0, "color": Color("f4a261"), "size": 10.0, "arc": 60.0}, "splash": 55.0},
	{"sprite": preload("res://assets/units/encefalin.png"), "name": "Encefalín", "fact": "Las encefalinas, halladas en 1975, fueron los primeros opioides naturales descubiertos en el cerebro. Rebajan la señal de dolor.", "role": "Coloso protector", "description": "Un gólem de piedra con collar de perlas que aguanta muchísimo castigo. Golpea despacio y escuda a los aliados pegados a él, en un círculo más corto que el de Oleamida.", "family": "opioide", "letter": "Ek", "color": Color("ff8fab"), "cost": 6,
		"hp": 2400.0, "damage": 110.0, "hit": 1.6, "speed": 45.0, "range": 14.0, "radius": 24.0, "count": 1,
		"style": "slam", "load": 0.7, "aura": {"radius": 95.0, "kind": "shield", "time": 0.6}},
	# Cartas 47-54: 4 mensajeros y 4 de combate. Voz y sonidos: SONIDOS.md, sexta tanda.
	{"sprite": preload("res://assets/units/oxido_nitrico.png"), "name": "Óxido Nítrico", "fact": "El óxido nítrico es un gas. No se guarda en vesículas: la neurona lo fabrica al momento y atraviesa las membranas vecinas.", "role": "Mensaje fugaz", "description": "Una burbuja veloz que surge ante la compuerta rival y se desvanece en pocos segundos. Úsala para distraer o rematar.", "family": "glutamato", "letter": "NO", "color": Color("ef476f"), "cost": 1,
		"hp": 360.0, "damage": 40.0, "hit": 0.7, "speed": 100.0, "range": 10.0, "radius": 11.0, "count": 1,
		"style": "dash", "load": 0.1, "infiltrate": true, "gas": 2.0, "condense": true, "decay": 40.0},
	{"sprite": preload("res://assets/units/adenosina.png"), "name": "Adenosina", "fact": "Mientras estás despierto, se acumula adenosina en algunas zonas del cerebro. Cuanta más se acumula, más sueño puedes sentir.", "role": "Reloj del sueño", "description": "Camina despacio con su reloj de arena y contagia la calma: los rivales cercanos se mueven y atacan más lento.", "family": "", "letter": "Ao", "color": Color("5c6bc0"), "cost": 2,
		"hp": 420.0, "damage": 35.0, "hit": 1.2, "speed": 55.0, "range": 12.0, "radius": 14.0, "count": 1,
		"style": "yawn", "load": 0.5, "aura": {"radius": 100.0, "kind": "slow", "time": 0.6}},
	{"sprite": preload("res://assets/units/mielina.png"), "name": "Mielina", "fact": "La mielina envuelve muchos axones como el aislante de un cable. Gracias a ella, la señal salta de tramo en tramo y viaja mucho más rápido.", "role": "Relevo veloz", "description": "Una corredora acolchada que abre camino. Acelera a los aliados en una zona más amplia que la de Cafeína, pero aguanta pocos golpes.", "family": "", "letter": "Ml", "color": Color("f3e9d2"), "cost": 2,
		"hp": 340.0, "damage": 40.0, "hit": 0.8, "speed": 110.0, "range": 10.0, "radius": 13.0, "count": 1,
		"style": "dash", "load": 0.15, "aura": {"radius": 150.0, "kind": "haste", "time": 0.6}},
	{"sprite": preload("res://assets/units/sustancia_p.png"), "name": "Sustancia P", "fact": "La sustancia P es un neuropéptido que ayuda a transmitir señales de dolor. Ese aviso nos permite proteger la zona dañada.", "role": "Alarma con púas", "description": "Una centinela con traje de púas. Quien la golpea cuerpo a cuerpo queda ralentizado un momento.", "family": "", "letter": "SP", "color": Color("f3722c"), "cost": 3,
		"hp": 800.0, "damage": 50.0, "hit": 1.1, "speed": 70.0, "range": 12.0, "radius": 16.0, "count": 1,
		"style": "bash", "load": 0.4, "thorns": {"type": "slow", "time": 1.5}},
	{"sprite": preload("res://assets/units/microglia.png"), "name": "Microglía", "fact": "La microglía es la defensa del cerebro. Extiende sus brazos para vigilar el tejido y retira restos y células dañadas.", "role": "Patrulla de limpieza", "description": "Una célula guardiana que no se rinde. Cuanta más vida pierde, más rápido golpea.", "family": "", "letter": "Mg", "color": Color("e63946"), "cost": 3,
		"hp": 750.0, "damage": 60.0, "hit": 1.0, "speed": 80.0, "range": 12.0, "radius": 16.0, "count": 1,
		"style": "smash", "load": 0.3, "rage": {"max": 2.0}},
	{"sprite": preload("res://assets/units/neuropeptido_y.png"), "name": "Neuropéptido Y", "fact": "El neuropéptido Y es uno de los péptidos más abundantes del cerebro. Estimula el apetito y participa en la respuesta al estrés.", "role": "Cocina de campaña", "description": "Un cocinero robusto que acompaña al grupo. Cada vez que ataca, cura a los aliados cercanos.", "family": "", "letter": "NY", "color": Color("ffca3a"), "cost": 4,
		"hp": 1000.0, "damage": 45.0, "hit": 1.4, "speed": 55.0, "range": 12.0, "radius": 19.0, "count": 1,
		"style": "cheer", "load": 0.5, "heal": {"radius": 110.0, "amount": 45.0}},
	{"sprite": preload("res://assets/units/astrocito.png"), "name": "Astrocito", "fact": "Los astrocitos son células con forma de estrella. Retiran el glutamato sobrante de la sinapsis y ayudan a alimentar a las neuronas.", "role": "Escudo estelar", "description": "Una estrella protectora que avanza en primera línea. Su escudo reduce el daño que reciben los aliados cercanos.", "family": "glutamato", "letter": "At", "color": Color("9b5de5"), "cost": 4,
		"hp": 1100.0, "damage": 50.0, "hit": 1.4, "speed": 50.0, "range": 12.0, "radius": 19.0, "count": 1,
		"style": "bash", "load": 0.5, "aura": {"radius": 110.0, "kind": "shield", "time": 0.6}},
	{"sprite": preload("res://assets/units/kinesina.png"), "name": "Kinesina", "fact": "La kinesina es una proteína que camina. Avanza paso a paso por los raíles de la neurona, los microtúbulos, y lleva carga hacia la sinapsis.", "role": "Porteadora imparable", "description": "Avanza paso a paso con su enorme carga. Ignora a las unidades y va directa a las defensas.", "family": "", "letter": "Kn", "color": Color("c9184a"), "cost": 5,
		"hp": 2100.0, "damage": 120.0, "hit": 1.7, "speed": 45.0, "range": 12.0, "radius": 23.0, "count": 1,
		"style": "slam", "load": 0.8, "buildings_only": true},
]

# Unidades que no son carta: salen de otras (death_spawn).
const MINIS := {
	"psilocina_mini": {"sprite": preload("res://assets/units/psilocina.png"), "name": "Mini Psilocina", "family": "serotonina", "letter": "p",
		"color": Color("ff4fd8"), "cost": 0, "scale": 0.5,
		"hp": 90.0, "damage": 30.0, "hit": 0.9, "speed": 100.0, "range": 12.0, "radius": 8.0, "count": 1,
		"style": "whip", "load": 0.15},
	"araquidonia_mini": {"sprite": preload("res://assets/units/araquidonia.png"), "name": "Brote de Araquidonia", "parent": "Araquidonia", "family": "cannabinoide", "letter": "ar",
		"color": Color("52b788"), "cost": 0, "scale": 0.5,
		"hp": 150.0, "damage": 35.0, "hit": 0.9, "speed": 90.0, "range": 12.0, "radius": 9.0, "count": 1,
		"style": "whip", "load": 0.15},
	"mnemosine_mini": {"sprite": preload("res://assets/units/mnemósine.png"), "name": "Eco de Mnemósine", "parent": "Mnemósine", "family": "glutamato", "letter": "mn",
		"color": Color("ffbe0b"), "cost": 0, "scale": 0.55,
		"hp": 320.0, "damage": 45.0, "hit": 1.0, "speed": 85.0, "range": 12.0, "radius": 11.0, "count": 1,
		"style": "zap", "load": 0.2},
}


# Tamaño de un mazo del que solo se sabe cuántas cartas tiene (guardados anteriores a los mazos por tamaño).
static func deck_size_for(count: int) -> int:
	for size in DECK_SIZES:
		if count <= size:
			return size
	return 0
