# Hinge Golf Lab

A minimal **Godot 4** 3D swing-mechanics prototype inspired by the *feel* of Golf Dreams, built from original code and primitive meshes.

## Goal

The player controls **hands**, not a rigid golf club. The club's wrist hinge has its own angular state, velocity, restoring spring, damping and inertia. During backswing, the head trails the hands; when the player reverses direction, the stored hinge motion releases. Ball launch is based on the **clubhead's measured displacement per physics tick**, not a power-bar value.

## Run

1. Install Godot 4.4 or newer (4.x).
2. Clone the repository or download it as ZIP.
3. In Godot Project Manager choose **Import**, select `project.godot`, and click **Run** (F6 for scene / F5 for project).

## Controls

- **Hold left mouse button** and move left: backswing.
- Without releasing, move right: downswing; the hinged clubhead follows and strikes the ball if it reaches the impact point.
- **R** resets the ball and swing.
- **Space** resets just the club.

## Current prototype limitations

- The hinge is a **one-dimensional simulated spring**, not a complete articulated rigid-body club; 3D face angle and wrist pronation are future work.
- The first version uses intentional arcade impulses: launch angle is approximate, aerodynamic lift and true Magnus spin are not yet included.
- The fixed camera observes a narrow swing plane; gameplay, terrain hazards and club selection are intentionally excluded.
- Mouse input is clamped and smoothed, so speed is not a direct raw sensor measurement.
- No assets, textures or third-party golf-game content have been copied.

## Acceptance test

A slow downswing should produce a weaker shot than a faster downswing. Reversing the hands should yield observable transient club lag and release in the HUD. A reset should reproduce the same starting conditions. Inspect and tune `scripts/hinge.gd` (stiffness, damping, release_gain) before extending gameplay.

## Status

**Source-only prototype:** no local Godot executable was available in the authoring environment, so the project has not been verified by running Godot. The hinge model, collision detection and ball launch need hands-on playtesting. The intended 3D ball direction is downrange along negative Z.
