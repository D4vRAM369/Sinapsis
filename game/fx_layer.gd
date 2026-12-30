# Capa por encima de las unidades: dibuja proyectiles y efectos de golpe que guarda la arena.
extends Node2D

const SynergyFx = preload("res://synergy_fx.gd")
const IdeaFx = preload("res://idea_fx.gd")
const NmdaFx = preload("res://nmda_fx.gd")
const IMPACTO := preload("res://assets/defensas/impacto.png")
const CHISPA := preload("res://assets/defensas/chispa.png")

# ataques 1,5× más grandes que su tamaño de datos, a juego con los personajes.
# Solo dibujo: el alcance y el área de golpe siguen en cards.gd.
const ATTACK_SCALE := 1.5

var arena: Node2D


static func projectile_radius(spec: Dictionary) -> float:
	return spec.size * ATTACK_SCALE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for u in arena.units:   # hilos de luz del vínculo de Amy
		if u._bond_t > 0 and is_instance_valid(u._bond_src):
			var c: Color = u._bond_src.color * Color(1, 1, 1, 0.5)
			draw_line(arena.Unit.seen(u) + Vector2(0, -20), arena.Unit.seen(u._bond_src) + Vector2(0, -20), c, 2)
	for u in arena.units:   # eco reforzado: el aro dorado dura toda su vida, también en salas
		if u.data.name == "Eco de Mnemósine" and u.max_hp > u.data.hp:
			draw_arc(arena.Unit.seen(u) + Vector2(0, -38), 42, 0, TAU, 40, IdeaFx.GOLD, 3, true)
	for p in arena.projectiles:
		var c: Color = p.data.projectile.color
		if p.data.projectile.get("rainbow", false):
			c = Color.from_hsv(fmod(p.t * 3.0, 1.0), 0.6, 1.0)
		var sz := projectile_radius(p.data.projectile)
		for i in p.trail.size():   # estela
			draw_circle(p.trail[i], sz * (0.3 + 0.7 * i / maxf(p.trail.size(), 1)), c * Color(1, 1, 1, 0.25))
		var spr: Texture2D = p.data.projectile.get("sprite")
		if spr:   # proyectil con arte (misil): orientado según su dirección de vuelo
			var dir: Vector2 = p.pos - (p.trail[p.trail.size() - 2] if p.trail.size() > 1 else p.from)
			var ssz := spr.get_size() * (26.0 * ATTACK_SCALE / spr.get_width())
			if p.data.get("style") == "missile":
				draw_circle(p.pos, sz * 3.2, c * Color(1, 1, 1, 0.25))
			draw_set_transform(p.pos, dir.angle())
			draw_texture_rect(spr, Rect2(-ssz / 2, ssz), false, c.lightened(0.3))
			draw_set_transform(Vector2.ZERO)
			continue
		draw_circle(p.pos, sz * 1.8, c * Color(1, 1, 1, 0.3))
		draw_circle(p.pos, sz, c)
		draw_circle(p.pos, sz * 0.45, Color.WHITE)
	for f in arena.fx:
		var k: float = f.t / f.dur            # 0 → 1 a lo largo del efecto
		var c: Color = f.col * Color(1, 1, 1, 1.0 - k)
		match f.kind:
			"wake_clock", "gaba_brake":
				SynergyFx.draw(self, f.kind, f.pos + Vector2.UP * 98, k)
			"captacion", "desalojo", "recuerdo", "gas":
				IdeaFx.live(self, f.kind, f.pos, f.to, k)
			"nmda_key", "nmda":
				var linked: bool = f.kind == "nmda"
				draw_set_transform(f.pos + Vector2.UP * 20)
				NmdaFx.paint(self, "Glutamato" if f.get("glu", false) else "Glicina", f.t, linked, f.to - f.pos if linked else Vector2.ZERO)
				draw_set_transform(Vector2.ZERO)
			"arc":      # latigazo: curva del atacante al objetivo
				var mid: Vector2 = (f.pos + f.to) / 2 + Vector2(0, -40)
				var pts := PackedVector2Array()
				for i in 9:
					var s := i / 8.0
					pts.append(f.pos.lerp(mid, s).lerp(mid.lerp(f.to, s), s))
				draw_polyline(pts, c, (5.0 * (1.0 - k) + 1.0) * ATTACK_SCALE)
			"bolt":     # rayo en zigzag
				var pts := PackedVector2Array([f.pos])
				for i in range(1, 6):
					pts.append(f.pos.lerp(f.to, i / 6.0) + Vector2(randf_range(-9, 9), randf_range(-9, 9)))
				pts.append(f.to)
				draw_polyline(pts, c * Color(1, 1, 1, 0.35), 9.0)   # halo
				draw_polyline(pts, c, 3.0 * ATTACK_SCALE)
				draw_polyline(pts, Color(1, 1, 1, 1.0 - k), 1.5)
			"signal":   # receptor → marcador: el impulso viaja por un axón ondulado
				var head := minf(k / 0.75, 1.0)
				var pts := PackedVector2Array()
				for i in 25:
					var s := head * i / 24.0
					pts.append(_axon(f.pos, f.to, s))
				if pts.size() > 1:
					draw_polyline(pts, f.col * Color(1, 1, 1, 0.6 * (1.0 - k * 0.5)), 9.0)
					draw_polyline(pts, Color(1, 1, 1, 0.8 * (1.0 - k * 0.5)), 3.0)
				var tip := _axon(f.pos, f.to, head)
				draw_circle(tip, 16.0, f.col * Color(1, 1, 1, 0.35))
				draw_circle(tip, 8.0, f.col.lightened(0.4))
				draw_circle(tip, 3.5, Color.WHITE)
				if k > 0.75:   # llega: el marcador late
					var a := (k - 0.75) / 0.25
					draw_arc(f.to, 18.0 + 30.0 * a, 0, TAU, 32, f.col * Color(1, 1, 1, 1.0 - a), 4.0)
			"ring", "wave", "heal", "burst":   # anillos en el suelo (perspectiva: aplastados en y)
				draw_set_transform(f.pos, 0, Vector2(1, 0.55))
				var r: float = f.r * (0.4 + 0.6 * k)
				if f.kind == "burst":
					for j in 6:
						draw_arc(Vector2.ZERO, r - j * 4, 0, TAU, 32, Color.from_hsv(fmod(j / 6.0 + f.t * 2, 1), 0.8, 1, 1 - k), 3)
				else:
					draw_circle(Vector2.ZERO, r, c * Color(1, 1, 1, 0.25))
					draw_arc(Vector2.ZERO, r, 0, TAU, 40, c, 4.0 if f.kind == "wave" else 2.5)
				draw_set_transform(Vector2.ZERO)
				if f.kind == "heal":
					for j in 4:
						var a: float = j * TAU / 4 + f.t * 3
						var q: Vector2 = f.pos + Vector2(cos(a), sin(a) * 0.55) * r - Vector2(0, 20 * k)
						draw_line(q - Vector2(5, 0), q + Vector2(5, 0), c, 3)
						draw_line(q - Vector2(0, 5), q + Vector2(0, 5), c, 3)
			"aura":     # pulso fino de aura en el suelo
				draw_set_transform(f.pos, 0, Vector2(1, 0.55))
				draw_arc(Vector2.ZERO, f.r * (0.85 + 0.15 * k), 0, TAU, 48, f.col * Color(1, 1, 1, 0.35 * (1.0 - k)), 2)
				draw_set_transform(Vector2.ZERO)
			"portal":   # espiral de portal
				for j in 3:
					var rr: float = f.r * (1.0 - k) * (1.0 - j * 0.25)
					draw_arc(f.pos + Vector2(0, -20), rr, f.t * 12 + j, f.t * 12 + j + PI * 1.4, 16, c, 3)
			"impact", "spark":   # arte: estallido de impacto / chispa de activación de receptor
				var tex: Texture2D = IMPACTO if f.kind == "impact" else CHISPA
				var r2: float = f.r * (0.6 + 0.8 * k)
				draw_set_transform(f.pos + Vector2(0, -12), f.t * 3.0 if f.kind == "spark" else 0.0)
				draw_texture_rect(tex, Rect2(-Vector2.ONE * r2, Vector2.ONE * r2 * 2), false, c.lightened(0.4))
				draw_set_transform(Vector2.ZERO)
			"poof":     # muerte: chispas de su color que salen y suben mientras se apagan
				for j in 8:
					var a: float = j * TAU / 8 + 0.4
					var q: Vector2 = f.pos + Vector2(cos(a), sin(a) * 0.6) * f.r * (0.3 + k) - Vector2(0, 18 + 26 * k)
					draw_circle(q, 5.0 * (1.0 - k) + 1.0, c)
				draw_circle(f.pos - Vector2(0, 18), f.r * 0.6 * (1.0 - k), Color(1, 1, 1, 0.5 * (1.0 - k)))
			"crescent": # media luna de Melatonina
				draw_arc(f.pos + Vector2(0, -20), 22 + 10 * k, -PI * 0.85, -PI * 0.15, 16, c, 6)
	if arena.result == "" and arena.tutorial >= 0:
		arena.draw_tutorial(self)
	arena.draw_notice(self)


# Punto s (0-1) del camino del destello: recta del receptor al marcador con una onda lateral.
static func _axon(from: Vector2, to: Vector2, s: float) -> Vector2:
	var normal := (to - from).orthogonal().normalized()
	return from.lerp(to, s) + normal * sin(s * TAU * 2.0) * 22.0 * (1.0 - s)
