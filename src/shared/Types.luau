--[[
	Types.luau — shared export type definitions for all gameplay shapes.
	PURE: no Roblox namespace. Geometry and color values are plain
	{x,y,z} / {r,g,b} number triples; engine code never constructs Roblox
	datatypes. Returns an empty table — it exists as the single source of
	truth for shared types.
]]

export type Vec3 = { x: number, y: number, z: number }

-- RGB channels in 0..1.
export type ColorRGB = { r: number, g: number, b: number }

export type AttackType = "hitscan" | "projectile"
export type TargetMode = "first" | "last" | "strong" | "closest"
export type Phase = "Lobby" | "Building" | "Defending" | "Intermission" | "Defeat" | "Victory"

export type AbilityEffect =
	| { kind: "slow", multiplier: number, duration: number }
	| { kind: "stun", duration: number }
	| { kind: "damageBoost", multiplier: number }
	| { kind: "multiShot", count: number }

export type AttackBlock = {
	delivery: AttackType,
	damage: number,
	range: number,
	fireRate: number,
	projectileSpeed: number?,
	splashRadius: number?,
	targetMode: TargetMode,
	ability: AbilityEffect?,
}

export type UnitConfig = {
	id: string,
	displayName: string,
	description: string,
	thumbnail: string?,
	factionId: string,
	cost: number,
	size: Vec3,
	targetMode: TargetMode,
	upgrade: {
		maxLevel: number,
		costs: { [number]: number },
		attacks: { [number]: AttackBlock },
	},
	sellRefundRatio: number?,
	unlock: {
		source: "catalog" | "gacha",
		rarity: string?,
		unlockedByDefault: boolean,
	},
}

export type EnemyAbility =
	| { kind: "speedBoost", multiplier: number }
	| { kind: "regen", hpPerSec: number }
	| { kind: "armor", flatReduction: number }

export type EnemyConfig = {
	id: string,
	displayName: string,
	maxHp: number,
	speed: number,
	reward: number,
	damage: number,
	size: Vec3,
	color: ColorRGB,
	abilities: { EnemyAbility }?,
}

export type WaveSpawn = { enemyId: string, count: number, interval: number, delay: number? }

export type Wave = { waveNumber: number, spawns: { WaveSpawn }, rewardBonus: number }

export type Difficulty = {
	id: string,
	displayName: string,
	hpMult: number,
	speedMult: number,
	rewardMult: number,
}

export type EndlessConfig = {
	enabled: boolean,
	startWave: number,
	startReward: number,
	hpGrowth: number,
	speedGrowth: number,
	speedCap: number,
	countGrowth: number,
	rewardGrowth: number,
}

export type MapWaves = {
	mapId: string,
	waves: { Wave },
	endless: EndlessConfig,
	difficulties: { [string]: Difficulty },
}

export type BuildNode = { id: string, position: Vec3, size: Vec3? }

export type WaypointBranch = { weight: number, waypoints: { Vec3 } }

export type WaterZone = { x: number, z: number, width: number, depth: number }

export type MapBounds = { minX: number, maxX: number, minZ: number, maxZ: number }

export type MapConfig = {
	id: string,
	displayName: string,
	waypoints: { Vec3 },
	branches: { WaypointBranch }?,
	buildNodes: { BuildNode },
	waterZones: { WaterZone }?,
	bounds: MapBounds?,
	startLives: number,
	groundColor: ColorRGB,
	pathColor: ColorRGB,
	nodeColor: ColorRGB,
	camera: { position: Vec3, lookAt: Vec3 },
	factionRestriction: string?,
}

export type BalanceConfig = {
	startingManpower: number,
	rewardAttribution: "lastHit",
	defaultSellRefundRatio: number,
	defaultUpgradeCostFactor: number,
	defaultDifficultyId: string,
	summonCost: number,
	summonRarityWeights: { [string]: number },
	summonDuplicateRefundRatio: number,
	placementFootprintRadius: number,
	pathExclusionMargin: number,
	mapPlayableMargin: number,
	intermissionDuration: number,
	speedMultiplierTiers: { number },
	toggleSpeedCooldown: number,
	gameStateThrottleInterval: number,
	simTickHz: number,
	simMaxCatchupTicks: number,
	maxEnemiesAlive: number,
	maxPlayers: number,
	maxUnitsPerPlayer: number,
	voteMajorityRatio: number,
}

export type FactionConfig = {
	id: string,
	displayName: string,
	color: ColorRGB,
	description: string,
	playable: boolean,
}

export type SkinConfig = {
	unitId: string,
	displayName: string,
	color: ColorRGB,
	size: Vec3,
}

return {}
