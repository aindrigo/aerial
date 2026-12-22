aerial.sound = aerial.sound or {}

function aerial.sound.DefineHandlingSound(name, path)
    if isstring(path) then
        util.PrecacheSound(path)
    elseif istable(path) then
        for _, p in ipairs(path) do
            util.PrecacheSound(p)
        end
    end

    sound.Add({
        name = name,
        sound = path,
        channel = CHAN_STATIC
    })
end

function aerial.sound.DefineFiringSound(name, path, pitchRange)
    if isstring(path) then
        util.PrecacheSound(path)
    elseif istable(path) then
        for _, p in ipairs(path) do
            util.PrecacheSound(p)
        end
    end

    if pitchRange == nil then
        pitchRange = { 99, 101 }
    elseif isnumber(pitchRange) then
        pitchRange = { 100 - pitchRange, 100 + pitchRange }
    end

    sound.Add({
        name = name,
        sound = path,
        channel = CHAN_WEAPON,
        pitch = pitchRange
    })
end

aerial.sound.DefineHandlingSound("Aerial.AimIn", {
    "weapons/ins2/uni/uni_ads_in_01.wav",
    "weapons/ins2/uni/uni_ads_in_02.wav",
    "weapons/ins2/uni/uni_ads_in_03.wav",
    "weapons/ins2/uni/uni_ads_in_04.wav",
    "weapons/ins2/uni/uni_ads_in_05.wav",
    "weapons/ins2/uni/uni_ads_in_06.wav"
})

aerial.sound.DefineHandlingSound("Aerial.AimOut", "weapons/ins2/uni/uni_ads_out_01.wav")

aerial.sound.DefineHandlingSound("Aerial.DeploySmall", {
    "weapons/ins2/uni/uni_pistol_draw_01.wav",
    "weapons/ins2/uni/uni_pistol_draw_02.wav",
    "weapons/ins2/uni/uni_pistol_draw_03.wav",
})

aerial.sound.DefineHandlingSound("Aerial.DeployNormal", {
    "weapons/ins2/uni/uni_weapon_draw_01.wav",
    "weapons/ins2/uni/uni_weapon_draw_02.wav",
    "weapons/ins2/uni/uni_weapon_draw_03.wav",
})

aerial.sound.DefineHandlingSound("Aerial.Raise", {
    "weapons/ins2/uni/uni_lean_in_01.wav",
    "weapons/ins2/uni/uni_lean_in_02.wav",
    "weapons/ins2/uni/uni_lean_in_03.wav",
    "weapons/ins2/uni/uni_lean_in_04.wav",
})

aerial.sound.DefineHandlingSound("Aerial.Lower", "weapons/ins2/uni/uni_weapon_holster.wav")
