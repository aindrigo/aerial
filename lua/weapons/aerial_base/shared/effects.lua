local flashes = {
    "muzzleflash_1",
    "muzzleflash_3",
    "muzzleflash_4",
    "muzzleflash_5",
    "muzzleflash_6"
}

function SWEP:AttackEffectMuzzleFlash(id, attackData)
    if self:FireHook("AttackEffectMuzzleFlash", id, attackData) then return end
    if CLIENT and (game.SinglePlayer() or IsFirstTimePredicted()) then
        local data = self:GetAttackTable(id)
        local vm = self:VM()

        local ent = self
        local muzzle
        local attacker = attackData.Attacker
        if IsValid(attacker) and attacker:IsPlayer() and attacker:GetViewEntity() == LocalPlayer() then
            ent = vm
        end

        muzzle = ent:LookupAttachment(
            data.MuzzleAttachment or self.MuzzleAttachment or "muzzle"
        )

        local flashEffect

        if data.MuzzleFlash ~= false then
            if isstring(data.MuzzleFlash) then
                flashEffect = data.MuzzleFlash
            elseif istable(data.MuzzleFlash) then
                flashEffect = data.MuzzleFlash[math.random(#data.MuzzleFlash)]
            else
                flashEffect = flashes[math.random(#flashes)]
            end
        end

        if flashEffect then
            ParticleEffectAttach(
                flashEffect,
                PATTACH_POINT_FOLLOW,
                ent,
                muzzle
            )
        end

        if CLIENT then
            local light = DynamicLight(vm:EntIndex())
            if not light then return aerial.dprint("Dynamic light creation failed") end

            local color = data.MuzzleFlashColor or Color(201, 165, 112)

            light.pos = attacker:GetShootPos()
            light.r = color.r
            light.g = color.g
            light.b = color.b
            light.brightness = 4
            light.decay = 4000
            light.dietime = CurTime() + 1
            light.size = 256
        end
    end
end

function SWEP:_AttackStartLoopingSound(id)
    local data = self:GetAttackTable(id)

    self._loopingAttackSounds = self._loopingAttackSounds or {}
    if not self._loopingAttackSounds[id] then
        local snd = CreateSound(self, data.SoundLooping)
        snd:Play()
        self._loopingAttackSounds[id] = snd
    end
end

function SWEP:_AttackStopLoopingSound(id)
    self._loopingAttackSounds = self._loopingAttackSounds or {}
    if self._loopingAttackSounds[id] then
        local snd = self._loopingAttackSounds[id]
        snd:Stop()
        self._loopingAttackSounds[id] = nil
    end
end
