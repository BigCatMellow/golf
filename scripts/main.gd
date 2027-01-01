extends Node3D

const ClubHingeScript = preload("res://scripts/hinge.gd")
const BALL_RADIUS := 0.085
const BALL_START := Vector3(0, BALL_RADIUS + 0.015, 0)
const PIVOT := Vector3(-0.48, 0.92, 0.10)
const CLUB_LENGTH := 0.88
const CONTACT_RADIUS := 0.16

var hinge = ClubHingeScript.new()
var hand_angle: float = -0.85
var hand_speed: float = 0.0
var club_angle: float = -0.85
var previous_head: Vector3 = Vector3.ZERO
var dragging := false
var mouse_position: Vector2
var swing_consumed := false
var ball: RigidBody3D
var shaft: MeshInstance3D
var head: MeshInstance3D
var hud: Label
var status: Label
var shot_count := 0
var last_speed := 0.0
var last_spin := 0.0
var last_launch := 0.0

func _ready() -> void:
    _make_environment()
    _make_club()
    _make_ball()
    _make_ui()
    mouse_position = get_viewport().get_visible_rect().size * 0.5
    previous_head = _clubhead_position(club_angle)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        dragging = event.pressed
        if event.pressed:
            mouse_position = event.position
    elif event is InputEventMouseMotion and dragging:
        mouse_position = event.position
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_R:
            _reset_ball()
        elif event.keycode == KEY_SPACE:
            hinge.reset()
            hand_angle = -0.85
            hand_speed = 0.0
            swing_consumed = false

func _physics_process(delta: float) -> void:
    var previous_angle := hand_angle
    if dragging:
        var bounds := get_viewport().get_visible_rect().size
        var normalized := clampf((mouse_position.x / maxf(bounds.x, 1.0)) * 2.0 - 1.0, -1.0, 1.0)
        var desired := -0.30 + normalized * 1.45
        hand_angle = move_toward(hand_angle, desired, 12.0 * delta)
    else:
        hand_angle = move_toward(hand_angle, -0.85, 1.4 * delta)
    hand_speed = (hand_angle - previous_angle) / maxf(delta, 0.0001)
    club_angle = hinge.step(delta, hand_angle, hand_speed)
    _update_club()
    var current_head := _clubhead_position(club_angle)
    var head_velocity := (current_head - previous_head) / maxf(delta, 0.0001)
    if not swing_consumed and ball.freeze and current_head.distance_to(ball.global_position) < CONTACT_RADIUS:
        # Ball speed is derived from the moving clubhead, not a power meter.
        if head_velocity.x > 0.65:
            _strike(head_velocity)
    previous_head = current_head
    if not ball.freeze and ball.linear_velocity.length() < 0.12 and ball.global_position.y < 0.24:
        ball.sleeping = false
    _update_ui()

func _strike(club_velocity: Vector3) -> void:
    swing_consumed = true
    ball.freeze = false
    ball.sleeping = false
    # Face error is deliberately modest; later versions should use a full 3D face model.
    var path_error := clampf((club_angle - hand_angle) * 0.21, -0.28, 0.28)
    var speed := clampf(club_velocity.x * 2.4, 1.0, 40.0)
    var launch := deg_to_rad(18.0 + clampf(hinge.angle * 8.0, -8.0, 8.0))
    var direction := Vector3(sin(path_error), sin(launch), -cos(path_error)).normalized()
    # This is an intentional arcade impulse, with a small visible hook/slice component.
    ball.linear_velocity = direction * speed
    ball.angular_velocity = Vector3(5.0, 0, path_error * 22.0)
    last_speed = speed
    last_spin = path_error
    last_launch = rad_to_deg(launch)
    shot_count += 1

func _reset_ball() -> void:
    ball.freeze = true
    ball.linear_velocity = Vector3.ZERO
    ball.angular_velocity = Vector3.ZERO
    ball.global_position = BALL_START
    ball.rotation = Vector3.ZERO
    swing_consumed = false
    hinge.reset()
    hand_angle = -0.85
    club_angle = hand_angle
    previous_head = _clubhead_position(club_angle)

func _clubhead_position(angle: float) -> Vector3:
    return PIVOT + Vector3(sin(angle) * CLUB_LENGTH, -cos(angle) * CLUB_LENGTH, 0)

func _update_club() -> void:
    var tip := _clubhead_position(club_angle)
    var midpoint := (PIVOT + tip) * 0.5
    shaft.position = midpoint
    shaft.quaternion = Quaternion(Vector3.UP, (tip - PIVOT).normalized())
    head.position = tip

func _make_environment() -> void:
    var ground := StaticBody3D.new()
    ground.name = "DrivingRange"
    add_child(ground)
    var ground_mesh := MeshInstance3D.new()
    var plane := BoxMesh.new()
    plane.size = Vector3(180, 0.15, 220)
    ground_mesh.mesh = plane
    ground_mesh.position = Vector3(0, -0.075, -100)
    ground_mesh.material_override = _material(Color(0.20, 0.39, 0.22))
    ground.add_child(ground_mesh)
    var collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = plane.size
    collision.shape = ground_shape
    collision.position = ground_mesh.position
    ground.add_child(collision)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-55, 35, 0)
    light.light_energy = 1.5
    add_child(light)
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.69, 0.83, 0.92)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.82, 0.85, 0.89)
    env.ambient_light_energy = 0.9
    environment.environment = env
    add_child(environment)
    var camera := Camera3D.new()
    camera.position = Vector3(0.2, 1.7, 5.5)
    camera.look_at(Vector3(0, 0.4, -2.5), Vector3.UP)
    camera.fov = 60
    camera.current = true
    add_child(camera)
    for distance in [10, 25, 50, 75, 100]:
        var target := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = float(distance) / 14.0
        mesh.bottom_radius = mesh.top_radius
        mesh.height = 0.012
        target.mesh = mesh
        target.position = Vector3(0, 0.012, -float(distance))
        target.material_override = _material(Color(0.75, 0.78, 0.54))
        add_child(target)

func _make_club() -> void:
    var grip := MeshInstance3D.new()
    var grip_mesh := SphereMesh.new()
    grip_mesh.radius = 0.085
    grip_mesh.height = 0.17
    grip.mesh = grip_mesh
    grip.position = PIVOT
    grip.material_override = _material(Color(0.93, 0.75, 0.45))
    add_child(grip)
    shaft = MeshInstance3D.new()
    var shaft_mesh := CylinderMesh.new()
    shaft_mesh.top_radius = 0.018
    shaft_mesh.bottom_radius = 0.018
    shaft_mesh.height = CLUB_LENGTH
    shaft.mesh = shaft_mesh
    shaft.material_override = _material(Color(0.75, 0.78, 0.82))
    add_child(shaft)
    head = MeshInstance3D.new()
    var head_mesh := BoxMesh.new()
    head_mesh.size = Vector3(0.22, 0.09, 0.16)
    head.mesh = head_mesh
    head.material_override = _material(Color(0.20, 0.24, 0.29))
    add_child(head)
    _update_club()

func _make_ball() -> void:
    ball = RigidBody3D.new()
    ball.name = "GolfBall"
    ball.mass = 0.0459
    ball.freeze = true
    ball.continuous_cd = true
    ball.linear_damp = 0.10
    ball.angular_damp = 0.3
    ball.position = BALL_START
    add_child(ball)
    var visual := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = BALL_RADIUS
    sphere.height = BALL_RADIUS * 2.0
    visual.mesh = sphere
    visual.material_override = _material(Color.WHITE)
    ball.add_child(visual)
    var collider := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = BALL_RADIUS
    collider.shape = shape
    ball.add_child(collider)
    var material := PhysicsMaterial.new()
    material.bounce = 0.40
    material.friction = 0.65
    ball.physics_material_override = material

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(22, 20)
    hud.add_theme_font_size_override("font_size", 20)
    layer.add_child(hud)
    status = Label.new()
    status.position = Vector2(22, 160)
    status.add_theme_font_size_override("font_size", 17)
    layer.add_child(status)
    var help := Label.new()
    help.text = "HOLD LEFT MOUSE + SWING HORIZONTALLY   |   R RESET BALL   |   SPACE RESET CLUB"
    help.position = Vector2(22, 670)
    help.add_theme_font_size_override("font_size", 15)
    layer.add_child(help)

func _update_ui() -> void:
    hud.text = "HINGE GOLF LAB   |   Shots: %d\nHand speed: %.2f rad/s\nWrist lag: %.1f degrees\nClub angle: %.1f degrees\nLast launch: %.1f degrees\nLast ball speed: %.1f m/s" % [shot_count, hand_speed, rad_to_deg(hinge.angle), rad_to_deg(club_angle), last_launch, last_speed]
    status.text = "DRAG MOUSE LEFT FOR BACKSWING, THEN RIGHT TO RELEASE\nBall position: %.1f m forward   |   lateral: %.1f m" % [-ball.global_position.z, ball.global_position.x]

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.9
    return mat
