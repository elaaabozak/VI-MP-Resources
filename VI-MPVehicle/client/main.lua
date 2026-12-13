-- VI-MP vehicle, in each player's game: the menu for the vehicle you are in (F5 or /vehicle), /repair and
-- /dirt <0-15>. A small panel on the right in the look of the game's settings screen; keyboard, mouse and
-- controller. Each action is asked of the server first (Config.Allowed, the repair cooldown).
local WHITE, DARK, TEXT, DIM = { 255, 255, 255 }, { 30, 18, 40 }, { 240, 236, 246 }, { 220, 205, 232 }
local BG1, BG2, SHADE = { 70, 32, 86 }, { 140, 72, 132 }, { 20, 8, 30 }
local BLUSH = { 255, 196, 228 }

local open, screen = false, 'main'   -- 'main' or 'parts'
local row, partRow = 1, 1
local dirt = 0
local preset = 1                     -- index in presets(): 1 is the vehicle's own
local used, shown = {}, {}
local original                       -- the look when the menu opened: { preset, items }

local function notify(text)
    if ShowNotification then ShowNotification(text, 'VEHICLE') else print(text) end
end

local function inVehicle()
    return GetOwnVehicleLook and GetOwnVehicleLook() ~= nil
end

local function presets()
    local list = { { label = 'Its own', preset = original and original.preset or 0 } }
    for _, p in ipairs(Config.Presets) do list[#list + 1] = p end
    return list
end

local function hasItem(hash)
    local _, items = GetOwnVehicleLook()
    for _, i in ipairs(items or {}) do if i == hash then return true end end
    return false
end

local function hashOf(v)
    if type(v) == 'number' then return v end
    if type(v) == 'string' and v:match('^0[xX]') then return tonumber(v:sub(3), 16) end
    return GetHashKey(v)
end

local function rect(id, x, y, w, h, opts) used[id] = true SetOverlayRect(id, x, y, w, h, opts) end
local function text(id, s, x, y, opts) used[id] = true SetOverlayText(id, s, x, y, opts) end
local function flush()
    for id in pairs(shown) do if not used[id] then RemoveOverlayText(id) end end
    shown, used = used, {}
end

-- Text width (0..1 of the window) for a text of that size, measured by VI-MP when it can.
local function tw(s, size, font)
    if MeasureText then return MeasureText(s, size, font) end
    return #s * size * 0.00031 + 0.006
end

-- The buttons' hints at the bottom right of the panel: a white key cap, then the label ("[ENTER] SELECT").
local function hints(list, right, y)
    local pad = IsUsingController and IsUsingController()
    local ps = pad and GetControllerStyle and GetControllerStyle() == 'playstation'
    local glyph = { ok = pad and (ps and '✕' or 'A') or 'ENTER', back = pad and (ps and '○' or 'B') or 'ESC', change = pad and '◀ ▶' or '← →' }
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

-- One row, like the game's settings: its own rounded box; the chosen one white fading to pink with a pink glow.
local function drawRow(i, x, y, w, h, label, value, n, count, focus)
    local id = 'row' .. i
    local bh = h - 0.006
    if focus then
        rect(id .. 'glow', x - 0.003, y - 0.005, w + 0.006, bh + 0.01, { backgroundColor = { 233, 30, 140 }, background = 46, radius = 8, layer = 1 })
        rect(id, x, y, w, bh, { backgroundColor = WHITE, backgroundColor2 = BLUSH, background = 252, background2 = 245, radius = 5, layer = 2, click = id })
    else
        rect(id, x, y, w, bh, { backgroundColor = { 62, 26, 74 }, backgroundColor2 = { 52, 20, 62 }, background = 165, background2 = 150, radius = 5, layer = 2, click = id })
    end
    local c = focus and DARK or TEXT
    text(id .. 'l', label, x + 0.008, y, { size = 20, height = bh, width = w * 0.55, color = c, layer = 4, click = id })
    if count and count > 1 then
        text(id .. 'r', '›', x + w - 0.018, y, { size = 26, height = bh, width = 0.014, align = 'center', color = c, layer = 4, click = 'right' .. i })
        local nn = ('%d / %d'):format(n, count)
        local nw = tw(nn, 16)
        text(id .. 'n', nn, x + w - 0.022 - nw, y, { size = 16, height = bh, width = nw, align = 'right', color = focus and { 120, 70, 120 } or { 206, 186, 218 }, layer = 4, click = id })
        local vx = x + w - 0.026 - nw
        text(id .. 'a', '‹', vx - 0.016, y, { size = 26, height = bh, width = 0.014, align = 'center', color = c, layer = 4, click = 'left' .. i })
        text(id .. 'v', value or '', x + w * 0.4, y, { size = 18, height = bh, width = vx - 0.018 - (x + w * 0.4), align = 'right', color = c, layer = 4, click = id })
    else
        text(id .. 'v', value or '', x + w * 0.4, y, { size = 18, height = bh, width = w * 0.6 - 0.012, align = 'right', color = c, layer = 4, click = id })
    end
end

-- The main rows: { key, label, value, n, count }.
local function mainRows()
    local p = presets()
    local rows = {
        { 'repair', 'Repair', '' },
        { 'clean', 'Clean', '' },
        { 'dirt', 'Dirt', tostring(dirt), dirt + 1, 16 },
    }
    if #p > 1 then rows[#rows + 1] = { 'preset', 'Paint and look', p[preset] and p[preset].label or '-', preset, #p } end
    if #Config.Items > 0 then rows[#rows + 1] = { 'parts', 'Parts', ('%d'):format(#Config.Items) } end
    rows[#rows + 1] = { 'copy', 'Show my look', 'log' }
    return rows
end

local function render()
    if not open then flush() return end
    local X, Y, W = Config.X, Config.Y, Config.Width
    local pad, rh = 0.012, 0.05
    local iw = W - 2 * pad
    local y = Y + 0.012
    text('title', screen == 'main' and 'VEHICLE' or 'PARTS', X + pad, y, { font = 'title', size = 28, color = WHITE, layer = 4 })
    y = y + 0.058
    if screen == 'main' then
        for i, r in ipairs(mainRows()) do
            drawRow(i, X + pad, y, iw, rh, r[2], r[3], r[4], r[5], i == row)
            y = y + rh
        end
        y = y + 0.012
        hints({ { 'ok', 'SELECT' }, { 'change', 'CHANGE' }, { 'back', 'CLOSE', 'back' } }, X + W - pad, y)
    else
        for i, it in ipairs(Config.Items) do
            drawRow(i, X + pad, y, iw, rh, it.label or tostring(it.item), hasItem(hashOf(it.item)) and 'On' or 'Off', nil, nil, i == partRow)
            y = y + rh
        end
        y = y + 0.012
        hints({ { 'ok', 'ON / OFF' }, { 'back', 'BACK', 'back' } }, X + W - pad, y)
    end
    y = y + 0.034
    -- the card: a thin light border and a dark violet body (the pause menu's cards)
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

local function openMenu()
    if open or IsTextInputOpen() then return end
    if not inVehicle() then return notify('Get in a vehicle first.') end
    if not SetKeyboardCapture(true) then return end
    local p, items = GetOwnVehicleLook()
    original = { preset = p, items = items }
    open, screen, row, preset = true, 'main', 1, 1
    render()
end

local function ask(action, a, b)
    if not inVehicle() then
        notify('Get in a vehicle first.')
        if open then close() end
        return
    end
    TriggerServerEvent('VI-MPVehicle:ask', action, a, b)
end

-- The server said yes: done in the game.
RegisterNetEvent('VI-MPVehicle:ok', function(action, a, b)
    local ok = false
    if action == 'repair' then ok = RepairOwnVehicle() if ok then SetOwnVehicleDirt(0) end
    elseif action == 'dirt' then ok = SetOwnVehicleDirt(tonumber(a) or 0)
    elseif action == 'preset' then ok = SetOwnVehiclePreset(tonumber(a) or 0)
    elseif action == 'item' then ok = AddOwnVehicleItem(tonumber(a) or 0, b and true or false)
    end
    if not ok then notify('The game refused it (not in a vehicle, or not for this one).')
    elseif action == 'repair' then notify('Repaired.') end
    render()
end)

local function activate(key, d)
    if key == 'repair' then ask('repair')
    elseif key == 'clean' then dirt = 0 ask('dirt', 0)
    elseif key == 'dirt' then dirt = (dirt + (d or 1)) % 16 ask('dirt', dirt)
    elseif key == 'preset' then
        local p = presets()
        preset = (preset - 1 + (d or 1)) % #p + 1
        ask('preset', hashOf(p[preset].preset))
    elseif key == 'parts' then screen, partRow = 'parts', 1
    elseif key == 'copy' then
        local pr, items = GetOwnVehicleLook()
        if not pr then return notify('Get in a vehicle first.') end
        local list = {}
        for _, i in ipairs(items or {}) do list[#list + 1] = ('0x%08X'):format(i) end
        print(('vehicle look: preset 0x%08X, items { %s }'):format(pr, table.concat(list, ', ')))
        notify(('Preset 0x%08X, %d parts (written to the log)'):format(pr, #list))
    end
end

local function toggleItem(i)
    local it = Config.Items[i]
    if not it then return end
    local h = hashOf(it.item)
    ask('item', h, not hasItem(h))
end

AddEventHandler('onKeyDown', function(key)
    if not open then return end
    if key == 'WHEELUP' then key = 'UP' elseif key == 'WHEELDOWN' then key = 'DOWN' end
    if key == 'LOST' then return close() end
    if screen == 'main' then
        local rows = mainRows()
        if key == 'UP' then row = row > 1 and row - 1 or #rows
        elseif key == 'DOWN' then row = row < #rows and row + 1 or 1
        elseif (key == 'LEFT' or key == 'RIGHT') and rows[row] and rows[row][5] then activate(rows[row][1], key == 'LEFT' and -1 or 1)
        elseif key == 'RETURN' and rows[row] then activate(rows[row][1], 1)
        elseif key == 'ESCAPE' or key == Config.MenuKey then return close()
        end
    else
        local n = #Config.Items
        if key == 'UP' then partRow = partRow > 1 and partRow - 1 or n
        elseif key == 'DOWN' then partRow = partRow < n and partRow + 1 or 1
        elseif key == 'RETURN' then toggleItem(partRow)
        elseif key == 'BACK' or key == 'ESCAPE' then screen = 'main'
        end
    end
    render()
end)

AddEventHandler('onOverlayClick', function(id)
    if not open then return end
    local n = tonumber(id:match('^row(%d+)$') or '')
    local l, r = tonumber(id:match('^left(%d+)$') or ''), tonumber(id:match('^right(%d+)$') or '')
    if id == 'back' then
        if screen == 'main' then return close() end
        screen = 'main'
    elseif screen == 'main' then
        local rows = mainRows()
        if l or r then row = l or r activate(rows[row][1], l and -1 or 1)
        elseif n and rows[n] then row = n activate(rows[n][1], 1) end
    elseif n then partRow = n toggleItem(n) end
    render()
end)

AddEventHandler('onOverlayHover', function(id)
    if not open or not id then return end
    local n = tonumber(id:match('^row(%d+)$') or id:match('^left(%d+)$') or id:match('^right(%d+)$') or '')
    if not n then return end
    if screen == 'main' and n ~= row then row = n render()
    elseif screen == 'parts' and n ~= partRow then partRow = n render() end
end)

RegisterCommand('vehicle', openMenu)
RegisterKeyMapping('vehicle', 'Vehicle menu', 'keyboard', Config.MenuKey)

RegisterCommand('repair', function() ask('repair') end)

RegisterCommand('dirt', function(_, args)
    local n = tonumber(args[1])
    if not n then return notify('/dirt <0-15>') end
    dirt = math.max(0, math.min(15, math.floor(n)))
    ask('dirt', dirt)
end)

-- Out of the vehicle: the menu closes.
CreateThread(function()
    while true do
        Wait(500)
        if open and not inVehicle() then close() end
    end
end)

AddEventHandler('onClientResourceStop', function(res)
    if res == GetCurrentResourceName() and open then SetKeyboardCapture(false) end
end)
