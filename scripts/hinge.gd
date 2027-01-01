extends RefCounted
class_name ClubHinge

# Independent angular spring: hands lead; clubhead trails and catches up.
var angle: float = 0.0
var velocity: float = 0.0
var stiffness: float = 80.0
var damping: float = 9.0
var inertia: float = 1.0
var max_angle: float = 1.45
var release_gain: float = 0.16

func step(delta: float, hand_angle: float, hand_angular_velocity: float) -> float:
    # The inertia-generated lag is opposite the hands' angular velocity.
    var target := clampf(-hand_angular_velocity * release_gain, -0.9, 0.9)
    var angular_accel := (stiffness * (target - angle) - damping * velocity) / inertia
    velocity += angular_accel * delta
    angle = clampf(angle + velocity * delta, -max_angle, max_angle)
    if absf(angle) >= max_angle and signf(velocity) == signf(angle):
        velocity = 0.0
    return hand_angle + angle

func reset() -> void:
    angle = 0.0
    velocity = 0.0
