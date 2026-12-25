# character_creator

Custom character creation players can use in games that allow it.
Stylized and shaped, never blobby: every part is a lathe/profile
`ArrayMesh` with elliptical cross-sections and analytic smooth
normals, surfaced with PBR materials (roughness, metallic,
clearcoat, rim, emissive) and procedural pattern textures.

## Use

```gdscript
# Full creator: studio turntable + panel. One line in, delete to remove.
var creator = CharacterCreator.install(self, {
    "mode": "player",        # or "dev" (shows budget readout)
    "quality": "high",       # low/medium/high/ultra/max
    "data": CharacterCreator.preset_data("knight"),
})
creator.confirmed.connect(func(data, code): save_hero(data, code))

# Library seam only: data in, character Node3D out.
var hero = CharacterCreator.build(data, "medium")
add_child(hero)
```

Feet at y=0, front is -z. Joints `ArmL/ArmR/LegL/LegR/Head` under
`Rig` carry `rest` meta, so `anim/limb_anim.gd` poses the result;
`CharacterCreator.apply_pose(hero, "wave")` covers preview poses
(idle/tpose/wave/hero/run).

## Data

Plain JSON-safe Dictionary: `body` proportions (height, build,
shoulder, hip, limb, head, jaw), `skin` tone/roughness, `face`
(eye colour/size, brow, nose, mouth, ears), `hair` style/colour/
facial hair, `outfit` layers (top, bottom, shoes, gloves, hat,
cape, backpack, pattern, primary/secondary/trim/emissive),
`accessory` (earrings, necklace, glasses, scarf, signature). Colours are hex.

- `default_data()`, `preset_data(name)` (knight, mage, ranger,
  rogue, cleric, barbarian, noble, scavenger, plus the
  Scavenger pantheon: atlas, artemis, zephyr, vulcan, merlin,
  vesta, lilith, wukong, hyperion, each with a signature prop
  via `accessory.signature`)
- `random_data(seed)` deterministic, palette-harmonized
- `validate(data)` strict: unknown styles, out-of-range
  proportions and bad colours are errors
- `normalize(data)` forgiving: merge over defaults, clamp, coerce
- `encode_code(data)` / `decode_code(code)` shareable `CC1.` text
  code with checksum; `save_data` / `load_data` JSON files
- `harmony(hex, scheme)` analogous/complementary/triadic/split/mono

## Quality tiers

| tier | radial | hair cards | shadow | pattern tex | LOD |
|---|---|---|---|---|---|
| low | 10 | 0 | 512 | off | 18m |
| medium | 16 | 12 | 1024 | 128 | 30m |
| high | 24 | 32 | 2048 | 256 | 45m |
| ultra | 36 | 72 | 4096 | 512 | 70m |
| max | 56 | 160 | 8192 | 1024 | 120m |

Max is deliberately GPU-heavy preview candy: clearcoat + rim on
everything, fingers, dense hair cards, 8k shadows. Turn it down
per device. `estimate(data, tier)` builds off-tree and reports
real node/mesh/triangle/material counts plus bounds;
`estimate_all(data)` does every tier. Detail parts carry
`visibility_range_end` LOD distances from the tier.

`attach_to_game_config(cfg)` registers quality + turntable knobs
duck-typed, like the other QoL addons. Panel is built on
`ui_kit` factories; player mode hides the dev budget readout.

## Honest fidelity limits

This is procedural stylized geometry, not sculpted AAA: no
skeletal skinning (rigid jointed parts, limb_anim compatible), no
cloth simulation (cape is a seeded curved sheet), hair is sculpted
clumps + cards, not strands, faces are shaped features on a lathe
head, not blendshapes. Within that, proportions, silhouette,
shading and colour are fully player-controlled and deterministic.

Exports (`character_code.txt`, `character_export*.json`) are
gitignored. Not wired into any game; games opt in per title.
