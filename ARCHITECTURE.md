# Architecture and staged plan

## Stage 1 — playable MVP (this commit)
One straight-parking challenge with a controllable sports car, follow camera, touch/keyboard controls, collision counter, parking validation, timer, and retry/result overlays. `ParkingValidation` is independent of the scene so its real gameplay rule can run in headless tests.

## Stage 2 — test and fix
Run the Godot 4.5.1 headless import/parser and gameplay assertions; then test touch, collisions, successful parking, failure timeout, and retry on an Android device. Fix reported issues before considering the stage complete.

## Stage 3 — levels
Add nine distinct challenges driven by shared gameplay and validation systems, with sequential unlocks and saved completions/best times.

## Stage 4 — menus and polish
Build functional level selection, settings persistence, audio, visual polish, pause/resume, and progression UI.

## Stage 5 — Android delivery
Set the Android package to `com.argames.carparking3d`, configure landscape APK export, install/export prerequisites, and add GitHub Actions that builds and uploads a debug APK.

## Current source layout

```text
project.godot
scenes/
  gameplay/parking_lot.tscn   MVP level entry scene
  vehicle/sports_car.tscn     Player vehicle scene
scripts/
  gameplay/parking_lot.gd     Environment, collision, timer, result flow
  gameplay/parking_validation.gd Reusable park-position/heading/speed rule
  vehicle/sports_car.gd       Driving, generated low-poly car and follow camera
  ui/game_hud.gd              HUD and touch controls
 tests/run_tests.gd           Headless assertions for parking logic
```

No AR SDK, camera permissions, paid assets, or external game assets are included.
