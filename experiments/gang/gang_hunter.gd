extends "res://scripts/hunter.gd"
## Prototype Hunter: sees longer lines from further away, and can grab the tail of the line.
## A chicken that hides leaves its gang outside: he then goes for the gang.

const RANGE_PER_ANIMAL := 0.7
const MAX_RANGE := 14.0
const GRAB_DIST := 1.0

func notice_range() -> float:
	return minf(MAX_RANGE, VIEW_RANGE + RANGE_PER_ANIMAL * main.gang.size())

func _sees(at: Vector3, max_range: float) -> bool:
	return _flat_dist(at) <= max_range \
		and not main.is_hidden_from(Vector2(global_position.x, global_position.z), Vector2(at.x, at.z)) \
		and world_los(at)

## Nearest thing worth chasing that he can see: the chicken or any animal in its line. INF vector if none.
func target(max_range: float) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	var options: Array[Vector3] = [player.global_position]
	for a in main.gang:
		options.append(a.global_position)
	for at in options:
		var d := _flat_dist(at)
		if d < best_d and _sees(at, max_range):
			best_d = d
			best = at
	return best

func can_see_player(max_range: float) -> bool:
	return target(max_range) != Vector3.INF

func can_notice() -> bool:
	if not player.is_catchable():
		return false
	var at := target(notice_range())
	if at == Vector3.INF:
		return false
	var to := (at - global_position) * Vector3(1, 0, 1)
	return Vector3(sin(_yaw), 0.0, cos(_yaw)).dot(to.normalized()) >= cos(VIEW_HALF_ANGLE)

func _do_chase(delta: float) -> void:
	var at := target(CHASE_VIEW_RANGE)
	if at != Vector3.INF:
		_last_seen = at
		_lost_t = 0.0
	else:
		_lost_t += delta
	if _t >= GIVE_UP_TIME or _lost_t >= LOST_SIGHT_TIME or not player.is_catchable():
		_set_state(State.GAVE_UP)
		return
	if catch_enabled:
		if _flat_dist(player.global_position) < CATCH_DIST and _sees(player.global_position, CATCH_DIST):
			if player.get_caught(global_position):
				_set_state(State.LAUGH)
				return
		for i in main.gang.size():
			if _flat_dist(main.gang[i].global_position) < GRAB_DIST:
				main.scatter_from(i)
				_set_state(State.LAUGH)
				return
	_walk(_last_seen, CHASE_SPEED, delta)
