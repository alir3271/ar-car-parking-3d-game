# AR Car Parking 3D

A low-poly 3D parking game for Android, built with Godot 4.5.1, GDScript, and the Compatibility renderer. **AR is the AR Games studio brand; the game does not use augmented reality, camera access, or AR permissions.**

## Stage 1 MVP

The runnable main scene is the single straight-parking challenge. It includes a four-wheel sports car, keyboard and touch driving controls, a third-person follow camera, collision bodies, parking validation (position, heading, and speed), timer, collision count, and success/failure/retry overlays.

## Controls

- Desktop: `A/D` or arrows to steer, `W/Up` to accelerate, `S/Down` to brake, `R` to reverse.
- Touch: on-screen left/right, reverse, brake, and gas buttons.

## Run and test

Open this directory in Godot 4.5.1 and run `res://scenes/gameplay/parking_lot.tscn`.

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/run_tests.gd
```

The automated script covers parking position, speed, heading, and vertical tolerance. Android export and device testing remain planned after MVP validation.
