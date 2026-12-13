-- VI-MP free roam, in each player's game: the spawn menu (character, vehicle, weapon, spawn point) and the
-- players' map icons. A small panel on the right in the look of the game's settings screen; keyboard, mouse
-- and controller (Xbox or PlayStation). "No vehicle" and "No weapon" are the defaults.

local WHITE, DARK, TEXT, DIM = { 255, 255, 255 }, { 30, 18, 40 }, { 240, 236, 246 }, { 220, 205, 232 }
local BG1, BG2, SHADE = { 70, 32, 86 }, { 140, 72, 132 }, { 20, 8, 30 }
local PINK, BLUSH = { 233, 30, 140 }, { 255, 196, 228 }
local LIST_ROWS = 10

local vehicles, weapons, characters, spawns = {}, {}, {}, {}
local choice = { character = 1, vehicle = 1, weapon = 1, spawn = 1 }   -- kept between respawns (vehicle 1: none)
local open = false
local screen = 'main'          -- 'main', or 'vehicle' / 'weapon' / 'spawn' (a list)
local row, listRow, listTop = 1, 1, 1
local lastVehicle = 0
local used, shown = {}, {}     -- overlay ids drawn by this render / the last one

local function fromConfig(all, wanted, none)
    local out = { { spec = nil, label = none } }
    if #wanted == 0 then
        for _, v in ipairs(all) do out[#out + 1] = v end
    else
        local byspec = {}
        for _, v in ipairs(all) do byspec[v.spec:lower()] = v end
        for _, spec in ipairs(wanted) do out[#out + 1] = byspec[spec:lower()] or { spec = spec, label = spec } end
    end
    return out
end

local function say(text)
    if ShowNotification then ShowNotification(text, 'FREE ROAM') else TriggerEvent('chat:addMessage', { args = { text } }) end
end

-- Drawing: boxes and texts by id; what is not drawn again is removed.
local function rect(id, x, y, w, h, opts)
    used[id] = true
    SetOverlayRect(id, x, y, w, h, opts)
end
local function text(id, s, x, y, opts)
    used[id] = true
    SetOverlayText(id, s, x, y, opts)
end
local function flush()
    for id in pairs(shown) do
        if not used[id] then RemoveOverlayText(id) end
    end
    shown, used = used, {}
end

local function mainRows()
    local rows = {}
    if #characters > 0 then rows[#rows + 1] = 'character' end
    if #spawns > 1 then rows[#rows + 1] = 'spawn' end
    rows[#rows + 1] = 'vehicle'
    rows[#rows + 1] = 'weapon'
    rows[#rows + 1] = 'play'
    return rows
end

local LABELS = { character = 'Character', spawn = 'Spawn point', vehicle = 'Vehicle', weapon = 'Weapon' }
local TITLES = { vehicle = 'VEHICLE', weapon = 'WEAPON', spawn = 'SPAWN POINT' }

local function listOf(key)
    return key == 'vehicle' and vehicles or key == 'weapon' and weapons or key == 'spawn' and spawns or characters
end

-- Text width (0..1 of the window) for a text of that size, measured by VI-MP when it can.
local function tw(s, size, font)
    if MeasureText then return MeasureText(s, size, font) end
    return #s * size * 0.00031 + 0.006
end

-- The buttons' hints at the bottom right of the panel: a white key cap, then the label, the controller's glyphs once it is used.
local function hints(list, right, y)
    local pad = IsUsingController and IsUsingController()
    local ps = pad and GetControllerStyle and GetControllerStyle() == 'playstation'
    local glyph = {
        ok = pad and (ps and '✕' or 'A') or 'ENTER', back = pad and (ps and '○' or 'B') or 'ESC',
        change = pad and '◀ ▶' or '← →', page = pad and (ps and 'L1 R1' or 'LB RB') or 'PG UP/DN',
    }
    local x = right
    for i = #list, 1, -1 do
        local h = list[i]
        local lw = tw(h[2], 17, 'title')
        x = x - lw
        text('hint' .. i, h[2], x, y, { font = 'title', size = 17, height = 0.03, width = lw, color = WHITE, layer = 4, click = h[3] })
        local g = glyph[h[1]]
        local gw = math.max(0.018, tw(g, 14, 'title'))
        x = x - gw - 0.004
        rect('hintg' .. i, x, y + 0.003, gw, 0.024, { backgroundColor = WHITE, background = 240, radius = 4, layer = 4, click = h[3] })
        text('hintk' .. i, g, x, y + 0.003, { font = 'title', size = 14, height = 0.024, width = gw, align = 'center', color = DARK, layer = 5, click = h[3] })
        x = x - 0.014
    end
end

-- A row box: its own rounded box; the chosen one white fading to pink with a pink glow (the pause menu's rows).
local function rowBox(id, x, y, w, h, focus, click)
    if focus then
        rect(id .. 'glow', x - 0.003, y - 0.005, w + 0.006, h + 0.01, { backgroundColor = PINK, background = 46, radius = 8, layer = 1 })
        rect(id, x, y, w, h, { backgroundColor = WHITE, backgroundColor2 = BLUSH, background = 252, background2 = 245, radius = 5, layer = 2, click = click })
    else
        rect(id, x, y, w, h, { backgroundColor = { 62, 26, 74 }, backgroundColor2 = { 52, 20, 62 }, background = 165, background2 = 150, radius = 5, layer = 2, click = click })
    end
end

-- One row "Label   value  n / N  < >".
local function drawRow(i, x, y, w, h, label, value, n, count, focus)
    local id = 'row' .. i
    local bh = h - 0.006
    rowBox(id, x, y, w, bh, focus, id)
    local c = focus and DARK or TEXT
    text(id .. 'l', label, x + 0.008, y, { size = 19, height = bh, width = w * 0.42, color = c, layer = 4, click = id })
    if count and count > 1 then
        text(id .. 'r', '›', x + w - 0.018, y, { size = 26, height = bh, width = 0.014, align = 'center', color = c, layer = 4, click = 'right' .. i })
        local nn = ('%d / %d'):format(n, count)
        local nw = tw(nn, 16)
        text(id .. 'n', nn, x + w - 0.022 - nw, y, { size = 16, height = bh, width = nw, align = 'right', color = focus and { 120, 70, 120 } or { 206, 186, 218 }, layer = 4, click = id })
        local vx = x + w - 0.026 - nw
        text(id .. 'a', '‹', vx - 0.016, y, { size = 26, height = bh, width = 0.014, align = 'center', color = c, layer = 4, click = 'left' .. i })
        text(id .. 'v', value, x + w * 0.4, y, { size = 18, height = bh, width = vx - 0.018 - (x + w * 0.4), align = 'right', color = c, layer = 4, click = id })
    else
        text(id .. 'v', value, x + w * 0.4, y, { size = 18, height = bh, width = w * 0.6 - 0.012, align = 'right', color = c, layer = 4, click = id })
    end
end

local function render()
    if not open then flush() return end
    local X, Y, W = Config.X, Config.Y, Config.Width
    local pad = 0.012
    local iw = W - 2 * pad
    local rh = 0.05
    local y = Y + 0.012
    text('title', screen == 'main' and 'FREE ROAM' or TITLES[screen], X + pad, y, { font = 'title', size = 28, color = WHITE, layer = 4 })
    y = y + 0.056
    if screen == 'main' then
        for i, key in ipairs(mainRows()) do
            local focus = i == row
            if key == 'play' then
                y = y + 0.01
                -- the PLAY button: white like the launcher's primary button, pink glow when chosen
                if focus then
                    rect('playglow', X + pad - 0.003, y - 0.005, iw + 0.006, 0.062, { backgroundColor = PINK, background = 60, radius = 8, layer = 1 })
                end
                rect('play', X + pad, y, iw, 0.052, { backgroundColor = WHITE, backgroundColor2 = focus and BLUSH or WHITE, background = focus and 252 or 215,
                    background2 = focus and 245 or 205, radius = 6, layer = 2, click = 'play' })
                text('playt', 'PLAY', X + pad, y, { font = 'title', size = 24, align = 'center', width = iw, height = 0.052, color = DARK, layer = 4, click = 'play' })
                y = y + 0.052 + 0.006
            else
                local list = listOf(key)
                local item = list[choice[key]] or list[1]
                drawRow(i, X + pad, y, iw, rh, LABELS[key], item and item.label or '-', choice[key], #list, focus)
                y = y + rh
            end
        end
        y = y + 0.012
        hints({ { 'ok', 'SELECT', 'play' }, { 'change', 'CHANGE' }, { 'back', 'CLOSE', 'back' } }, X + W - pad, y)
        y = y + 0.034
    else
        local list = listOf(screen)
        if listRow < listTop then listTop = listRow end
        if listRow >= listTop + LIST_ROWS then listTop = listRow - LIST_ROWS + 1 end
        local lh = 0.04
        for n = 0, LIST_ROWS - 1 do
            local i = listTop + n
            local item = list[i]
            if item then
                local sel = i == listRow
                local id = 'list' .. i
                rowBox('r' .. n, X + pad, y, iw - 0.008, lh - 0.005, sel, id)
                text('rt' .. n, item.label .. (i == choice[screen] and '  ✓' or ''), X + pad + 0.008, y,
                    { size = 18, height = lh - 0.005, width = iw - 0.03, color = sel and DARK or TEXT, layer = 4, click = id })
            end
            y = y + lh
        end
        -- scroll bar
        if #list > LIST_ROWS then
            local track = LIST_ROWS * lh
            local top = y - track
            rect('sbt', X + W - pad + 0.002, top, 0.003, track, { backgroundColor = WHITE, background = 30, layer = 3 })
            local h = math.max(0.02, track * LIST_ROWS / #list)
            local at = top + (track - h) * (listTop - 1) / math.max(1, #list - LIST_ROWS)
            rect('sb', X + W - pad + 0.002, at, 0.003, h, { backgroundColor = WHITE, background = 170, layer = 4 })
        end
        y = y + 0.01
        text('count', ('%d / %d'):format(listRow, #list), X + pad, y, { size = 16, color = DIM, layer = 4 })
        hints({ { 'ok', 'PICK' }, { 'page', 'PAGE' }, { 'back', 'BACK', 'back' } }, X + W - pad, y)
        y = y + 0.034
    end
    -- the card behind it all: a thin light border and a dark violet body (the pause menu's cards)
    local ch = y - Y + 0.006
    rect('bb', X - 0.0012, Y - 0.002, W + 0.0024, ch + 0.004, { backgroundColor = { 214, 150, 214 }, background = 70, radius = 9, layer = 0 })
    rect('bg', X, Y, W, ch, { backgroundColor = { 56, 22, 66 }, backgroundColor2 = { 44, 16, 54 }, background = 222, background2 = 222,
        vertical = true, radius = 8, layer = 0 })
    flush()
end

local function close()
    open = false
    SetKeyboardCapture(false)
    render()
end

local function play()
    close()
    local s = spawns[choice.spawn]
    if s and #spawns > 1 then TriggerEvent('VI-MPSpawn:go', s.index) end
    local c = characters[choice.character]
    if c and SetPlayerCharacter then SetPlayerCharacter(c.kind) end
    local w = weapons[choice.weapon]
    if w and w.spec then
        -- after the character change and the spawn move: a new character model starts with empty hands, so a
        -- weapon given before it was lost (the weapon did not show)
        local tries = 0
        local function give()
            tries = tries + 1
            if tries < 20 and IsChangingCharacter and IsChangingCharacter() then SetTimeout(500, give) return end
            local ok, why = GiveWeapon(w.spec, Config.Ammo)
            if not ok then say('Weapon: ' .. (why or 'refused')) end
        end
        SetTimeout(s and #spawns > 1 and 1800 or 1200, give)
    end
    local v = vehicles[choice.vehicle]
    if v and v.spec then   -- choice 1 is "No vehicle": nothing made
        local wait = Config.VehicleCooldown * 1000 - (GetGameTimer() - lastVehicle)
        if lastVehicle > 0 and wait > 0 then
            say(('Next vehicle in %d s.'):format(math.ceil(wait / 1000)))
        else
            -- after the spawn point's move, so the vehicle is made where the player is
            SetTimeout(s and #spawns > 1 and 1500 or 0, function()
                if SpawnVehicle(v.spec) then lastVehicle = GetGameTimer() else say('Vehicles cannot be made on this game version.') end
            end)
        end
    end
end

local function openMenu()
    if open then return end
    if IsTextInputOpen() then print('free roam menu: not opened, a text input is open') return end
    if IsPauseMenuOpen and IsPauseMenuOpen() then return end
    if not SetKeyboardCapture(true) then print('free roam menu: not opened, the keyboard is taken') return end
    open, screen = true, 'main'
    row = #mainRows()   -- on PLAY
    render()
end

local function step(key, d)
    local list = listOf(key)
    if #list == 0 then return end
    choice[key] = (choice[key] - 1 + d) % #list + 1
end

AddEventHandler('onKeyDown', function(key)
    if not open then return end
    if key == 'WHEELUP' then key = 'UP' elseif key == 'WHEELDOWN' then key = 'DOWN' end
    if screen == 'main' then
        local rows = mainRows()
        local r = rows[row]
        if key == 'UP' then row = row > 1 and row - 1 or #rows
        elseif key == 'DOWN' then row = row < #rows and row + 1 or 1
        elseif (key == 'LEFT' or key == 'RIGHT') and r ~= 'play' then step(r, key == 'LEFT' and -1 or 1)
        elseif key == 'RETURN' then
            if r == 'play' then return play() end
            if r == 'character' then step('character', 1)
            else screen, listRow, listTop = r, choice[r], 1 end
        elseif key == 'ESCAPE' or key == 'LOST' or key == Config.MenuKey then return close()
        end
    else
        local list = listOf(screen)
        if key == 'UP' then listRow = listRow > 1 and listRow - 1 or #list
        elseif key == 'DOWN' then listRow = listRow < #list and listRow + 1 or 1
        elseif key == 'PAGEUP' then listRow = math.max(1, listRow - LIST_ROWS)
        elseif key == 'PAGEDOWN' then listRow = math.min(#list, listRow + LIST_ROWS)
        elseif key == 'HOME' then listRow = 1
        elseif key == 'END' then listRow = #list
        elseif key == 'RETURN' then choice[screen] = listRow screen = 'main'
        elseif key == 'BACK' or key == 'ESCAPE' then screen = 'main'
        elseif key == 'LOST' then return close()
        end
    end
    render()
end)

-- The mouse: a row chooses it (a second click opens its list), the arrows change it, PLAY plays.
AddEventHandler('onOverlayClick', function(id)
    if not open then return end
    if screen == 'main' then
        local rows = mainRows()
        local n = tonumber(id:match('^row(%d+)$') or '')
        local l, r = tonumber(id:match('^left(%d+)$') or ''), tonumber(id:match('^right(%d+)$') or '')
        if id == 'play' then return play()
        elseif id == 'back' then return close()
        elseif l or r then
            row = l or r
            step(rows[row], l and -1 or 1)
        elseif n and rows[n] then
            if row == n and rows[n] ~= 'character' then screen, listRow, listTop = rows[n], choice[rows[n]], 1
            elseif rows[n] == 'character' then row = n step('character', 1)
            else row = n end
        end
    else
        local i = tonumber(id:match('^list(%d+)$') or '')
        if i then
            choice[screen] = i
            screen = 'main'
        elseif id == 'back' then
            screen = 'main'
        end
    end
    render()
end)

AddEventHandler('onOverlayHover', function(id)
    if not open or not id then return end
    if screen == 'main' then
        local n = tonumber(id:match('^row(%d+)$') or id:match('^left(%d+)$') or id:match('^right(%d+)$') or '')
        if id == 'play' then n = #mainRows() end
        if n and n ~= row then row = n render() end
    else
        local i = tonumber(id:match('^list(%d+)$') or '')
        if i and i ~= listRow then listRow = i render() end
    end
end)

-- Other resources can open it.
AddEventHandler('VI-MPFreeroam:open', function() openMenu() end)

RegisterCommand('freeroam', openMenu)
RegisterKeyMapping('freeroam', 'Free roam menu', 'keyboard', Config.MenuKey)

-- VI-MPSpawn's points (when that resource runs): { { index, label }, ... }.
AddEventHandler('VI-MPSpawn:list', function(list)
    spawns = {}
    for _, s in ipairs(list or {}) do spawns[#spawns + 1] = { index = s.index, label = s.label } end
    if choice.spawn > #spawns then choice.spawn = 1 end
end)

-- The menu once in the world (after the loading screen) and after each death (health 0, then alive again).
CreateThread(function()
    vehicles = fromConfig(GetVehicleList(), Config.Vehicles, 'No vehicle')
    weapons = fromConfig(GetWeaponList(), Config.Weapons, 'No weapon')
    if SetPlayerCharacter then characters = Config.Characters end
    while IsWorldReady and not IsWorldReady() do Wait(500) end
    TriggerEvent('VI-MPSpawn:request')
    Wait(1500)
    if Config.ShowOnSpawn then openMenu() end
    local dead = false
    while true do
        Wait(250)
        local hp = GetEntityHealth(PlayerPedId()) or 0
        if hp <= 0 then
            dead = true
            if open then close() end
        elseif dead then
            dead = false
            if Config.ShowOnSpawn then
                Wait(1500)   -- after VI-MP has put the player back at the arrival point
                openMenu()
            end
        end
    end
end)

-- The other players on the map: an icon that follows each one's character.
local blips = {}   -- server id -> { ped = entity, handle = blip }
local blipFailed = false

CreateThread(function()
    if not Config.PlayerBlips then return end
    while true do
        Wait(2000)
        local seen = {}
        local me = GetPlayerServerId(PlayerId())
        for _, id in ipairs(GetActivePlayers()) do
            local sid = GetPlayerServerId(id)
            if sid ~= me then
                seen[sid] = true
                local ped = GetPlayerPed(id)
                local b = blips[sid]
                if b and (not DoesEntityExist(b.ped) or b.ped ~= ped) then
                    RemoveBlip(b.handle)
                    blips[sid], b = nil, nil
                end
                if not b and not blipFailed and ped ~= 0 and DoesEntityExist(ped) then
                    local ok, handle = pcall(Citizen.InvokeNative, Config.BlipNative, Config.BlipStyle, ped, Config.BlipArg3, Config.BlipArg4,
                        vector3(0.0, 0.0, 0.0), false, Citizen.ResultAsLong())
                    if ok and handle and handle ~= 0 then
                        blips[sid] = { ped = ped, handle = handle }
                        print(('map icon for player %d: %x'):format(sid, handle))
                    else
                        blipFailed = true
                        print('map icons: the game did not make one (' .. tostring(handle) .. '); see Config.Blip* in config.lua')
                    end
                end
            end
        end
        for sid, b in pairs(blips) do
            if not seen[sid] then
                RemoveBlip(b.handle)
                blips[sid] = nil
            end
        end
    end
end)

AddEventHandler('onClientResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if open then SetKeyboardCapture(false) end
    for _, b in pairs(blips) do RemoveBlip(b.handle) end
end)
