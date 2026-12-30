# Solo el anfitrión resuelve la pareja. Las marcas viajan como efectos visuales normales.
extends RefCounted

const Fx = preload("res://nmda_fx.gd")
const Unit = preload("res://unit.gd")
const RANGE := 140.0
var marks := {}  # unidad -> {effect, cast}. Las dos víctimas del rayo comparten cast.


func advance(delta: float) -> void:
	for victim in marks.keys():
		var mark: Dictionary = marks[victim]
		var effect: Dictionary = mark.effect
		# La animación avanza al final del fotograma. La ventana se mide entre impactos.
		mark.age += delta
		if not is_instance_valid(victim) or victim.hp <= 0 or mark.age > Fx.WINDOW:
			effect.t = effect.dur
			marks.erase(victim)
		else:
			effect.pos = Unit.seen(victim)


func _clear(victim: Node2D) -> void:
	if marks.has(victim):
		var effect: Dictionary = marks[victim].effect
		effect.t = effect.dur
		marks.erase(victim)


func resolve(arena: Node, card: Dictionary, team: int, victims: Array, at: Vector2, mult: float) -> void:
	var name: String = card.get("name", "")
	if name not in ["Glutamato", "Glicina", "D-Serina"]:
		return
	var glu := name == "Glutamato"
	var cast := {}
	if glu:
		cast = {"victims": victims, "at": at, "damage": card.damage * mult, "stun": card.buff.time}
	for victim in victims:
		if victim not in arena.units or victim.team == team:
			continue
		var previous: Dictionary = marks.get(victim, {})
		if not previous.is_empty() and previous.effect.team == team and previous.effect.glu != glu:
			var ray: Dictionary = cast if glu else previous.cast
			_clear(victim)
			for other in ray.victims:
				if is_instance_valid(other) and marks.has(other) and is_same(marks[other].cast, ray):
					_clear(other)
			_jump(arena, team, victim, ray)
			if glu:
				return  # el mismo ataque no puede dar dos saltos
		else:
			_clear(victim)
			arena.add_fx("nmda_key", Unit.seen(victim), Vector2.ZERO, Color.WHITE, 0, Fx.WINDOW)
			var effect: Dictionary = arena.fx.back()
			effect.team = team
			effect.glu = glu
			marks[victim] = {"age": 0.0, "effect": effect, "cast": cast}


func _jump(arena: Node, team: int, origin: Node2D, ray: Dictionary) -> void:
	var third: Node2D
	var distance := RANGE
	if ray.victims.size() == 2:
		for candidate in arena.enemy_units(team):
			if candidate in ray.victims:
				continue
			var d: float = candidate.position.distance_to(ray.at)
			if d <= distance:
				third = candidate
				distance = d
	if third and arena.synergies.stopped(arena, ray.victims):
		third = null
	var start := Unit.seen(origin)
	var finish := Unit.seen(third) if third else start
	arena.add_fx("nmda", start, finish, Fx.VIOLET, 0, Fx.FLASH)
	if third:
		arena.meet("nmda", team)
		if not arena.synergies.feed(arena, third, start):
			third.take_damage(ray.damage)
			third.apply_buff("stun", ray.stun)
	arena.synergies.breathe(arena, team, origin)
