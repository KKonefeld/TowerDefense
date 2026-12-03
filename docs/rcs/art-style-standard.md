# Rzeczpospolita 17th-Century Unit & Asset Style Standard

**Canonical Reference Implementations:**
- Allied Units: `pikeman` (Lv 1–3, [pikeman_progression.blend](../../assets/models/pikeman_progression.blend)) & `musketeer` (Lv 1–3, [musketeer_progression.blend](../../assets/models/musketeer_progression.blend))
- Enemies: `raider`, `skirmisher`, `cossack_raider`, `swedish_pikeman`, `heavy`, `boss` ([enemies_lineup.blend](../../assets/models/enemies_lineup.blend))
- Modular Catalogs: [modular-unit-assets.md](./modular-unit-assets.md) (`74` parts) & [modular-enemy-assets.md](./modular-enemy-assets.md) (`79` parts)

All future allied units, progression tiers, enemies, mounts, and battlefield assets **must** follow this locked art, anatomy, material, and export standard.

---

## 1. Visual Silhouette & Modeling Aesthetic

- **Faceted Low-Poly R6 Toy-Soldier Look:** Crisp geometric forms with subtle edge bevels (`bevel = 0.008–0.025 m` on boxes, `segments = 8–12` on cylinders/cones/helmets) and clean flat-shaded PBR color blocking — **no noisy painterly surfaces, no smooth realistic sculpting, and no bare unstyled Roblox primitive blocks**.
- **2-Handed / Tactical Weapon Silhouette:** Oversized, readable silhouettes from RTS top-down distance:
  - Long infantry poles/pikes: `~8.1–8.3` studs (`~2.27–2.33 m`)
  - Firearms: upsized muskets `~5.64` studs, carbines `~4.1–4.34` studs
  - Sabres / maces / crossbows: distinct curved *szabla* guards, *buława* flanges, steel prods with visible metal trim.
- **No Unanchored Visual Clutter:** Multi-piece gear (e.g., *karacena* scales, bandolier *apostles*, feathers, sashes) must physically intersect or bridge to the garment/helmet mesh so zero detached geometry floats.

---

## 2. Scale, Proportions & Rigging (`1 stud = 0.28 m`)

- **Base Character Frame (1:1 Roblox R6 Metric):** Total height `~5` studs (`~1.40 m` without tall plumes), facing **`-Y` forward** in Blender / **`-Z` forward** on glTF export (`Z-up` in Blender, Y-up via glTF):
  - **Ground (`z = 0`):** Boot soles flush at `z = 0.000 m`.
  - **Legs (`LeftLeg` / `RightLeg`):** Origins at `(-0.144, 0, 0.28)` and `(+0.144, 0, 0.28)`. Turned leather boots (`0.268 × 0.314 × 0.044` sole, `0.256 × 0.256 × 0.295` shaft, `0.278` flared cuff at `z = 0.338`) below cloth breeches (`0.260`–`0.284` wide at `z = 0.455`).
  - **Torso (`Torso`):** Origin at `(0, 0, 0.84)`. Main coat/żupan body (`~0.562 × 0.282 × 0.565`, roughly `2.0 × 1.0 × 2.0` studs) with overlapping lower coat skirt (`z ≈ 0.495`) extending down over upper thighs, high collar ring (`z ≈ 1.10–1.17`), and belt/*pas kontuszowy* sash (`z ≈ 0.605`).
  - **Arms (`LeftArm` / `RightArm`):** Origins at `(-0.435, 0, 0.84)` and `(+0.435, 0, 0.84)`. Sleeves (`0.268 × 0.268 × 0.355`) with turned cuffs (`0.284 × 0.284 × 0.135`, optional gold trim band) terminating in blocky beveled hands (`0.246 × 0.246 × 0.130` at `z = 0.600`).
  - **Head (`Head`):** Origin at `(0, 0, 1.29)`. Beveled R6 head cube `0.336 × 0.336 × 0.336 m` (`1.2 × 1.2 × 1.2` studs, `bevel = 0.025 m`) centered at `(0, 0, 1.30)`.
- **Character Scale Multipliers (Archetype Silhouette Hierarchy):**
  - Agile / skirmisher infantry: `0.94×–0.98×`
  - Standard line infantry (`pikeman`, `musketeer`, `raider`, `swedish_pikeman`): `1.00×–1.02×`
  - Heavy elite (`heavy` / armored infantry): `1.15×`
  - Boss / Marshal (`boss`): `1.32×`
- **In-Game Placement Scale:** Studio rigs may be scaled uniformly at runtime (e.g. `0.5×` map unit scale), so all assets **must** remain authored at exact `1:1` R6 stud scale (`1 stud = 0.28 m`) to stay plug-compatible with Studio `Motor6D` R6 proportions.

---

## 3. Shared Facial & Head Style

All human characters (both defenders and enemies) share the exact same **Sarmatian / Baroque stylized R6 face**:
- **Eyes:** Vertical dark-ink rectangles (`M_EyeInk`, `0.028 × 0.024 × 0.038 m`) slightly embedded into the `-Y` face (`y = -0.158, z = 1.335`, `x = ±0.056`) — no glossy anime pupils, no decal stickers.
- **Eyebrows:** Angled furrowed brows (`M_DarkHair`, `±0.14 rad`) directly above eyes (`z = 1.368`) for a resolute warrior expression.
- **Nose:** Small beveled rectangular nose bridge (`0.036 × 0.034 × 0.062 m` at `z = 1.290`).
- **Facial Hair:** Sculpted faceted mustache (default wide **Sarmatian handlebar** at `z = 1.246–1.248`, or drooping Cossack mustache `z = 1.202–1.246` + optional short chin beard `z = 1.186` for irregulars/skirmishers).
- **Headwear Seating:** Helmets, felt cavalier brims, *kołpaks*, and *szyszaks* rest cleanly on top/around `z ≈ 1.355–1.60` **without burying the eyes** (`z = 1.335`). Plumes use curved multi-segment ribbons (`M_FeatherWhite`, `M_FeatherCrimson`, `M_SwedishYellow`).

---

## 4. Historical Progression & Faction Color/Material Palette

Every unit uses **Principled BSDF flat solid materials** (zero procedural noise textures baked on top that create blotches in Studio). Roughness and Metallic stay uniform per material class:

### Shared Material Table (Linear sRGB `Base Color`, `Metallic`, `Roughness`)
| Material ID | `Base Color` | Metallic | Roughness | Usage |
|---|---|---:|---:|---|
| `M_Skin` | `(0.835, 0.655, 0.514)` | `0.00` | `0.72` | Faces, noses, ungloved hands |
| `M_EyeInk` | `(0.025, 0.025, 0.030)` | `0.00` | `0.45` | Rectangular eyes |
| `M_DarkHair` | `(0.095, 0.068, 0.048)` | `0.00` | `0.85` | Brows, mustaches, beards |
| `M_Leather` / `M_DarkBrown` | `(0.180, 0.105, 0.062)` | `0.00` | `0.68` | Boots, straps, bandoliers, scabbards |
| `M_Wood` / `M_DarkWood` | `(0.355, 0.205, 0.098)` | `0.00` | `0.70–0.74` | Pike shafts, musket stocks, gun carriages |
| `M_Steel` | `(0.520, 0.545, 0.580)` | `0.86` | `0.34` | Morions, cuirasses, blades, barrels |
| `M_BlackIron` | `(0.135, 0.142, 0.158)` | `0.85` | `0.40` | Heavy cuirassier/marshal armor, wagon rims |
| `M_Brass` | `(0.760, 0.560, 0.180)` | `0.88` | `0.32` | Buckles, buttons, flask caps, shooting forks |
| `M_GoldTrim` | `(0.860, 0.665, 0.190)` | `0.92` | `0.26` | Lv 3 officer trim, parade crosses, *pas kontuszowy* |
| `M_DarkFur` | `(0.145, 0.105, 0.075)` | `0.00` | `0.90` | *Kołpak* / *czapka* / *papakha* fur cuffs |
| `M_FeatherWhite` | `(0.910, 0.900, 0.875)` | `0.00` | `0.78` | Plumes, Hussar wing feathers, penons |

### Faction & Upgrade Color Progression
- **Rzeczpospolita Defenders (Allies — 3-Tier Visual Progression):**
  - **Lv 1 (Levy / Militia):** Brick-red wool/cloth (`M_LevyBrickRed`), simple rope waist sash (`M_RopeSash`), modest fur *kołpak* or open kettle hat, minimal steel, plain weapon.
  - **Lv 2 (Regular Crown Regiment):** Rich PLC crimson (`M_PLCCrimson`, `(0.545, 0.068, 0.095)`), buff leather vest (`M_BuffLeather`) or steel cuirass + 3-lame tassets, cabasset-morion or plumed cavalier hat, brass hip gear, weapon *proporzec* pennon.
  - **Lv 3 (Royal / Elite Nobility):** Deep Royal Crimson (`M_RoyalCrimson`, `(0.460, 0.048, 0.078)`), *karacena* steel scales or steel *ryngraf* gorget, gold *pas kontuszowy* sash, *szabla* sidearm, *szyszak* or gold-trimmed plumes & gilded brass fittings.
- **Opposing Factions (Instant Readability Silhouettes):**
  - **Swedish Crown (`raider`, `swedish_pikeman`):** `M_SwedishBlue` `(0.125, 0.235, 0.460)` + `M_SwedishYellow` `(0.790, 0.610, 0.130)` sash/plume + `M_BuffLeather`.
  - **Steppe / Irregular (`skirmisher`, `cossack_raider`):** Warm `M_OchreSuede` `(0.680, 0.485, 0.155)` or `M_CossackIndigo` `(0.145, 0.295, 0.440)` with fur caps & crimson accents.
  - **Heavy / Marshal (`heavy`, `boss`):** High-contrast `M_BlackIron` + `M_GoldTrim` + `M_VelvetCrimson`.

---

## 5. Modularity, Naming & QA Gate (Mandatory for Every New Asset)

1. **Separated Part Exports (`assets/models/modular/<unitId>/`):**
   - Split every rigged character cleanly into attachment-ready R6 modules matching exact Studio limb/Torso/Head/Weapon origins:
     - `Head`: `Head_Face`, `Hat` / `Helmet`, `Acc_Mustache`
     - `Torso`: `Coat`, `Armor`, `Belt` / `Bandolier`, `Acc` (e.g., cape, wings, hip flask, sidearm scabbard)
     - `LeftArm` / `RightArm`: `Sleeve_Left/Right`, `Hand_Left/Right`
     - `LeftLeg` / `RightLeg`: `Breeches_Left/Right`, `Boot_Left/Right`
     - `Weapon` / `Offhand`: Grip-origin weapon GLBs + optional animated parts (e.g. ramrod, shield, cape).
2. **Full Rig & Progression Exports (`assets/models/`):**
   - Export animated `<unitId>_lvl1.glb`, `<unitId>_lvl2.glb`, `<unitId>_lvl3.glb` (for allies, matching `UnitService.findUnitTemplate`) or `enemy_<id>.glb` (for enemies) at **30 FPS**, verified looping cleanly with `loop_check`.
3. **Mandatory Blender QA (`qa_check.run(..., profile="roblox")`):**
   - Must pass with **`0` errors**: `0` n-gons, `0` non-manifold/boundary edges, `0` z-fighting coplanar faces, `0` floating/detached islands, clean box-projected UVs in `[0.02, 0.98]`, unused material slots stripped, `apply_transform` baked (`roblox_gltf`).
