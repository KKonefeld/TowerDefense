--[[
	AbilityEffects.luau — pure effect math (no Roblox namespace).
	slow/stun/damageBoost/multiShot are unit attack abilities;
	speedBoost/regen/armor are enemy abilities. Combat and EnemyService
	compose these primitives on the server.
]]

local AbilityEffects = {}

-- Returns the slowed speed: speed * multiplier.
function AbilityEffects.applySlow(speed, effect)
	return speed * effect.multiplier
end

-- Returns the stun duration applied by the effect (seconds).
function AbilityEffects.applyStun(effect)
	return effect.duration
end

-- Armor reduces damage by floor(flatReduction); never below 0.
function AbilityEffects.damageWithArmor(damage, flatReduction)
	local reduced = damage - math.floor(flatReduction)
	if reduced < 0 then
		reduced = 0
	end
	return reduced
end

-- One regen tick: currentHp + hpPerSec * dt, clamped at maxHp.
function AbilityEffects.regenTick(currentHp, maxHp, hpPerSec, dt)
	local regened = currentHp + hpPerSec * dt
	if regened > maxHp then
		regened = maxHp
	end
	return regened
end

function AbilityEffects.applySpeedBoost(speed, multiplier)
	return speed * multiplier
end

function AbilityEffects.applyDamageBoost(damage, multiplier)
	return damage * multiplier
end

function AbilityEffects.multiShotCount(effect)
	return effect.count
end

return AbilityEffects
