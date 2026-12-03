# Rzeczpospolita Historical Map Blueprints (Research & Asset Placement)

This document records verified historical topography, fortification types, reusable Creator Store asset IDs (from [asset-catalog.md](../rcs/asset-catalog.md)), and exact placement zones for all 9 maps prototyped in [MapsConfig.luau](../../src/shared/engine/config/MapsConfig.luau).

> **Universal Studio Placement Rules (All Maps)**
> 1. **Script hygiene:** Strip any embedded `Script` / `LocalScript` / `ModuleScript` from inserted Creator Store models before saving into `ServerStorage/MapSceneryTemplates`.
> 2. **Raycast safety:** Set `CanQuery = false` and `Anchored = true` on all decorative scenery (`BasePart` descendants) so `PlacementController.luau` mouse raycasts (`mouse.Hit.Position`) only hit terrain/path/build nodes.
> 3. **Node clearance & 3D range rule:** Keep tall props (trees, palisades, tents) at least **4 studs** clear of every `buildNodes[i]` center. Keep every node's `y` within `0..2.5` studs of its adjacent road segment so melee (`pikeman` range `8`) still connects in 3D (`EnemyService.getEnemiesInRange` uses 3D `distance3`).
> 4. **Landform construction:** Use clean low-poly stepped `Part`/`WedgePart` berms, hills, and canyon walls matching [kircholm_concept.jpg](../art/maps/kircholm1605/kircholm_concept.jpg) (paired with `MapLoader.luau` 3D tilted paths and node pedestals).
> 5. **Rzeczpospolita palette:** Defender banners/accents use `Style.luau` Crimson `(152, 28, 40)`, BorderGold `(196, 150, 62)`, and Parchment `(246, 238, 220)`.

---

## Landform & Elevation Summary (Hills, Valleys, Gorges)

| Map ID | Geological / Topographic Form | `MapsConfig` `Y`-Profile | Scenic Low/High Extremes |
|---|---|---|---|
| `kircholm1605` | Swedish ridge + stream valley + Daugava river flank | Planned S-curve: ridge `y +2`, stream dip `y -1` | Ridge `+4`, Daugava river `-3` |
| `kluszyn1610` | Flat agricultural valley clearing between village woods | Path/nodes `y = 0` | Wooded valley edges `+2..+4` |
| `chocim1621` | Rolling SW hills dropping down a cliff bluff to Dniester | Path `y = 4 → 2 → 0 → 2`, nodes `0..4.5` | Outer hills `+6`, Dniester gorge `-10` |
| `oliwa1627` | Flat Baltic sea roadstead + sandbars + eastern dunes | Piers `y = 0`, dune battery `n8–n9` `y +2` | Deep bay `-3`, eastern dunes `+4` |
| `smolensk1633` | Ravine trench switchbacks climbing toward fortress hill | Path `y = 0 → 3.5`, nodes `1.5..4.5` | Trench ridges `+6`, Dnieper `-8` |
| `zbaraz1649` | Volhynian hills + Hniezna marsh dip + central castle mound | Path `y = 2 → 0 → 3.5`, inner nodes `4.5` | Outer hills `+6`, marsh basin `-2` |
| `jasnagora1655` | Prominent limestone hill ("Bright Mountain") spiral | Path & nodes `y = 0 → 9` plateau | Outer plains `0`, spire crest `+24` |
| `kamieniec1672` | High limestone plateaus split by Smotrycz canyon gorge | Approach/Bridge/Castle `y = 10..13.5` | Canyon river floor `-4` (`16`-stud drop!) |
| `wieden1683` | Continuous Kahlenberg descent through vineyards to plain | Path `y = 12 → 9 → 6 → 3 → 0 → 2` | Kahlenberg ridge `+16`, siege plain `0` |

---

## 1. Kircholm 1605 (`kircholm1605`) — vs. Sweden
- **Historical Context (Sept 27, 1605):** Near Salaspils along the **Daugava (Düna) River**. King Charles IX anchored the Swedish right on the river, left on a morass/swamp, and center on an elevated ridge separated by a stream-crossed plain from Chodkiewicz's low-ground meadow.
- **Visual & Terrain Layout (Planned S-Curve in [kircholm1605.md](./kircholm1605.md)):**
  - **South Flank (`z: +48..+82`):** Daugava River strip (`SmoothPlastic`/translucent water over dark riverbed), sandy shore, **Water Dock (`113684099415588`)**, **Log Boat (`94653068308116`)**, **Cattails (`120833105633247`)**, **Rocks (`2128776869`)**.
  - **North Flank (`z: -48..-80`):** Livonian morass & forest edge — **Pine Pack (`121575291347417`)**, **Autumn/Green Birches (`119994048581892`, `95316078430275`)**, **Spiked Barricades (`346351860`, `346351932`)**.
  - **West Spawn (`x ≈ -95, z ≈ +15`):** Small stream ford crossed by **Wooden Bridge (`5239084052`)**.
  - **Central Ridge (`x: -10..+28, z: -16..+6`):** Grassy berm (`y +2`) with **Sandbags (`129073963172340`)**, **Crates/Barrels (`102693581342085`)**, **Cannon (`140528435158568`)** flanking elevated pads `n10` & `n11`.
  - **East Exit (`x ≈ +92..+120`):** Kircholm village & PLC camp — **Cottage (`124132375374963`)**, **Palisade (`37667772`, `37667700`)**, **Gate (`139492148230148`)**, **Tents (`4288562997`)**, **Wagon (`17721327483`)**, **Banners (`105173931053574`)**.

---

## 2. Kłuszyn 1610 (`kluszyn1610`) — vs. Muscovy
- **Historical Context (July 4, 1610):** Flat agricultural clearing between two villages west of Moscow. The defining obstacle was **tall wooden village picket fences (*płoty*)** and improvised abatis partitioning fields, forcing Winged Hussars through narrow fence gaps before breaking into the fortified camps.
- **Map Placement Blueprint (`MapsConfig.kluszyn1610`):**
  - **Split Lanes (`z = ±20` → `z = ±8` → `z = 0`):** Run continuous lines of **Low-Poly Wooden Fence Pack (`121130511685847`)** and **Wooden Palisade (`1127471027`)** along the outer edges and down the center median (`z = 0`, leaving gaps around `n3`, `n4`, `n5`).
  - **Village Clusters (`x: -75..-35, z: ±36`):** Place **Medieval Cottages (`124132375374963`, `75749938092957`)**, **Wagons (`17721327483`)**, and **Fence Gates (`73623485991699`)** representing the two historical villages flanking the clearing.
  - **Forest Borders (`z < -35` & `z > +35`):** Dense **Birch Trees (`82203616628414`, `126247700023756`)** and **Pine Pack (`121575291347417`)** creating the historical narrow valley bottleneck.
  - **East Camp Exit (`x > +80`):** **Tents (`4288562997`)**, **Campfire (`8636042955`)**, **Banners (`105173931053574`)**.

---

## 3. Chocim 1621 (`chocim1621`) — vs. Ottoman Empire
- **Historical Context (Sept–Oct 1621):** Not a single castle siege, but a massive **semicircle fortified field camp (*obóz warowny*)** on the high right bank of the **Dniester River** beside the stone Chocim Fortress. Earth ramparts, ditches, and forward Cossack outworks absorbed Ottoman waves while leaving interior space for hussar countercharges.
- **Map Placement Blueprint (`MapsConfig.chocim1621`):**
  - **North/West Outer Approach (`z: -55..-20`):** Deep earthen berms (`WedgePart` slopes) topped with **Sandbags (`129073963172340`)**, **Spiked Barricades (`346351860`, `346351932`)**, and **Palisade walls (`37667772`)** representing the forward Cossack/Polish *szańce*.
  - **Dniester River Flank (`x > +85` / `z > +60`):** Steep rocky river drop-off using **Rock Pack (`2128776869`)**, **Log Boat (`94653068308116`)**, **Water Dock (`113684099415588`)**, and **Stone Castle Tower (`7171613834`)** + **Walls (`16019689384`)** anchoring the corner fortress.
  - **Camp Interior (`x: -30..+40, z: +20..+55`):** **Tents (`4288562997`, `77905323`)**, **Banners (`8562436264`)**, **Barrels (`102693581342085`)**, **Campfire (`8636042955`)**.

---

## 4. Oliwa 1627 (`oliwa1627`) — vs. Sweden
- **Historical Context (Nov 28, 1627):** Naval battle in the **Bay of Gdańsk** off Oliwa. The Polish-Lithuanian fleet sortied out of the Vistula mouth/roadstead to board Swedish blockade galleons (*Tigern*, *Solen*). For a TD map, represent the **Gdańsk/Oliwa roadstead & coastal sandbar causeway**.
- **Map Placement Blueprint (`MapsConfig.oliwa1627`):**
  - **Base Surface:** Shallow Baltic bay water (`groundColor` slate-blue) with narrow raised sandy shoals beneath `waypoints` and `buildNodes`.
  - **Path Framing:** Replace dirt roads with **Wooden Dock/Pier (`113684099415588`)** plank segments and **Wooden Bridge (`5239084052`)** spans connecting the coastal sandbars.
  - **Offshore Scenic Ships (No collision/query):** Anchor **Admiral's Ship (`78854156865208`)**, **Merchant Ship (`105588277906605`)**, and **Galleon (`43543869`)** in the deep water outside the playable piers (`z: -50`, `z: +50`) locked side-by-side to evoke the famous boarding action!
  - **Shoreline & Batteries (`x: +65..+105` & `n1..n9`):** **Sandbags (`12651656400`)**, **Medieval Cannons (`140528435158568`, `14361783807`)**, **Barrels (`102693581342085`)**, **Coastal Rocks (`2128776869`)**, **Pine Trees (`121575291347417`)** along the eastern dunes.

---

## 5. Smoleńsk 1633 (`smolensk1633`) — vs. Muscovy
- **Historical Context (1632–1634):** Massive stone-and-brick **Smoleńsk Fortress Wall** along the **Dnieper River** with modernized Italian-style bastions. Mikhail Shein built an entrenched siege ring (*Shein's camp*) with earthworks, only to be trapped and starved inside his own lines by King Władysław IV's relief army.
- **Map Placement Blueprint (`MapsConfig.smolensk1633`):**
  - **Switchback Siege Trenches (`y = 0`):** Sunken muddy corridors lined with **Sandbags (`129073963172340`)**, **Spiked Barricades (`346351860`)**, and **Wooden Palisade (`37667557`)** along the parallel trench dividers (`z = -23`, `z = +2`, `z = +27`).
  - **North Ridge Overlook (`n10` at `y +2, z = -46`):** Elevated timber/earth battery (*Shein's hill redoubt*) with **Cannon (`14361783807`)** & **Crates (`102693581342085`)**.
  - **East Fortress Wall (`x > +85`):** **Stone Wall (`16019689384`)**, **Castle Tower (`7171613834`)**, and **Castle Gate (`130746300760616`)** evoking Fyodor Kon's "Stone Necklace" walls, bordered by **Autumn/Winter Pines (`99981271557338`)** and the Dnieper river bank to the far south/east.

---

## 6. Zbaraż 1649 (`zbaraz1649`) — vs. Ottoman / Cossack-Tatar Coalition
- **Historical Context (July–Aug 1649):** Prince Jeremi Wiśniowiecki held a small square Dutch-engineered stone castle (`88m × 88m`) surrounded by **concentric star-shaped earthwork ramparts (*okopy*) and ditches**, anchored on one flank by the **Hniezna River and marshes**.
- **Map Placement Blueprint (`MapsConfig.zbaraz1649`):**
  - **Central Inner Redoubt (`n7, n8` at `y +2`):** Raised square castle courtyard with **Castle Tower (`7171613834`)**, **Stone Walls (`16019689384`)**, and **PLC Banners (`105173931053574`)**.
  - **Outer Ring (`waypoints` loop):** Fortified wagon *tabor* perimeter built by ringing the outer edge of the road with **Wooden Wagons (`17721327483`)**, **Sandbags (`129073963172340`)**, and **Spiked Barricades (`346351932`)**.
  - **West/South Marsh Flank (`x < -65` / `z > +45`):** Shallow Hniezna pond/marsh with **Cattails (`120833105633247`)**, **Bulrush (`4901947881`)**, and **Log Boat (`94653068308116`)**.

---

## 7. Jasna Góra 1655 (`jasnagora1655`) — vs. Sweden
- **Historical Context (Nov–Dec 1655):** Winter siege during the Deluge. A modernized **star-shaped bastion fortress** atop a limestone hill (*Bright Mountain*), crowned by the tall **Pauline Monastery Church spire**, holding out in freezing snow and fog against Swedish siege batteries.
- **Map Placement Blueprint (`MapsConfig.jasnagora1655`):**
  - **270° Terraced Hill (`y = 0 → y = 4`):** Stepped limestone/grass hill tiers (`Part` + `WedgePart` slopes) dusted with pale frost-white patches.
  - **Outer Slopes (`z < -38` & `z > +38`):** **Snow Pine Trees (`99981271557338`, `131214262640249`)**, **Rocks (`2128776869`)**, and Swedish siege camp **Tents (`77905323`)** & **Campfire (`8636042955`)**.
  - **Sanctuary Plateau (`x: -15..+20, z: -22..+8, y = 4`):** **Steeple (`103419337396444`)** + **Church (`132812750067358`)** at center, ringed by angled star-bastion **Stone Walls (`16019689384`)**, **Castle Gate (`130746300760616`)**, **Cannons (`140528435158568`)**, and **Banners (`105173931053574`)**.
  - **Lighting:** Crisp winter overcast/pale gold morning sun with light `Atmosphere` fog (`Haze`) for historical November–December mood.

---

## 8. Kamieniec Podolski 1672 (`kamieniec1672`) — vs. Ottoman Empire
- **Historical Context (Aug 1672):** "Key to Podolia." The **Smotrycz River** carves a sheer limestone horseshoe canyon around the Old Town plateau; the **Old Castle** guards the narrow neck and connects to the town via the walled **Castle Bridge (*Turkish Bridge*)** spanning the gorge.
- **Map Placement Blueprint (`MapsConfig.kamieniec1672`):**
  - **Canyon Gorge (`x: +15..+45`):** Deep recessed river floor (`y = -18`) filled with blue-green Smotrycz water, lined by stacked **Low Poly Rock Pack (`2128776869`, `85389927254160`)** cliffs forming sheer gorge walls.
  - **Castle Bridge Chokepoint (`x: +15..+45, z = 0`):** **Medieval Wooden/Stone Bridge (`11935185367` / `2252591871`)** reinforced with low stone parapet walls spanning the gorge right between `n7` and `n8`.
  - **East Old Town & Castle Plateau (`x > +45`, `n9` & `n10` at `y +2`):** Clustered **Castle Towers (`7171613834`, `11030568494`)**, **Stone Walls (`16019689384`)**, **Church/Steeple (`103419337396444`)**, and **Medieval Gate (`130746300760616`)**.

---

## 9. Wiedeń 1683 (`wieden1683`) — vs. Ottoman Empire
- **Historical Context (Sept 12, 1683):** Coalition forces descended the wooded **Kahlenberg** ridge, fought through steep **terraced hillside vineyards** and ravines, and smashed into the sprawling **Ottoman siege camp** (lavish pavilions, zig-zag *aprosze* trenches, cannon batteries) outside Vienna's walls.
- **Map Placement Blueprint (`MapsConfig.wieden1683`):**
  - **West Kahlenberg Approach (`x < -45`):** Wooded slope with **Pine Pack (`121575291347417`)**, **Birches (`95316078430275`)**, and **Vineyard rows (`75353107946301`, `71490155078457`)** framing `n1`–`n3`.
  - **Central Ottoman Siege Camp (`x: -35..+55`):** Alternating **Tents (`4288562997`, `834305317`)** (recolored crimson/emerald/gold for Ottoman pavilions), **Sandbags (`129073963172340`)**, **Campfires (`8636042955`)**, **Barrels (`102693581342085`)**, and **Cannons (`14361783807`)** along the zig-zag siege trenches.
  - **Kahlenberg Ridge Pad (`n12` at `y +2`):** Elevated artillery/command knoll overlooking the central camp bends.
  - **East Vienna Wall (`x > +80`):** **Stone Wall (`16019689384`)**, **Castle Gate (`130746300760616`)**, **Banners (`8562436264`)**.
