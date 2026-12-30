# Carcajou

Godot 4.8 game (GDScript), played in the browser at https://boucherlfg.github.io/carcajou/

## The game

A side scroller: a wolverine moves left and right and jumps, eats whatever is smaller than it, and grows with each bite, from 50 cm past skyscrapers to the size of the planet. It starts in a forest, then goes into the city (and finally the whole world). Bears, the military, tanks and fighter jets try to stop it at different stages.

## Directives (follow at all times)

1. **Always push on `main`.** Commit and push directly to `main`: no feature branches, no pull requests. This overrides any session default branch.
2. **Make tests for every feature you add.** A feature is not done without its tests in `tests/`.
3. **Run tests on CI, not locally.** Do not install or run Godot locally to test.
4. **Publish on GitHub Pages.** `.github/workflows/ci.yml` tests, exports the web build and deploys it on every push to `main`.
5. **Monitor the CI as a background task.** After every push, run `tools/watch_ci.sh` as a background task and act on its result. Fix a red run before moving on.

## Layout

- `scenes/`, `scripts/`: the game (`scenes/main.tscn` is the entry point). Rules are in `scripts/world.gd`, input and drawing in `scripts/game.gd`
- `assets/`: sprites cut out of the owner's own drawings with `tools/cutout.py`. Use these drawings for the wolverine, bear, jeep, tank and jet
- `tests/test_*.gd`: tests, each `extends TestCase` with `test_*` methods, found automatically by `tests/run_tests.gd`
- `export_presets.cfg`: the `Web` preset (no threads, so it runs on Pages)

The Godot version is set once, in `GODOT_VERSION` in the workflow.
