# Defensa de una neurona:
#   enzyme MAO  → torreta de rayo: daño al instante, rayo grueso con destello.
#   enzyme COMT → lanzamisiles: misil que persigue al objetivo y explota al llegar.
#   gate        → compuerta de la membrana interior; dispara un rayo corto.
# Apunta girando hacia la unidad enemiga más cercana en su alcance.
extends Node2D

const Unit := preload("res://unit.gd")
const A := "res://assets/defensas/"
const TEX := {
	"MAO": [preload(A + "mao_base.png"), preload(A + "mao_canon.png"), preload(A + "mao_rota.png")],
	"COMT": [preload(A + "comt_base.png"), preload(A + "comt_canon.png"), preload(A + "comt_rota.png")],
}
const GATE_TEX := [preload(A + "gate_l.png"), preload(A + "gate_r.png"), preload(A + "gate_l_rota.png"), preload(A + "gate_r_rota.png")]
const GATE_H := 74.0         # alto de la compuerta en pantalla
const RAYO := preload(A + "rayo.png")
const IMPACTO := preload(A + "impacto.png")
const MISIL := preload(A + "misil.png")

var team := 0
var kind := "enzyme"         # enzyme | gate
var label := ""              # MAO | COMT | ""
var arena: Node2D
var radius := 28.0
var max_hp := 1400.0
var hp := 1400.0:
	set(value):   # aquí y no en step(): el invitado de una sala recibe la vida por red y no simula
		hp = value
		_life.visible = hp > 0
		_life.queue_redraw()
var damage := 50.0
var attack_range := 200.0    # px desde el centro
var attack_cooldown := 0.8   # s entre disparos

var _cd := 0.0
var _shot_to := Vector2.ZERO
var _shot_t := 0.0
var _slow_t := 0.0
var _stun_t := 0.0
var _aim := 0.0              # ángulo del cañón
var _t := 0.0
var _hit_t := 0.0            # temblor al recibir daño
var _sh := Vector2.ZERO      # desplazamiento del temblor en este dibujo
var _life := Node2D.new()    # barra de vida: capa propia para que el grupo que ataca no la tape


func _ready() -> void:
	_life.name = "Life"
	_life.z_as_relative = false
	_life.z_index = 3999     # sobre los personajes (z = su altura) y bajo los efectos (4000)
	_life.draw.connect(_draw_life)
	add_child(_life)


func weapon() -> String:
	return "missile" if label == "COMT" else "beam"


func step(delta: float) -> void:
	_t += delta
	_shot_t = maxf(_shot_t - delta, 0.0)
	_slow_t = maxf(_slow_t - delta, 0.0)
	_stun_t = maxf(_stun_t - delta, 0.0)
	_hit_t = maxf(_hit_t - delta, 0.0)
	queue_redraw()
	if hp <= 0 or _stun_t > 0:
		return
	_cd = maxf(_cd - delta * (0.6 if _slow_t > 0 else 1.0), 0.0)
	var target: Node2D = null
	for u in arena.enemy_units(team):
		var d := position.distance_to(u.position)
		if d <= attack_range and (target == null or d < position.distance_to(target.position)):
			target = u
	var want := _aim + sin(_t) * 0.01                     # en reposo, deriva suave
	if target:
		want = (target.position - position).angle()
	_aim = lerp_angle(_aim, want, minf(delta * 10.0, 1.0))
	if target == null or _cd > 0.0:
		return
	arena.sound.play_event("attack", weapon())
	_cd = attack_cooldown
	var muzzle := position + Vector2.from_angle(_aim) * (radius + 6)
	if weapon() == "missile" and kind == "enzyme":
		var col: Color = Unit.TEAM[team]
		var d := {"damage": damage, "style": "missile",
			"projectile": {"speed": 420.0, "color": col, "size": 5.0, "trail": true, "sprite": MISIL}}
		arena.launch_projectile(team, d, target, muzzle)
	else:
		target.take_damage(damage)
		_shot_to = arena.Unit.seen(target) + Vector2(0, -15) - position
		_shot_t = 0.15


func apply_buff(kind_: String, time: float) -> void:
	if kind_ == "slow":
		_slow_t = maxf(_slow_t, time)
	elif kind_ == "stun":
		_stun_t = maxf(_stun_t, time)


func take_damage(amount: float) -> void:
	var was_alive := hp > 0
	hp = maxf(hp - amount, 0.0)
	if not was_alive:
		return
	_hit_t = 0.15
	var side := "bien" if team == 1 else "mal"   # bien = favorece al jugador (team 0)
	if hp <= 0:
		arena.sound.play_event("gate" if kind == "gate" else "destroy", side)
		arena.react_to_fall(self)
	else:   # rival: más agudo según cae (vas ganando); propia: más grave (defiéndela)
		var lost := 1.0 - hp / max_hp
		arena.sound.play_event("tower_hit", side, 1.0 + 0.7 * lost if team == 1 else 0.9 - 0.3 * lost)


# Arte del escenario:. Las zonas blancas las tiñe team_tint.gdshader.
func _draw() -> void:
	var col: Color = Unit.TEAM[team]
	_sh = Vector2(sin(_t * 90.0) * 3.0 * _hit_t / 0.15, 0) if hp > 0 else Vector2.ZERO   # temblor del golpe
	draw_set_transform(_sh)
	_life.position = _sh
	if kind == "gate":
		_draw_gate(col)
		return
	var tex: Array = TEX[label]
	var base: Texture2D = tex[0]
	var k := radius * 2.9 / base.get_width()                     # escala del arte al tamaño de juego
	var bsize := base.get_size() * k
	if hp <= 0:
		draw_texture_rect(tex[2], Rect2(-bsize / 2, bsize), false, Color(0.6, 0.6, 0.65))
		return
	draw_arc(Vector2.ZERO, attack_range, 0, TAU, 64, col * Color(1, 1, 1, 0.06), 1)   # alcance
	draw_set_transform(_sh + Vector2(0, bsize.y * 0.35), 0, Vector2(1, 0.4))                 # sombra
	draw_circle(Vector2.ZERO, bsize.x * 0.45, Color(0, 0, 0, 0.45))
	draw_set_transform(_sh + Vector2.ZERO)
	draw_texture_rect(base, Rect2(-bsize / 2, bsize), false)
	var charge := 1.0 - _cd / attack_cooldown                                        # anillo de carga
	draw_arc(Vector2.ZERO, bsize.x * 0.58, -PI / 2, -PI / 2 + TAU * charge, 40, col * Color(1, 1, 1, 0.7), 2.5)
	# cañón: gira sobre su extremo izquierdo; retrocede un poco al disparar
	var canon: Texture2D = tex[1]
	var csize := canon.get_size() * k * 0.85
	var recoil := 6.0 if _cd > attack_cooldown - 0.12 else 0.0
	draw_set_transform(_sh + Vector2(0, -bsize.y * 0.08), _aim)
	draw_texture_rect(canon, Rect2(Vector2(-csize.x * 0.18 - recoil, -csize.y / 2), csize), false)
	draw_set_transform(_sh + Vector2.ZERO)
	if _shot_t > 0:   # rayo estirado del cañón al objetivo + impacto
		var a := _shot_t / 0.15
		var from := Vector2(0, -bsize.y * 0.08) + Vector2.from_angle(_aim) * csize.x * 0.8
		var v := _shot_to - from
		draw_line(from, _shot_to, col * Color(1, 1, 1, 0.35 * a), 24 * a + 8)
		draw_set_transform(_sh + from, v.angle())
		draw_texture_rect(RAYO, Rect2(0, -10 * a - 4, v.length(), 20 * a + 8), false, Color(1, 1, 1, a))
		draw_set_transform(_sh + Vector2.ZERO)
		draw_line(from, _shot_to, Color(1, 1, 1, 0.9 * a), 3 * a + 1)
		var isz := Vector2.ONE * (24 + 20 * (1 - a))
		draw_texture_rect(IMPACTO, Rect2(_shot_to - isz / 2, isz), false, Color(1, 1, 1, a))
	var badge := Rect2(-31, bsize.y * 0.5 + 21, 62, 24)
	draw_rect(badge, Color("120525"))
	draw_rect(badge, col, false, 2)
	draw_string(ThemeDB.fallback_font, badge.position + Vector2(0, 18), label,
		HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 18, Color.WHITE)


func _draw_gate(col: Color) -> void:
	var tl: Texture2D = GATE_TEX[0 if hp > 0 else 2]
	var tr: Texture2D = GATE_TEX[1 if hp > 0 else 3]
	var k := GATE_H / tl.get_height()
	var size := tl.get_size() * k
	var gap := 2.0 if hp > 0 else 26.0
	draw_texture_rect(tl, Rect2(Vector2(-gap - size.x, -size.y / 2), size), false, Color.WHITE if hp > 0 else Color(0.6, 0.6, 0.65))
	draw_texture_rect(tr, Rect2(Vector2(gap, -size.y / 2), size), false, Color.WHITE if hp > 0 else Color(0.6, 0.6, 0.65))
	if hp <= 0:
		return
	draw_arc(Vector2.ZERO, attack_range, 0, TAU, 64, col * Color(1, 1, 1, 0.06), 1)
	if _shot_t > 0:
		var a := _shot_t / 0.15
		draw_set_transform(_sh + Vector2.ZERO, _shot_to.angle())
		draw_texture_rect(RAYO, Rect2(0, -8 * a - 3, _shot_to.length(), 16 * a + 6), false, Color(1, 1, 1, a))
		draw_set_transform(_sh + Vector2.ZERO)


# Mitad de la altura del dibujo de la defensa: la barra va justo fuera de él.
func half_height() -> float:
	if kind == "gate":
		return GATE_H * 0.5
	var base: Texture2D = TEX[label][0]
	return radius * 1.45 * base.get_height() / base.get_width()


func _draw_life() -> void:
	var w := radius * 2.2
	var bar := Rect2(-w / 2, half_height() + 6 if team == 0 else -half_height() - 12, w, 6)
	_life.draw_rect(bar.grow(2), Color("120525"))   # fondo opaco: se lee sobre cualquier personaje
	bar.size.x *= hp / max_hp
	_life.draw_rect(bar, Unit.TEAM[team])
