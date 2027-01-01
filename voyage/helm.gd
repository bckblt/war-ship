extends RefCounted
## Bot ships use the same rig, trim, anchor and rate-limited helm as the player.

const Battle := preload("res://combat/combat_test.gd")


static func spawn(battle: Battle, node_name: String, tier: int, id: StringName, start: Vector2, yaw: float) -> BaseShip:
	var ship := load(ShipSwitcherHUD.SHIPS[tier].scene).instantiate() as BaseShip
	ship.name = node_name
	ship.get_node("ChaseCamera").free()
	var mast := Marker3D.new()
	mast.name = "TagAnchor"
	mast.position = Vector3.UP * 38.0
	ship.add_child(mast)
	ship.set_meta(&"combat_id", id)
	ship.position = battle.to_local(Vector3(start.x, battle.player.ocean.global_position.y - 1.0, start.y))
	ship.rotation.y = yaw
	ShipSwitcherHUD.configure_sailing(ship, tier)
	battle.add_child(ship)
	ship.use_external_helm()
	return ship


static func xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func bow_of(ship: BaseShip) -> Vector2:
	return xz(ShipAxes.forward_of(ship.global_transform)).normalized()


static func wind_at(ship: BaseShip) -> Vector2:
	return ship.ocean.weather.get_wind_velocity(xz(ship.global_position)).normalized()


static func steer(ship: BaseShip, offset: Vector2, stage: int, delta: float) -> float:
	var sails := ship.sail_controller as Battle.StagedSails
	if sails.target_stage != stage:
		sails.step_stage(signi(stage - sails.target_stage))

	var forward := ShipAxes.forward_of(ship.global_transform)
	var bow := Vector2(forward.x, forward.z)
	var motion := Vector2(ship.linear_velocity.x, ship.linear_velocity.z)
	var drift := clampf(rad_to_deg(bow.angle_to(motion)), -24.0, 24.0)
	var error_deg := rad_to_deg(bow.angle_to(offset)) - drift * smoothstep(0.3, 1.2, motion.length())
	# Positive helm turns to starboard, i.e. negative world Y angular velocity.
	var rudder := ship.rudder_controller
	var goal := clampf(2.0 * error_deg + 5.0 * rad_to_deg(ship.angular_velocity.y),
		-rudder.max_angle_deg, rudder.max_angle_deg)
	var difference := goal - rudder.angle_deg
	rudder.steer = signf(difference) if absf(difference) > 0.4 else 0.0
	rudder.advance(delta)
	return error_deg
