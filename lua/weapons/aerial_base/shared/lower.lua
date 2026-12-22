SWEP.LoweredOffset = {
    Position = Vector(0, 0, 0),
    Angles = Angle(8, 0, 0)
}

function SWEP:GetDesiredHoldType(lowered)
    if lowered == nil then
        lowered = self:GetLowered()
    end

    local holdType = self.HoldType
    if lowered then
        holdType = aerial.loweredHoldTypes[holdType] or "normal"
    end

    return holdType
end

function SWEP:OnLowerStateChanged(value, old)
    self:FireHook("OnLowerStateChanged", value, old)
    self:SetHoldType(self:GetDesiredHoldType(value))
    if value then
        self:EmitSound("Aerial.Lower")
    else
        self:EmitSound("Aerial.Raise")
    end
end
