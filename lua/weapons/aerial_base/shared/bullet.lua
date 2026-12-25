function SWEP:AttackBullet(id)
    if self:FireHook("AttackBullet", id) then return end
    self:AttackBulletPreEffects(id)
    self:AttackSchedule(id, self.AttackBulletPerform)
end

function SWEP:AttackBulletPerform(id, attackData)
    if self:FireHook("AttackBulletPerform", id, attackData) then return end

    local ply = attackData.Attacker
    local data = self:GetAttackTable(id)

    local magazineCount = self:GetAttackMagazineCount(id)
    attackData.Delay = attackData.Delay or data.Delay or 0.1

    local fireMode = self:GetAttackFireModeData(id, self:GetAttackFireMode(id))
    local chargeData = data.Charge

    local attackTime = CurTime()
    attackTime = attackTime + attackData.Delay

    local key = self:GetAttackKey(data)
    local keyDown = ply:KeyDown(key)


    local ammoPenalty = attackData.AmmoPenalty or data.AmmoPenalty or 1
    if magazineCount < ammoPenalty then
        if data.EmptyAnimation then
            self:PlayAnimation(data.EmptyAnimation)
            self:QueueIdle()
        end

        if data.SoundLooping then
            self:_AttackStopLoopingSound(id)
        end

        if data.EmptySound then
            self:EmitSound(data.EmptySound, SNDLVL_NORM)
        end

        self:SetCurrentAttackTime(0)
        self:SetCurrentAttackName("")
        return
    end

    local isBursting = isnumber(fireMode.Burst)
    if isBursting then
        self:SetBurstFireCount(self:GetBurstFireCount() + 1)
    end

    if not istable(chargeData) or chargeData.Enabled == false then
        if fireMode.Automatic and keyDown then
            self:SetCurrentAttackName(id)
            self:SetCurrentAttackTime(attackTime)
        elseif not fireMode.Automatic then
            if isBursting then
                if self:GetBurstFireCount() >= fireMode.Burst then
                    self:SetBurstFireCount(0)
                    self:SetCurrentAttackName("")
                    self:SetCurrentAttackTime(0)

                    self:SetNextAttack(id, attackTime)
                else
                    self:SetCurrentAttackName(id)
                    self:SetCurrentAttackTime(attackTime)
                end
            else
                self:SetNextAttack(id, attackTime)
            end
        end
    else
        if fireMode.Automatic and keyDown then
            self:SetCurrentAttackName(id)
            self:SetCurrentAttackTime(attackTime)
        elseif not fireMode.Automatic then
            if isBursting then
                if self:GetBurstFireCount() >= fireMode.Burst then
                    self:SetBurstFireCount(0)
                    self:SetCurrentAttackName("")
                    self:SetCurrentAttackTime(0)

                    self:SetNextAttack(id, attackTime)
                else
                    self:SetCurrentAttackName(id)
                    self:SetCurrentAttackTime(attackTime)
                end
            else
                self:SetCurrentAttackName("")
                self:SetCurrentAttackTime(0)

                self:SetNextAttack(id, attackTime)
            end
        end
    end

    self:AttackTakeAmmo(id, attackData, ammoPenalty)

    attackData.Delay = attackData.Delay or delay
    attackData.Damage = attackData.Damage or data.Damage
    attackData.DamageType = attackData.DamageType or data.DamageType or DMG_BULLET
    attackData.Traces = {}

    attackData.Recoil = self:AttackCalculateRecoil(id, data, attackData)
    self:SetShot(self:GetShot() + 1)
    self:SetLastShootTime(CurTime()) -- HACK

    ply:LagCompensation(true)
    for i = 1, (data.ShotCount or 1) do
        local traceResult = self:AttackBulletTrace(id, attackData, i)

        if traceResult.Hit and IsValid(traceResult.Entity) then
            self:AttackHitEntity(id, attackData, traceResult)
        end

        table.insert(attackData.Traces, traceResult)
    end
    ply:LagCompensation(false)

    self:AttackBulletEffects(id, attackData)

    self.m_tLastAttacks = self.m_tLastAttacks or {}
    self.m_tLastAttacks[id] = attackData
end

function SWEP:AttackBulletTrace(id, attackData, index)
    local hookResult = self:FireHook("AttackBulletTrace", id, attackData, index)
    if istable(hookResult) then
        return hookResult
    end

    local ply = attackData.Attacker

    local data = self:GetAttackTable(id)
    local spread = self:AttackCalculateFinalShotPlacement(id, data, attackData, index)

    local direction = ply:GetAimVector()
    local angle = direction:Angle()

    angle:RotateAroundAxis(angle:Right(), spread.x)
    angle:RotateAroundAxis(angle:Up(), spread.z)

    direction = angle:Forward()

    local startPosition = ply:GetShootPos()
    local endPosition = startPosition + direction * (data.Distance or 8192)

    local traceData = {}
    traceData.start = startPosition
    traceData.endpos = endPosition
    traceData.filter = { self, ply }
    traceData.mask = MASK_SHOT

    local traceResult = util.TraceLine(traceData)

    if CLIENT then
        debugoverlay.Line(traceData.start, traceResult.HitPos, 5, ColorRand(false), false)
    end

    return traceResult
end

function SWEP:AttackBulletPreEffects(id)
    if self:FireHook("AttackBulletPreEffects", id) then return end

    local data = self:GetAttackTable(id)
    local chargeData = data.Charge
    if istable(chargeData) and isstring(chargeData.StartSound) then
        self:EmitSound(chargeData.StartSound)
    end
end

function SWEP:AttackBulletEffects(id, attackData)
    if self:FireHook("AttackBulletEffects", id, attackData) then return end

    local data = self:GetAttackTable(id)

    local attacker = attackData.Attacker
    attacker:SetAnimation(PLAYER_ATTACK1)

    if isstring(data.SoundLooping) then
        self:_AttackStartLoopingSound(id)
    elseif isstring(data.Sound) then
        self:EmitSound(data.Sound, SNDLVL_GUNFIRE, 100, 1, CHAN_WEAPON)
    end

    if isstring(data.SoundLayer) then
        self:EmitSound(data.SoundLayer, SNDLVL_GUNFIRE)
    elseif istable(data.SoundLayer) then
        self:EmitSound(data.SoundLayer[math.random(#data.SoundLayer)], SNDLVL_GUNFIRE)
    end

    local currentMagazine = self:GetAttackMagazineCount(id)
    local shootAnimation = attackData.Animation or data.ShootAnimation or ACT_VM_PRIMARYATTACK

    if currentMagazine < 1 and data.LastShootAnimation then
        shootAnimation = data.LastShootAnimation
    end

    local recoilEffects = data.Recoil.Effects or {}
    if (self:GetAiming() and not data.ShootAnimationAiming) or recoilEffects.Always then
        if recoilEffects.UseShootAnimation or recoilEffects.Disabled then
            self:PlayAnimation(shootAnimation)
            self:QueueIdle()
        end

        if not recoilEffects.Disabled then
            local force = recoilEffects.Force
            if not force then
                force = (attackData.Damage * (attackData.ShotCount or 1)) / 12
            end

            force = force + math.abs(attackData.Recoil.z * 0.2)

            local yaw = attackData.Recoil.x * 0.2
            if isnumber(recoilEffects.YawMultiplier) then
                yaw = yaw * recoilEffects.YawMultiplier
            end

            local pitch = -force

            self:SetRecoilFXMode(aerial.enums.CUSTOM_RECOIL_MODE_KICKBACK)
            self:SetRecoilFXTargetPosition(Vector(0, 0, -pitch * 0.4))
            self:SetRecoilFXTargetAngles(Angle(pitch, yaw, 0))
        end
    else
        self:PlayAnimation(shootAnimation)
        self:QueueIdle()
    end


    for _, traceResult in ipairs(attackData.Traces) do
        if not traceResult.Hit or not (game.SinglePlayer() or IsFirstTimePredicted()) then continue end
        local impactEffect = EffectData()
        impactEffect:SetOrigin(traceResult.HitPos)
        impactEffect:SetStart(traceResult.StartPos)
        impactEffect:SetSurfaceProp(traceResult.SurfaceProps)
        impactEffect:SetEntity(traceResult.Entity)
        impactEffect:SetHitBox(traceResult.HitBoxBone or 0)
        impactEffect:SetDamageType(attackData.DamageType)

        util.Effect("Impact", impactEffect, true, false)

        if traceResult.MatType == MAT_FLESH then
            impactEffect = EffectData()
            impactEffect:SetOrigin(traceResult.HitPos)
            impactEffect:SetNormal(traceResult.Normal)

            util.Effect("BloodImpact", impactEffect, true, false)
        elseif traceResult.MatType == MAT_METAL then
            impactEffect = EffectData()
            impactEffect:SetOrigin(traceResult.HitPos)
            impactEffect:SetNormal(traceResult.Normal)

            util.Effect("MetalSpark", impactEffect, true, false)
        elseif traceResult.MatType == MAT_GLASS then
            impactEffect = EffectData()
            impactEffect:SetOrigin(traceResult.HitPos)
            impactEffect:SetNormal(traceResult.Normal)

            util.Effect("GlassImpact", impactEffect, true, false)
        end
    end

    self:AttackEffectMuzzleFlash(id, attackData)
    self:AttackEffectRecoil(id, attackData)


--     if CLIENT and attacker == GetViewEntity() then
--         local forceX = data.Recoil.ForceX or 1
--         local forceZ = data.Recoil.ForceZ or 1
--
--         local eyeAng = attacker:EyeAngles()
--         eyeAng.p = eyeAng.p + math.abs(attackData.Recoil.z) * -0.3 * forceZ
--         eyeAng.y = eyeAng.y + attackData.Recoil.x * 0.3 * forceX
--
--         attacker:SetEyeAngles(eyeAng)
--         --- dirty stinky hack
--         self.m_aLastEyeAng = attacker:EyeAngles()
--
--     end
end

function SWEP:AttackBulletCancel(id)
    local data = self:GetAttackTable(id)
    if isstring(data.SoundLooping) then
        self:_AttackStopLoopingSound(id)
    end
end
