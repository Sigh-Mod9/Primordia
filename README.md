# Primordia

Primordia is an original wave-survival evolution roguelite. You begin as a nearly blind speck in a dark microbial soup, grow senses and body parts, and invert into a new form. The long-term shape is a spiritual successor to classic evolution adventures, built only with original name, art, audio, and code.

This repository currently holds the first playable vertical slice: the microorganism stage, a stub fish stage, touch and keyboard controls, and a GitHub Pages web export.

## Concept

- Survive escalating waves, collect nutrients, and earn XP.
- Each level-up offers **3 random upgrade cards**.
- Early upgrades widen **sensory perception**. You start with a tight vision radius and fog beyond it.
- You stay microbial until you grow both a **flagellum** (movement) and a **mouth** (eating).
- One microbe type lurks unseen outside your glow. Wandering too far while young is often fatal.
- Each run starts with **3 hearts**. Every level-up adds a max heart and refills them. At 9 hearts, they merge into a glowing compound heart that stores 9 hits. Combat values live in `data/combat.json`.
- Rare glowing squares pulse in the dark and are worth 5x normal food XP.
- Upgrades are tagged with four flavor forces: **push**, **spin**, **squeeze**, and **resist**.

### Cube bodies and inversion

Visual fidelity grows with the creature:

- A run starts as close to a **single cube** as the renderer allows.
- Every **level-up** and every **upgrade** adds a cube, so the body builds block by block.
- Stage data in `data/stages.json` defines each form's cube size, start count, **cube threshold**, and what it **inverts into**.
- The pixel speck auto-inverts into a cell cluster at its threshold.
- The cell inverts into the fish stub once it has a flagellum, a mouth, and enough cubes.
- Inversion is a visible transformation: cubes fold inward, flip inside-out, and re-form as the next layout.
- Idle pulse, movement squash-and-stretch, and flagellum wiggle get more elaborate at later stages. Fish cubes are smaller and more detailed.
- All creature art is original procedural cube drawing.

Upgrade definitions live in `data/upgrades.json` so new cards can be added without rewriting the level-up screen.

## Run locally

1. Install [Godot 4.8](https://godotengine.org/) or another Godot 4.x editor close to that version.
2. Import this folder as a project.
3. Run the main scene (`scenes/main_menu.tscn`).

Headless smoke test and web export:

```bash
godot --headless --path . --import
godot --headless --path . res://tests/smoke.tscn
godot --headless --path . --export-release "Web" build/web/index.html
python3 -m http.server --directory build/web 8000
```

The web preset uses a **single-threaded** export (`thread_support=false`) so the build can run on GitHub Pages without COOP/COEP headers.

## Controls

| Action | Keyboard | Touch / phone browser |
| --- | --- | --- |
| Move | WASD or arrow keys | Drag the virtual stick, or press and drag anywhere on the playfield |
| Choose upgrade | 1, 2, 3 | Tap a card |
| Pause | Esc | Pause button |

The layout stretches to portrait or landscape phone browsers. Drag controls use a generous stick so the game is playable on a small screen.

## GitHub Pages

The workflow `.github/workflows/pages.yml` imports the project, runs the smoke test, exports the HTML5/Web build, and deploys it on pushes to `main`.

Enable Pages once in the GitHub repo:

1. Open **Settings → Pages**.
2. Set **Source** to **GitHub Actions**.

Until that source is selected, the export job can still succeed while the deploy job waits on Pages. After the first successful deploy, the game is served from the repository's Pages URL.

Pull requests run the import, smoke test, and web export, and skip the deploy step.

## Roadmap

- More evolutionary stages and branching body plans after the fish stub
- Richer sensory organs, predators, and stage-specific movement
- Android export
- Google Play closed test
- Optional later stages that keep the cube-threshold inversion language as bodies become more detailed
