# Modular Unit R6 Assets (`assets/models/modular/`)

Individual Roblox Studio-ready `MeshPart` / `Accessory` `.glb` assets split cleanly from [musketeer_progression.blend](../../assets/models/musketeer_progression.blend) and [pikeman_progression.blend](../../assets/models/pikeman_progression.blend).
All **74 parts** (`42` Musketeer + `32` Pikeman) are exported via `roblox_gltf` (`1 stud = 0.28 m`) and passed `qa_check` (`--profile roblox`: `0` errors, `0` floating parts, `0` z-fighting, unused material slots stripped).

- **Master Kit Scenes:** [musketeer_modular_kit.blend](../../assets/models/modular/musketeer_modular_kit.blend) x [pikeman_modular_kit.blend](../../assets/models/modular/pikeman_modular_kit.blend)
- **Machine-Readable Manifest:** [modular_manifest.json](../../assets/models/modular/modular_manifest.json)

## Studio Assembly Notes

- Attach `Torso`-origin items (`Coat`, `Armor`, `Belt`, `Bandolier`, `Acc`, `Szabla`) directly at the unit `Torso` center (`CFrame = Torso.CFrame`).
- Attach `Head`-origin items (`Head_Face`, `Acc_Mustache`, `Hat`, `Helmet`) directly at the unit `Head` center (`CFrame = Head.CFrame`).
- Attach `Sleeve`/`Hand` and `Boot`/`Breeches` pieces directly at their respective R6 limb centers (`LeftArm`, `RightArm`, `LeftLeg`, `RightLeg`).
- Weapons (`Musket`, `Ramrod`, `ShootingFork`, `Pike`, `Partizan`) use grip/base origins ready for `Motor6D` or `Tool` rigging.

## 1. Musketeer Modular Kit (42 Assets)

| Asset | Tris | Size (`X x Y x Z` studs) | KB | Materials | Attachment Origin |
|---|---:|---|---:|---|---|
| [Mus_Head_Face.glb](../../assets/models/modular/musketeer/Mus_Head_Face.glb) | `468` | `1.2 x 1.27 x 1.21` | `35.4` | `M_Skin`, `M_DarkHair`, `M_EyeInk` | R6 Head center (0, 0, 1.29 m) |
| [Mus_Acc_Mustache.glb](../../assets/models/modular/musketeer/Mus_Acc_Mustache.glb) | `68` | `0.88 x 0.19 x 0.14` | `5.9` | `M_DarkHair` | R6 Head center (0, 0, 1.29 m) |
| [Mus_Hand_Left.glb](../../assets/models/modular/musketeer/Mus_Hand_Left.glb) | `44` | `0.88 x 0.88 x 0.46` | `4.5` | `M_Skin` | R6 LeftArm center (-0.435, 0, 0.84 m) |
| [Mus_Hand_Right.glb](../../assets/models/modular/musketeer/Mus_Hand_Right.glb) | `44` | `0.88 x 0.88 x 0.46` | `4.5` | `M_Skin` | R6 RightArm center (+0.435, 0, 0.84 m) |
| [Mus_Boot_Left.glb](../../assets/models/modular/musketeer/Mus_Boot_Left.glb) | `132` | `0.99 x 1.14 x 1.33` | `11.0` | `M_Leather` | R6 LeftLeg center (-0.144, 0, 0.28 m) |
| [Mus_Boot_Right.glb](../../assets/models/modular/musketeer/Mus_Boot_Right.glb) | `132` | `0.99 x 1.14 x 1.33` | `11.0` | `M_Leather` | R6 RightLeg center (+0.144, 0, 0.28 m) |
| [Mus_Weapon_Ramrod.glb](../../assets/models/modular/musketeer/Mus_Weapon_Ramrod.glb) | `64` | `0.11 x 3.25 x 0.11` | `5.2` | `M_Steel` | Ramrod breech end |
| [Mus_Hat_Lv1_Kolpak.glb](../../assets/models/modular/musketeer/Mus_Hat_Lv1_Kolpak.glb) | `308` | `1.49 x 1.45 x 0.68` | `18.1` | `M_DarkFur`, `M_DarkWood` | R6 Head center (0, 0, 1.29 m) |
| [Mus_Sleeve_Lv1_Left.glb](../../assets/models/modular/musketeer/Mus_Sleeve_Lv1_Left.glb) | `88` | `1.02 x 1.02 x 1.64` | `7.8` | `M_LevyBrickRed` | R6 LeftArm center |
| [Mus_Sleeve_Lv1_Right.glb](../../assets/models/modular/musketeer/Mus_Sleeve_Lv1_Right.glb) | `88` | `1.02 x 1.02 x 1.64` | `7.8` | `M_LevyBrickRed` | R6 RightArm center |
| [Mus_Breeches_Lv1_Left.glb](../../assets/models/modular/musketeer/Mus_Breeches_Lv1_Left.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_LevyBrickRed` | R6 LeftLeg center |
| [Mus_Breeches_Lv1_Right.glb](../../assets/models/modular/musketeer/Mus_Breeches_Lv1_Right.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_LevyBrickRed` | R6 RightLeg center |
| [Mus_Bandolier_Lv1.glb](../../assets/models/modular/musketeer/Mus_Bandolier_Lv1.glb) | `1632` | `1.92 x 1.3 x 2.0` | `104.9` | `M_Leather`, `M_Wood`, `M_RopeSash` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Coat_Lv1_LevyZupan.glb](../../assets/models/modular/musketeer/Mus_Coat_Lv1_LevyZupan.glb) | `416` | `2.07 x 1.07 x 2.68` | `31.7` | `M_LevyBrickRed`, `M_RopeSash` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Belt_Lv1_RopeSash.glb](../../assets/models/modular/musketeer/Mus_Belt_Lv1_RopeSash.glb) | `100` | `2.1 x 1.17 x 0.81` | `8.6` | `M_RopeSash` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Weapon_Lv1_Musket.glb](../../assets/models/modular/musketeer/Mus_Weapon_Lv1_Musket.glb) | `252` | `0.28 x 5.64 x 0.85` | `20.0` | `M_Wood`, `M_Steel`, `M_RopeSash` | Trigger grip center (-Y barrel forward) |
| [Mus_Weapon_Lv1_ShootingFork.glb](../../assets/models/modular/musketeer/Mus_Weapon_Lv1_ShootingFork.glb) | `180` | `0.55 x 0.17 x 4.15` | `12.8` | `M_Wood`, `M_DarkWood` | Bottom spike tip (z = 0) |
| [Mus_Hat_Lv2_Cavalier.glb](../../assets/models/modular/musketeer/Mus_Hat_Lv2_Cavalier.glb) | `624` | `2.21 x 2.63 x 0.86` | `41.2` | `M_BlackFelt`, `M_FeatherWhite` | R6 Head center (0, 0, 1.29 m) |
| [Mus_Sleeve_Lv2_Left.glb](../../assets/models/modular/musketeer/Mus_Sleeve_Lv2_Left.glb) | `88` | `1.02 x 1.02 x 1.64` | `8.7` | `M_PLCCrimson`, `M_Leather` | R6 LeftArm center |
| [Mus_Sleeve_Lv2_Right.glb](../../assets/models/modular/musketeer/Mus_Sleeve_Lv2_Right.glb) | `88` | `1.02 x 1.02 x 1.64` | `8.7` | `M_PLCCrimson`, `M_Leather` | R6 RightArm center |
| [Mus_Breeches_Lv2_Left.glb](../../assets/models/modular/musketeer/Mus_Breeches_Lv2_Left.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_PLCCrimson` | R6 LeftLeg center |
| [Mus_Breeches_Lv2_Right.glb](../../assets/models/modular/musketeer/Mus_Breeches_Lv2_Right.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_PLCCrimson` | R6 RightLeg center |
| [Mus_Bandolier_Lv2.glb](../../assets/models/modular/musketeer/Mus_Bandolier_Lv2.glb) | `1632` | `1.94 x 1.36 x 2.0` | `104.9` | `M_Leather`, `M_Wood`, `M_Brass` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Coat_Lv2_CrimsonZupan.glb](../../assets/models/modular/musketeer/Mus_Coat_Lv2_CrimsonZupan.glb) | `196` | `2.07 x 1.07 x 2.68` | `14.5` | `M_PLCCrimson` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Coat_Lv2_BuffVest.glb](../../assets/models/modular/musketeer/Mus_Coat_Lv2_BuffVest.glb) | `220` | `2.05 x 1.11 x 1.64` | `18.5` | `M_BuffLeather`, `M_Brass` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Belt_Lv2_CrimsonSash.glb](../../assets/models/modular/musketeer/Mus_Belt_Lv2_CrimsonSash.glb) | `88` | `2.14 x 1.23 x 0.85` | `7.8` | `M_PLCCrimson` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Acc_Lv2_BrassHipFlask.glb](../../assets/models/modular/musketeer/Mus_Acc_Lv2_BrassHipFlask.glb) | `64` | `0.34 x 0.34 x 0.54` | `5.2` | `M_Brass` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Weapon_Lv2_Musket.glb](../../assets/models/modular/musketeer/Mus_Weapon_Lv2_Musket.glb) | `252` | `0.28 x 5.64 x 0.85` | `20.0` | `M_Wood`, `M_Steel`, `M_Brass` | Trigger grip center (-Y barrel forward) |
| [Mus_Weapon_Lv2_ShootingFork.glb](../../assets/models/modular/musketeer/Mus_Weapon_Lv2_ShootingFork.glb) | `180` | `0.55 x 0.17 x 4.15` | `12.8` | `M_Wood`, `M_Steel` | Bottom spike tip (z = 0) |
| [Mus_Hat_Lv3_RoyalCavalier.glb](../../assets/models/modular/musketeer/Mus_Hat_Lv3_RoyalCavalier.glb) | `684` | `2.21 x 2.63 x 1.02` | `47.6` | `M_BlackFelt`, `M_GoldTrim`, `M_FeatherWhite`, `M_PLCCrimson` | R6 Head center (0, 0, 1.29 m) |
| [Mus_Sleeve_Lv3_Left.glb](../../assets/models/modular/musketeer/Mus_Sleeve_Lv3_Left.glb) | `132` | `1.05 x 1.05 x 1.64` | `12.8` | `M_RoyalCrimson`, `M_Leather`, `M_GoldTrim` | R6 LeftArm center |
| [Mus_Sleeve_Lv3_Right.glb](../../assets/models/modular/musketeer/Mus_Sleeve_Lv3_Right.glb) | `132` | `1.05 x 1.05 x 1.64` | `12.8` | `M_RoyalCrimson`, `M_Leather`, `M_GoldTrim` | R6 RightArm center |
| [Mus_Breeches_Lv3_Left.glb](../../assets/models/modular/musketeer/Mus_Breeches_Lv3_Left.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_RoyalCrimson` | R6 LeftLeg center |
| [Mus_Breeches_Lv3_Right.glb](../../assets/models/modular/musketeer/Mus_Breeches_Lv3_Right.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_RoyalCrimson` | R6 RightLeg center |
| [Mus_Bandolier_Lv3.glb](../../assets/models/modular/musketeer/Mus_Bandolier_Lv3.glb) | `1632` | `1.92 x 1.3 x 2.0` | `104.9` | `M_Leather`, `M_Wood`, `M_GoldTrim` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Coat_Lv3_RoyalZupan.glb](../../assets/models/modular/musketeer/Mus_Coat_Lv3_RoyalZupan.glb) | `888` | `2.11 x 1.11 x 2.69` | `66.7` | `M_RoyalCrimson`, `M_GoldTrim` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Armor_Lv3_SteelGorget.glb](../../assets/models/modular/musketeer/Mus_Armor_Lv3_SteelGorget.glb) | `136` | `0.89 x 1.18 x 0.37` | `11.9` | `M_GoldTrim`, `M_Steel` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Belt_Lv3_PasKontuszowy.glb](../../assets/models/modular/musketeer/Mus_Belt_Lv3_PasKontuszowy.glb) | `176` | `2.19 x 1.27 x 0.96` | `15.2` | `M_GoldTrim`, `M_PLCCrimson` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Acc_Lv3_GoldHipFlask.glb](../../assets/models/modular/musketeer/Mus_Acc_Lv3_GoldHipFlask.glb) | `64` | `0.36 x 0.36 x 0.54` | `5.2` | `M_GoldTrim` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Weapon_Lv3_Szabla.glb](../../assets/models/modular/musketeer/Mus_Weapon_Lv3_Szabla.glb) | `84` | `0.18 x 2.15 x 1.23` | `8.1` | `M_Leather`, `M_GoldTrim` | R6 Torso center (0, 0, 0.84 m) |
| [Mus_Weapon_Lv3_Musket.glb](../../assets/models/modular/musketeer/Mus_Weapon_Lv3_Musket.glb) | `252` | `0.28 x 5.64 x 0.85` | `20.0` | `M_Wood`, `M_Steel`, `M_GoldTrim` | Trigger grip center (-Y barrel forward) |
| [Mus_Weapon_Lv3_ShootingFork.glb](../../assets/models/modular/musketeer/Mus_Weapon_Lv3_ShootingFork.glb) | `180` | `0.55 x 0.17 x 4.15` | `12.8` | `M_Wood`, `M_Brass` | Bottom spike tip (z = 0) |

## 2. Pikeman Modular Kit (32 Assets)

| Asset | Tris | Size (`X x Y x Z` studs) | KB | Materials | Attachment Origin |
|---|---:|---|---:|---|---|
| [Pik_Head_Face.glb](../../assets/models/modular/pikeman/Pik_Head_Face.glb) | `468` | `1.2 x 1.27 x 1.21` | `35.4` | `M_Skin`, `M_DarkHair`, `M_EyeInk` | R6 Head center (0, 0, 1.29 m) |
| [Pik_Hand_Left.glb](../../assets/models/modular/pikeman/Pik_Hand_Left.glb) | `44` | `0.88 x 0.88 x 0.46` | `4.5` | `M_Skin` | R6 LeftArm center |
| [Pik_Hand_Right.glb](../../assets/models/modular/pikeman/Pik_Hand_Right.glb) | `44` | `0.88 x 0.88 x 0.46` | `4.5` | `M_Skin` | R6 RightArm center |
| [Pik_Boot_Left.glb](../../assets/models/modular/pikeman/Pik_Boot_Left.glb) | `132` | `0.99 x 1.14 x 1.33` | `11.0` | `M_Leather` | R6 LeftLeg center |
| [Pik_Boot_Right.glb](../../assets/models/modular/pikeman/Pik_Boot_Right.glb) | `132` | `0.99 x 1.14 x 1.33` | `11.0` | `M_Leather` | R6 RightLeg center |
| [Pik_Helmet_Lv1_KettleHat.glb](../../assets/models/modular/pikeman/Pik_Helmet_Lv1_KettleHat.glb) | `448` | `2.04 x 2.04 x 0.86` | `28.5` | `M_Steel` | R6 Head center (0, 0, 1.29 m) |
| [Pik_Sleeve_Lv1_Left.glb](../../assets/models/modular/pikeman/Pik_Sleeve_Lv1_Left.glb) | `88` | `1.02 x 1.02 x 1.64` | `7.8` | `M_LevyBrickRed` | R6 LeftArm center |
| [Pik_Sleeve_Lv1_Right.glb](../../assets/models/modular/pikeman/Pik_Sleeve_Lv1_Right.glb) | `88` | `1.02 x 1.02 x 1.64` | `7.8` | `M_LevyBrickRed` | R6 RightArm center |
| [Pik_Breeches_Lv1_Left.glb](../../assets/models/modular/pikeman/Pik_Breeches_Lv1_Left.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_LevyBrickRed` | R6 LeftLeg center |
| [Pik_Breeches_Lv1_Right.glb](../../assets/models/modular/pikeman/Pik_Breeches_Lv1_Right.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_LevyBrickRed` | R6 RightLeg center |
| [Pik_Coat_Lv1_LevyZupan.glb](../../assets/models/modular/pikeman/Pik_Coat_Lv1_LevyZupan.glb) | `448` | `2.06 x 1.06 x 2.66` | `34.1` | `M_LevyBrickRed`, `M_RopeSash` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Belt_Lv1_RopeSash.glb](../../assets/models/modular/pikeman/Pik_Belt_Lv1_RopeSash.glb) | `88` | `2.1 x 1.17 x 0.82` | `7.8` | `M_RopeSash` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Weapon_Lv1_Pike.glb](../../assets/models/modular/pikeman/Pik_Weapon_Lv1_Pike.glb) | `216` | `0.38 x 0.17 x 8.14` | `16.1` | `M_Wood`, `M_Steel`, `M_RopeSash` | Bottom butt spike (z = 0) |
| [Pik_Helmet_Lv2_CabassetMorion.glb](../../assets/models/modular/pikeman/Pik_Helmet_Lv2_CabassetMorion.glb) | `752` | `1.49 x 2.0 x 1.62` | `51.9` | `M_Steel`, `M_Brass`, `M_PLCCrimson`, `M_FeatherWhite` | R6 Head center (0, 0, 1.29 m) |
| [Pik_Sleeve_Lv2_Left.glb](../../assets/models/modular/pikeman/Pik_Sleeve_Lv2_Left.glb) | `88` | `1.02 x 1.02 x 1.64` | `8.7` | `M_PLCCrimson`, `M_Leather` | R6 LeftArm center |
| [Pik_Sleeve_Lv2_Right.glb](../../assets/models/modular/pikeman/Pik_Sleeve_Lv2_Right.glb) | `88` | `1.02 x 1.02 x 1.64` | `8.7` | `M_PLCCrimson`, `M_Leather` | R6 RightArm center |
| [Pik_Breeches_Lv2_Left.glb](../../assets/models/modular/pikeman/Pik_Breeches_Lv2_Left.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_PLCCrimson` | R6 LeftLeg center |
| [Pik_Breeches_Lv2_Right.glb](../../assets/models/modular/pikeman/Pik_Breeches_Lv2_Right.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_PLCCrimson` | R6 RightLeg center |
| [Pik_Coat_Lv2_CrimsonZupan.glb](../../assets/models/modular/pikeman/Pik_Coat_Lv2_CrimsonZupan.glb) | `184` | `1.98 x 0.98 x 2.16` | `14.6` | `M_PLCCrimson`, `M_Brass` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Armor_Lv2_CuirassTassets.glb](../../assets/models/modular/pikeman/Pik_Armor_Lv2_CuirassTassets.glb) | `1032` | `2.05 x 1.32 x 2.8` | `78.2` | `M_Steel`, `M_Leather`, `M_Brass` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Belt_Lv2_LeatherWaist.glb](../../assets/models/modular/pikeman/Pik_Belt_Lv2_LeatherWaist.glb) | `88` | `2.11 x 1.24 x 0.26` | `8.7` | `M_Leather`, `M_Brass` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Weapon_Lv2_Pike.glb](../../assets/models/modular/pikeman/Pik_Weapon_Lv2_Pike.glb) | `272` | `0.38 x 1.42 x 8.14` | `21.5` | `M_Wood`, `M_Steel`, `M_Brass`, `M_PLCCrimson`, `M_FeatherWhite` | Bottom butt spike (z = 0) |
| [Pik_Helmet_Lv3_RoyalSzyszak.glb](../../assets/models/modular/pikeman/Pik_Helmet_Lv3_RoyalSzyszak.glb) | `768` | `1.49 x 2.0 x 1.79` | `53.2` | `M_Steel`, `M_GoldTrim`, `M_PLCCrimson`, `M_FeatherWhite` | R6 Head center (0, 0, 1.29 m) |
| [Pik_Sleeve_Lv3_Left.glb](../../assets/models/modular/pikeman/Pik_Sleeve_Lv3_Left.glb) | `132` | `1.05 x 1.05 x 1.64` | `12.8` | `M_RoyalCrimson`, `M_Leather`, `M_GoldTrim` | R6 LeftArm center |
| [Pik_Sleeve_Lv3_Right.glb](../../assets/models/modular/pikeman/Pik_Sleeve_Lv3_Right.glb) | `132` | `1.05 x 1.05 x 1.64` | `12.8` | `M_RoyalCrimson`, `M_Leather`, `M_GoldTrim` | R6 RightArm center |
| [Pik_Breeches_Lv3_Left.glb](../../assets/models/modular/pikeman/Pik_Breeches_Lv3_Left.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_RoyalCrimson` | R6 LeftLeg center |
| [Pik_Breeches_Lv3_Right.glb](../../assets/models/modular/pikeman/Pik_Breeches_Lv3_Right.glb) | `44` | `0.93 x 0.93 x 0.79` | `4.5` | `M_RoyalCrimson` | R6 RightLeg center |
| [Pik_Coat_Lv3_RoyalZupan.glb](../../assets/models/modular/pikeman/Pik_Coat_Lv3_RoyalZupan.glb) | `272` | `2.12 x 1.12 x 2.7` | `21.1` | `M_RoyalCrimson`, `M_GoldTrim` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Armor_Lv3_Karacena.glb](../../assets/models/modular/pikeman/Pik_Armor_Lv3_Karacena.glb) | `1536` | `1.84 x 1.25 x 1.76` | `114.9` | `M_Steel`, `M_Leather`, `M_GoldTrim` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Belt_Lv3_PasKontuszowy.glb](../../assets/models/modular/pikeman/Pik_Belt_Lv3_PasKontuszowy.glb) | `220` | `2.19 x 1.32 x 1.04` | `18.5` | `M_GoldTrim`, `M_PLCCrimson` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Weapon_Lv3_Szabla.glb](../../assets/models/modular/pikeman/Pik_Weapon_Lv3_Szabla.glb) | `128` | `0.15 x 2.25 x 1.43` | `11.4` | `M_Leather`, `M_GoldTrim` | R6 Torso center (0, 0, 0.84 m) |
| [Pik_Weapon_Lv3_Partizan.glb](../../assets/models/modular/pikeman/Pik_Weapon_Lv3_Partizan.glb) | `316` | `0.62 x 0.33 x 8.14` | `23.3` | `M_DarkWood`, `M_Steel`, `M_GoldTrim`, `M_PLCCrimson` | Bottom butt spike (z = 0) |
