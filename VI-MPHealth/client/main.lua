-- VI-MP health, in each player's game: health and stamina in a card at the bottom left (the server's minimap
-- above them when VI-MPMaps runs), full health at each spawn, and this player's death told to the server (with
-- who hurt them last: GetLastAttacker). Nothing shows before the player is in the world (loading screen).
-- With VI-MP's server health (server_health=1 in VI-MP.ini, the default) the game's own damage is off and the
-- health is VI-MP's 0..100 (GetOwnHealth): hits from other players come through the server ('VI-MP:hurt').
-- Stamina: sprinting uses it, at 0 the player cannot sprint until it is back to Config.StaminaResume; how long
-- it lasts comes from VI-MPServer's config (Config.StaminaSeconds / StaminaRegenSeconds), else the defaults here.
local PINK, SOFT, PURPLE, LILAC = { 233, 30, 140 }, { 255, 132, 196 }, { 120, 50, 200 }, { 176, 132, 255 }
local ready = false
local lastHp, lastSt
local stamina = 1.0
local staminaCfg = { seconds = Config.StaminaSeconds, regen = Config.StaminaRegenSeconds, resume = Config.StaminaResume, on = Config.Stamina }
local blocked = false

local function maxOf(ped, hp)
    local m = GetEntityMaxHealth and GetEntityMaxHealth(ped) or 0
    if m <= 0 then m = 200 end
    return math.max(m, hp)
end

-- The HUD card at the bottom left (as in the concept): the server's minimap on top when VI-MPMaps runs (it draws
-- in the place given by the event VI-MP:minimapArea), then a heart with a pink bar and the health number, and a
-- bolt with a lilac bar and the stamina number, on one dark rounded card with a thin light edge.
local mapOn, mapSeen = false, 0
local function screenRatio()
    local sw, sh = GetActiveScreenResolution and GetActiveScreenResolution()
    if not sw or sw <= 0 or not sh or sh <= 0 then return 16 / 9 end
    return sw / sh
end

local function draw(hp, st, force)
    if not Config.Bar or not ready then return end
    hp = math.max(0, math.min(100, hp or lastHp or 100))
    st = math.max(0, math.min(100, st or lastSt or 100))
    if hp == lastHp and st == lastSt and not force then return end
    lastHp, lastSt = hp, st
    local ratio = screenRatio()
    local x, w, bottom = Config.X, Config.Width, Config.Bottom
    local pad = 0.0065                      -- the card's inner margin (width); the same in pixels for the height
    local padY = pad * ratio
    local rowH = 0.017
    local rows = staminaCfg.on and 2 or 1
    local mapH = mapOn and Config.MinimapHeight or 0
    local cardH = padY + (mapOn and mapH + padY * 0.8 or 0) + rows * rowH + padY * 0.4
    local y = bottom - cardH
    -- the edge (a 1 px lighter frame under the card), then the card
    local px, py = 1 / 1920, 1 / 1080
    if GetActiveScreenResolution then
        local sw, sh = GetActiveScreenResolution()
        if sw and sw > 0 then px, py = 1 / sw, 1 / sh end
    end
    SetOverlayRect('edge', x - px, y - py, w + 2 * px, cardH + 2 * py, { backgroundColor = { 255, 214, 240 }, background = 46, radius = 9, layer = 0 })
    SetOverlayRect('back', x, y, w, cardH, { backgroundColor = { 56, 22, 66 }, backgroundColor2 = { 44, 16, 54 }, background = 165, background2 = 165,
        radius = 8, layer = 1 })
    if mapOn then
        TriggerEvent('VI-MP:minimapArea', x + pad, y + padY, w - 2 * pad, mapH)
    end
    local top = y + padY + (mapOn and mapH + padY * 0.8 or 0)
    local icon = 0.0125                       -- icon height
    local iconW = icon / ratio * 1.05
    local numW = 0.02
    local bx = x + pad + iconW + 0.0055
    local bw = x + w - pad - numW - 0.004 - bx
    local h = 0.0062
    local function row(n, kind, value, iconColor, c1, c2, low)
        local ry = top + (n - 1) * rowH
        local mid = ry + rowH / 2
        SetOverlayRect(kind .. 'icon', x + pad, mid - icon / 2, iconW, icon, { shape = kind == 'hp' and 'heart' or 'bolt', color = iconColor, layer = 3 })
        SetOverlayRect(kind .. 'back', bx, mid - h / 2, bw, h, { backgroundColor = { 255, 255, 255 }, background = 30, radius = 3, layer = 2 })
        if value > 0 then
            SetOverlayRect(kind, bx, mid - h / 2, math.max(h / ratio, bw * value / 100), h, { backgroundColor = c1, backgroundColor2 = c2,
                background = 245, radius = 3, layer = 3 })
        else
            RemoveOverlayText(kind)
        end
        SetOverlayText(kind .. 'num', tostring(value), x + w - pad - numW, mid - 0.0115, { width = numW, height = 0.023, align = 'right',
            size = 15, color = low and { 255, 150, 130 } or { 255, 240, 250 }, layer = 3 })
    end
    local low = hp <= 25
    row(1, 'hp', hp, low and { 255, 120, 90 } or SOFT, low and { 244, 67, 54 } or PINK, low and { 255, 120, 90 } or SOFT, low)
    if staminaCfg.on then
        row(2, 'st', st, blocked and { 150, 130, 170 } or LILAC, blocked and { 110, 90, 140 } or PURPLE, blocked and { 150, 130, 170 } or LILAC, false)
    else
        for _, id in ipairs({ 'sticon', 'stback', 'st', 'stnum' }) do RemoveOverlayText(id) end
    end
end

-- VI-MPMaps draws its minimap in this card while it runs (it says so every few seconds).
AddEventHandler('VI-MPMaps:minimap', function(on)
    on = on and Config.Minimap ~= false
    mapSeen = GetGameTimer()
    if on ~= mapOn then
        mapOn = on
        draw(nil, nil, true)
    end
end)
AddEventHandler('VI-MPHealth:area', function() if mapOn then draw(nil, nil, true) end end)
CreateThread(function()
    while true do
        Wait(2000)
        if mapOn and GetGameTimer() - mapSeen > 10000 then   -- VI-MPMaps stopped
            mapOn = false
            draw(nil, nil, true)
        elseif mapOn then
            draw(nil, nil, true)                               -- the area again (a new screen size)
        end
    end
end)

-- VI-MP's health, or nil when the game's own is used.
local function own()
    return GetOwnHealth and GetOwnHealth() or nil
end

-- A hit from another player: the bar at once.
AddEventHandler('VI-MP:hurt', function(attacker, damage, left)
    if type(left) == 'number' then draw(math.floor(left), nil) end
end)

-- The server (an admin, /heal) sets this player's health, 0..100.
RegisterNetEvent('VI-MPHealth:set', function(hp)
    if type(hp) ~= 'number' then return end
    if SetOwnHealth and own() then SetOwnHealth(hp)
    else
        local ped = PlayerPedId()
        SetEntityHealth(ped, math.floor(maxOf(ped, 0) * hp / 100))
    end
end)

-- /kill: this player dies (VI-MP's death: respawn and kill feed).
RegisterNetEvent('VI-MPHealth:kill', function()
    if KillOwnPlayer then KillOwnPlayer() else SetEntityHealth(PlayerPedId(), 0) end
end)

-- The stamina settings of VI-MPServer (when it runs).
RegisterNetEvent('VI-MPServer:stamina', function(cfg)
    if type(cfg) ~= 'table' then return end
    if type(cfg.seconds) == 'number' and cfg.seconds > 0 then staminaCfg.seconds = cfg.seconds end
    if type(cfg.regen) == 'number' and cfg.regen > 0 then staminaCfg.regen = cfg.regen end
    if type(cfg.resume) == 'number' then staminaCfg.resume = math.max(0, math.min(1, cfg.resume)) end
    if cfg.on ~= nil then staminaCfg.on = cfg.on and true or false end
    lastSt = nil
end)

-- Stamina: drains while sprinting, comes back otherwise; at 0 no sprint until it is back to "resume".
CreateThread(function()
    while not IsWorldReady or not IsWorldReady() do Wait(500) end
    TriggerServerEvent('VI-MPServer:stamina')
    local last = GetGameTimer()
    while true do
        Wait(100)
        local now = GetGameTimer()
        local dt = (now - last) / 1000
        last = now
        if staminaCfg.on and IsOwnSprinting and SetSprintBlocked then
            if IsOwnSprinting() and not blocked then
                stamina = math.max(0, stamina - dt / staminaCfg.seconds)
            else
                stamina = math.min(1, stamina + dt / staminaCfg.regen)
            end
            if not blocked and stamina <= 0 then
                blocked = true
                SetSprintBlocked(true)
            elseif blocked and stamina >= staminaCfg.resume then
                blocked = false
                SetSprintBlocked(false)
            end
        else
            stamina = 1
            if blocked and SetSprintBlocked then SetSprintBlocked(false) end
            blocked = false
        end
        draw(nil, math.floor(stamina * 100 + 0.5))
    end
end)

CreateThread(function()
    while not IsWorldReady or not IsWorldReady() do Wait(500) end
    ready = true
    local dead, first = false, true
    local lastReport = 0
    while true do
        Wait(200)
        local ped = PlayerPedId()
        local hp, max = own(), 100
        if not hp then   -- (VI-MP's health is back to 100 after each respawn by VI-MP itself)
            hp = GetEntityHealth(ped) or 0
            max = maxOf(ped, hp)
        end
        if not own() and hp > 0 and (first or dead) and Config.FullHealthOnSpawn then
            -- a spawn: full health
            SetEntityHealth(ped, max)
            hp = max
        end
        first = false
        draw(math.floor(math.max(0, math.min(1, hp / max)) * 100 + 0.5), nil)
        if hp <= 0 and not dead and IsChangingCharacter and IsChangingCharacter() then
            -- a character change through the menu swaps the ped: not a death (no kill feed line)
            dead = true
        elseif hp <= 0 and not dead then
            dead = true
            stamina = 1
            local killer, ago = 0, -1
            if GetLastAttacker then killer, ago = GetLastAttacker() end
            if ago < 0 or ago > Config.KillWindow * 1000 then killer = 0 end
            TriggerServerEvent('VI-MPHealth:died', killer)
        elseif hp > 0 then
            dead = false
        end
        -- The server keeps everyone's health (for the kill feed's "x% health left").
        if GetGameTimer() - lastReport > 2000 then
            lastReport = GetGameTimer()
            TriggerServerEvent('VI-MPHealth:health', hp, max)
        end
    end
end)

AddEventHandler('onClientResourceStop', function(res)
    if res == GetCurrentResourceName() and blocked and SetSprintBlocked then SetSprintBlocked(false) end
end)
