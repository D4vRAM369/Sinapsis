# Cuatro sinergias entre cartas. Solo el anfitrión las resuelve; las señales viajan como efectos.
# Fuerza media, a propósito.
extends RefCounted

const Unit = preload("res://unit.gd")
const ECHO_LIFE := 1.5     # vida del eco que refuerza Neurotrofina
const ROXY_GUARD := 2.0    # s sin poder ser aturdido por Roxy tras estar junto a Naloxono
const GAS_HASTE := 3.0     # s de prisa del gas, al andar y al golpear
const GLU_FOOD := 30.0    # vida que da a Astrocito cada rayo de Glutamato
const GAS_RANGE := 140.0   # desde el rival que recibió las dos llaves

var shown := []   # [efecto, unidad]: la señal acompaña a quien recibe el efecto


func advance() -> void:
	shown = shown.filter(func(s): return s[0].t < s[0].dur and is_instance_valid(s[1]))
	for s in shown:
		s[0].pos = Unit.seen(s[1])


func _show(arena: Node, kind: String, unit: Node2D, from: Vector2, dur: float) -> void:
	arena.add_fx(kind, Unit.seen(unit), from, Color.WHITE, 0, dur)
	shown.append([arena.fx.back(), unit])


# Astrocito × Glutamato: el rayo que llega a Astrocito acaba en él. Recorta `victims`.
func stop_ray(arena: Node, card: Dictionary, victims: Array) -> void:
	if card.get("name") != "Glutamato":
		return
	for i in victims.size() - 1:
		if victims[i] in arena.units and victims[i].data.name == "Astrocito":
			victims.resize(i + 1)
			return


# El mismo límite para el salto de la descarga NMDA. Devuelve si el rayo ya había acabado en Astrocito.
func stopped(arena: Node, victims: Array) -> bool:
	for v in victims:
		if is_instance_valid(v) and v in arena.units and v.data.name == "Astrocito":
			return true
	return false


# El glutamato alimenta a Astrocito: ni daño ni aturdimiento. Devuelve si el rayo era para él.
func feed(arena: Node, unit: Node2D, from: Vector2) -> bool:
	if unit not in arena.units or unit.data.name != "Astrocito":
		return false
	unit.heal(GLU_FOOD)
	arena.meet("captacion", unit.team)
	_show(arena, "captacion", unit, from, 0.9)
	return true


# Naloxono × Roxy: quien pasa junto a Naloxono conserva la protección al alejarse.
func protect(source: Node2D, ally: Node2D) -> void:
	if source.data.get("name") == "Naloxono":
		ally.roxy_guard_t = ROXY_GUARD


func blocks_stun(arena: Node, card: Dictionary, victim: Node2D, from: Vector2) -> bool:
	if card.get("name") != "Roxy" or victim not in arena.units or victim.roxy_guard_t <= 0:
		return false
	arena.meet("desalojo", victim.team)
	_show(arena, "desalojo", victim, from, 0.9)
	return true


# Neurotrofina + Mnemósine: un eco nace reforzado si Neurotrofina sigue viva, esté donde esté.
func remember(arena: Node, fallen: Node2D, echo: Node2D) -> void:
	if fallen.data.get("name") != "Mnemósine":
		return
	for u in arena.units:
		if u.team == fallen.team and u.hp > 0 and not u.bound and u.data.get("name") == "Neurotrofina":
			echo.max_hp *= ECHO_LIFE
			echo.hp = echo.max_hp
			arena.meet("recuerdo", fallen.team)
			_show(arena, "recuerdo", echo, Unit.seen(u), 1.2)
			return


# Glutamato + Óxido Nítrico: al abrirse la puerta NMDA, los aliados cercanos andan y golpean más deprisa.
func breathe(arena: Node, team: int, origin: Node2D) -> void:
	var own: Array = arena.units.filter(func(u): return u.team == team and u.hp > 0 and not u.bound)
	var gas := own.filter(func(u): return u.data.get("name") == "Óxido Nítrico")
	if gas.is_empty():
		return
	for ally in own:
		if ally.position.distance_to(origin.position) <= GAS_RANGE:
			arena.meet("gas", team)
			ally.apply_status("haste", GAS_HASTE, null)
			ally.gas_t = GAS_HASTE
			_show(arena, "gas", ally, Unit.seen(gas[0]), 0.9)   # el gas sale de él, no del rival
