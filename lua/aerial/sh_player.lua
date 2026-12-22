local PLAYER_META = FindMetaTable("Player")

function PLAYER_META:GetAerialFiremodeBind()
    local code = self:GetInfoNum("aerial_bind_firemode", 0)
    return code
end

aerial.loweredHoldTypes = {
    ["pistol"] = "normal",
    ["revolver"] = "normal",
    ["duel"] = "normal",
    ["smg"] = "passive",
    ["ar2"] = "passive",
    ["shotgun"] = "passive",
    ["rpg"] = "passive",
    ["physgun"] = "passive",
    ["crossbow"] = "passive",
    ["camera"] = "normal",
    ["slam"] = "normal",
    ["normal"] = "normal",
    ["grenade"] = "normal",
    ["melee"] = "normal",
    ["melee2"] = "normal",
    ["knife"] = "normal",
    ["fist"] = "normal",
    ["passive"] = "passive",
    ["magic"] = "normal"
}
