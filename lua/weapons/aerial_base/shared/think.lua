function SWEP:Think()
    self:FireHook("Think")

    self:ThinkIdle()
    self:ThinkAttacks()
    self:ThinkAim()
    self:ThinkReload()
    self:ThinkLowering()
    self:ThinkCustomRecoilEffects()
    self:ThinkFireMode()
    self:ThinkFlags()
end

function SWEP:ThinkAttacks()
    self:ThinkAttack("Primary", self:GetAttackKey("Primary"))
    self:ThinkAttack("Secondary", self:GetAttackKey("Secondary"))
    self:ThinkCurrentAttack()
end

function SWEP:ThinkAttack(id, key)
    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    local data = self:GetAttackTable(id)

    local attackType = data.AttackType or aerial.enums.ATTACK_TYPE_BULLET
    if attackType == aerial.enums.ATTACK_TYPE_NONE then return end

    if istable(self.Aim) and self.Aim.Enabled ~= false and (self.Aim.Key or IN_ATTACK2) == key then
        aerial.dprint("Warning: conflicting keys for ironsights and attack " .. id)
    end

    local canAttack = self:CanAttack(id)
    local chargeData = data.Charge

    if istable(chargeData) then
        local chargeType = chargeData.Type or aerial.enums.CHARGE_TYPE_RELEASE
        if chargeType ~= aerial.enums.CHARGE_TYPE_RELEASE then
            canAttack = canAttack and ply:KeyDown(key)
        end
    else
        local fireModeId = self:GetAttackFireMode(id)
        local fireMode = self:GetAttackFireModeData(id, fireModeId)
        if fireMode.Automatic then
            canAttack = canAttack and ply:KeyDown(key)
        end
    end

    if canAttack and ply:KeyPressed(key) and (self:GetCurrentAttackTime() < 1 or self:GetCurrentAttackName() == "") then
        self:Attack(id)
    elseif self:GetCurrentAttackName() == id and not canAttack then
        self:AttackCancel(id)
        self:SetChargeTime(0)
        self:SetCurrentAttackTime(0)
        self:SetCurrentAttackName("")
    end

    self:ThinkRecoil(id, data)
end

function SWEP:ThinkAim()
    if not istable(self.Aim) or self.Aim.Enabled == false then return end

    local canAim = self:CanAim()

    local ply = self:GetOwner()
    local key = self.Aim.Key or IN_ATTACK2

    local down = ply:KeyDown(key)
    local state = self:GetAiming()

    if down and not state and canAim then
        self:OnAimStateChange(true)
    elseif (not down or not canAim) and state then
        self:OnAimStateChange(false)
    end
end

function SWEP:ThinkIdle()
    local idleTime = self:GetIdleTime()
    if idleTime <= 0 then return end

    local ct = CurTime()
    if ct > idleTime then
        self:SetIdleTime(0)

        local anim = self:FireHook("GetIdleAnimation")

        local cur = self:GetCurrentAttackName()
        if cur ~= "" then
            local data = self:GetAttackTable(cur)
            if istable(data.Charge) and data.Charge.Enabled ~= false then
                anim = anim or data.Charge.IdleAnimation
            end
        end

        self:PlayAnimation(anim or self.IdleAnimation or ACT_VM_IDLE)
    end
end

function SWEP:ThinkReload()
    local reloadTime = self:GetReloadTime()
    if reloadTime <= 0 then return end

    local id = self:GetReloadName()
    local ct = CurTime()

    local diff = ct - self:GetReloadStartTime()
    if id == "" then return end

    local lastReloadTime = self.m_fLastReloadTime
    if not isnumber(lastReloadTime) then
        lastReloadTime = diff
    end

    local data = self:GetAttackTable(id)
    if istable(data.ReloadSounds) and self:IsViewing() then
        for time, snd in pairs(data.ReloadSounds) do
            if lastReloadTime < time and diff >= time then
                self:EmitSound(snd)
            end
        end
    end


    if ct >= reloadTime then
        self:ReloadAttackTimer(id)
        self.m_fLastReloadTime = nil
        return
    end

    if CLIENT and (IsFirstTimePredicted() or game.SinglePlayer()) then
        self.m_fLastReloadTime = diff
    end

end

function SWEP:ThinkLowering()
    local lowered = self:GetLowered()
    if self.IsAlwaysRaised then
        if lowered then self:SetLowered(false) end
        return
    end

    local ct = CurTime()
    local time = self:GetLowerTime()

    local owner = self:GetOwner()
    local held = owner:KeyDown(IN_RELOAD)

    if time > 0 and ct >= time then
        self:SetLowered(not lowered)
        self:OnLowerStateChanged(not lowered, old)
        self:SetLowerTime(-1)
        return
    end

    if not held and time != 0 then
        self:SetLowerTime(0)
    elseif held and time == 0 then
        self:SetLowerTime(ct + 1)
    end

end

function SWEP:ThinkFireMode()
    local ct = CurTime()
    local nextFire = self:GetFireModeTime()

    if nextFire <= 0 or nextFire > ct then return end
    self:SetFireModeTime(0)
end

function SWEP:ThinkCurrentAttack()
    local attackTime = self:GetCurrentAttackTime()
    local attackName = self:GetCurrentAttackName()

    if attackName == "" then return end

    local data = self:GetAttackTable(attackName)

    local attackType = data.AttackType or aerial.enums.ATTACK_TYPE_BULLET

    local ct = CurTime()
    local ply = self:GetOwner()

    local chargeData = data.Charge

    if istable(chargeData) and chargeData.Enabled ~= false then
        local chargeType = chargeData.Type or aerial.enums.CHARGE_TYPE_RELEASE
        if chargeType == aerial.enums.CHARGE_TYPE_RELEASE then
            local state = self:GetChargeState()
            local down = ply:KeyDown(self:GetAttackKey(data))
            if down and state == aerial.enums.CHARGE_STATE_NONE then
                self:SetChargeState(aerial.enums.CHARGE_STATE_CHARGING)
                return
            elseif down and state == aerial.enums.CHARGE_STATE_CHARGING then return end

            if isnumber(chargeData.FinishDelay) then
                if state == aerial.enums.CHARGE_STATE_CHARGING then
                    self:SetChargeState(aerial.enums.CHARGE_STATE_DELAYING)
                    self:SetChargeTime(attackTime)
                    self:SetCurrentAttackTime(ct + chargeData.FinishDelay)

                    if isstring(chargeData.ReadyAnimation) then
                        self:PlayAnimation(chargeData.ReadyAnimation)
                        self:QueueIdle()
                    end

                    return
                elseif state == aerial.enums.CHARGE_STATE_DELAYING and (ct <= attackTime or self:GetChargeTime() == 0) then
                    return
                else
                    self:SetChargeState(aerial.enums.CHARGE_STATE_NONE)
                    attackTime = self:GetChargeTime()
                    self:SetChargeTime(0)
                end
            end
        elseif chargeType == aerial.enums.CHARGE_TYPE_HOLD then
            if attackTime > ct then return end
        end
    else
        if attackTime > ct then return end
        self:SetCurrentAttackTime(0)
        self:SetCurrentAttackName("")
    end

    local attackData = self:BuildAttackData(attackName)
    if istable(chargeData) and chargeData.Enabled ~= false then
        local data = {
            Start = attackTime,
            End = ct
        }

        if chargeData.Type == aerial.enums.CHARGE_TYPE_RELEASE and isnumber(chargeData.HoldTime) then
            data.Fraction = math.max(math.min(data.End - data.Start, chargeData.HoldTime) / chargeData.HoldTime, 0)
        end

        attackData.Charge = data
    end

    if attackType == aerial.enums.ATTACK_TYPE_MELEE then
        self:AttackMeleePerform(attackName, attackData)
    elseif attackType == aerial.enums.ATTACK_TYPE_BULLET then
        self:AttackBulletPerform(attackName, attackData)
    elseif attackType == aerial.enums.ATTACK_TYPE_PROJECTILE then
        self:AttackProjectilePerform(attackName, attackData)
    end
end

function SWEP:ThinkFlags()
    for name, data in pairs(self:GetAttackTables()) do
        if not isnumber(data.Flags) then continue end

        if SERVER and bit.band(data.Flags, aerial.enums.ATTACK_FLAGS_REMOVE_ON_ZERO_AMMO) == aerial.enums.ATTACK_FLAGS_REMOVE_ON_ZERO_AMMO then
            local ammoCount = self:GetAttackMagazineCount(name)
            if ammoCount < 1 then
                self:Remove()
            end
        end
    end
end


function SWEP:ThinkCustomRecoilEffects()
    local ft = FrameTime()

    local targetPosition = self:GetCustomRecoilTargetPosition()
    local targetAngles = self:GetCustomRecoilTargetAngles()

    local currentPosition = self:GetCustomRecoilPosition()
    local currentAngles = self:GetCustomRecoilAngles()

    local mode = self:GetCustomRecoilMode()

    if currentPosition == targetPosition and currentAngles == targetAngles then
        if mode == aerial.enums.CUSTOM_RECOIL_MODE_COMPENSATING then
            return
        end

        mode = aerial.enums.CUSTOM_RECOIL_MODE_COMPENSATING
        targetPosition = Vector()
        targetAngles = Angle()

        self:SetCustomRecoilMode(mode)
        self:SetCustomRecoilTargetPosition(targetPosition)
        self:SetCustomRecoilTargetAngles(targetAngles)
    end

    local speed = mode == aerial.enums.CUSTOM_RECOIL_MODE_COMPENSATING and 8 or 48

    speed = ft * speed
    currentPosition = aerial.math.Lerp(speed, currentPosition, targetPosition)
    currentAngles = aerial.math.Lerp(speed, currentAngles, targetAngles)

    self:SetCustomRecoilPosition(currentPosition)
    self:SetCustomRecoilAngles(currentAngles)
end
