-- VI-MP maps, in each player's game: the server's map in the middle of VI-MP's pause menu (Esc, or M), with
-- the players, the spawn points and the server's icons. VI-MP gives the place (event VI-MP:pauseMap) and the
-- keys (VI-MP:pauseMapKey): the mouse drags it, the wheel and the + / - buttons zoom, the arrows move it,
-- Home (the target button) goes back on you. The map always fills its place: it cannot be zoomed out or moved
-- past its edges.
-- With tiles on the server (tiles\, see README.md), only the tiles in view are downloaded, as .jpg files (small
-- on the wire), in the level of detail that fits the zoom; else the one picture (map.jpg).
local PINK, PURPLE, SOFT, PANEL = { 233, 30, 140 }, { 120, 50, 200 }, { 255, 132, 196 }, { 20, 10, 28 }
local pic, picW, picH            -- the picture (base64 pixels, map.jpg) and the map's size in level 0 pixels
local blips = {}                 -- the server's icons (VI-MPBlips)
local spawns = {}                -- VI-MPSpawn's points
local icons = {}                 -- name -> { pixels, w, h } (Config.Icons, from the server)
local open, zoom, cx, cy = false, 1, nil, nil   -- the view: zoom (1 = the map fills the place), its centre in level 0 pixels
local last = {}                  -- overlay ids shown, to remove the ones not used any more
local missing = false
-- Tiles: levels { level, cols, rows, originX, originY, upp }; tiles received ('level_x_y' -> { data, used, made }).
local levels
local tiles, pending, tileCount = {}, {}, 0
local TILE = 512
local MAX_TILES = 64

-- The place VI-MP's pause menu gives the map (0..1 of the window), and the layers over the pause menu's.
local AX, AY, AW, AH = 0.3, 0.3, 0.4, 0.5
local LAYER = 64
-- the two views of the tiles: the pause menu's map and the minimap (their place, overlay id prefix, tiles made)
local pauseView = { pre = 't', made = {} }
local miniView = { pre = 'm', made = {} }
local miniLast, miniPos, miniClear = {}, nil, nil   -- the minimap's (further down)

local function toPicture(x, y)
    if levels then   -- level 0's pixels
        local l = levels[1]
        return l.originX + x / l.upp, l.originY - y / l.upp
    end
    local c = Config.Calibration
    return (c.OriginX + x / c.UnitsPerPixel) * picW / c.Width, (c.OriginY - y / c.UnitsPerPixel) * picH / c.Height
end

local function screenSize()
    local sw, sh = GetActiveScreenResolution()
    if not sw or sw <= 0 then sw, sh = 1920, 1080 end
    return sw, sh
end

-- Window pixels per level 0 pixel: zoom 1 covers the whole place (no empty edge).
local function scaleOf(sw, sh)
    return math.max(AW * sw / picW, AH * sh / picH) * zoom
end

local function clampView(sw, sh)
    local scale = scaleOf(sw, sh)
    local cw, ch = AW * sw / scale, AH * sh / scale
    cx = math.max(cw / 2, math.min(picW - cw / 2, cx or picW / 2))
    cy = math.max(ch / 2, math.min(picH - ch / 2, cy or picH / 2))
    return scale, cw, ch
end

local function tileKey(level, x, y) return ('%d_%d_%d'):format(level, x, y) end

local function dropOldTiles()
    while tileCount > MAX_TILES do
        local oldest, ok
        local keep = levels and levels[1] and (levels[1].level .. '_')   -- the whole-map level stays (shown at once)
        for k, t in pairs(tiles) do
            if (not keep or k:sub(1, #keep) ~= keep) and (not oldest or t.used < oldest) then oldest, ok = t.used, k end
        end
        if not ok then break end
        for _, v in ipairs({ pauseView, miniView }) do
            if v.made[ok] then RemoveOverlayText(v.pre .. ok) end
            v.made[ok] = nil
        end
        tiles[ok] = nil
        tileCount = tileCount - 1
    end
end

-- The tiles of one level over the view: each one drawn whole at its place (one pixel bigger, so no seam shows)
-- and clipped to the map's place. Returns true when every tile in view was there.
-- v: the view (its place x, y, w, h, the prefix of its overlay ids and the tiles it has made).
local function drawTiles(v, L, layer, sx, sy, scale, sw, sh, mark, ask)
    local AX, AY, AW, AH = v.x, v.y, v.w, v.h
    local s = levels[1].upp / L.upp             -- this level's pixels per level 0 pixel
    local span = TILE / s                       -- a tile, in level 0 pixels
    local cw, ch = AW * sw / scale, AH * sh / scale
    local tx0, ty0 = math.max(0, math.floor(sx / span)), math.max(0, math.floor(sy / span))
    local tx1, ty1 = math.min(L.cols - 1, math.floor((sx + cw - 0.001) / span)), math.min(L.rows - 1, math.floor((sy + ch - 0.001) / span))
    local now = GetGameTimer()
    local all = true
    local hFrac = span * scale / sh + 1 / sh
    for ty = ty0, ty1 do
        for tx = tx0, tx1 do
            local key = tileKey(L.level, tx, ty)
            local t = tiles[key]
            if t then
                t.used = now
                local id = v.pre .. key
                local fx, fy = AX + (tx * span - sx) * scale / sw, AY + (ty * span - sy) * scale / sh
                if not v.made[key] then
                    SetOverlayPicture(id, t.data, fx, fy, { height = hFrac, layer = layer, clip = { AX, AY, AW, AH } })
                    v.made[key] = true
                else
                    SetOverlayImageView(id, fx, fy, hFrac)
                    SetOverlayClip(id, AX, AY, AW, AH)
                end
                mark(id)
            else
                all = false
                if ask then
                    if not pending[key] then
                        pending[key] = now
                        TriggerServerEvent('VI-MPMaps:tile', L.level, tx, ty)
                    elseif now - pending[key] > 15000 then
                        pending[key] = nil   -- asked again next time
                    end
                end
            end
        end
    end
    return all
end

local function draw()
    if not open then return end
    local sw, sh = screenSize()
    local used = {}
    local function mark(id) used[id] = true end

    -- the place (the mouse drags it, the wheel over it zooms) and the + / - / you buttons at its top left
    SetOverlayRect('area', AX, AY, AW, AH, { backgroundColor = PANEL, background = 255, radius = 4, layer = LAYER, click = 'area' }); mark('area')
    local bs = 0.019
    local bh = bs * sw / sh
    for i, b in ipairs({ { 'zoomin', '+' }, { 'zoomout', '−' }, { 'me', '◎' } }) do
        local x = AX + 0.008 + (i - 1) * (bs + 0.005)
        SetOverlayRect('btn' .. i, x, AY + 0.012, bs, bh, { backgroundColor = { 255, 255, 255 }, background = 60, radius = 5,
            layer = LAYER + 6, click = b[1] }); mark('btn' .. i)
        SetOverlayText('btnt' .. i, b[2], x, AY + 0.012, { width = bs, height = bh, align = 'center', size = 20, color = { 255, 255, 255 },
            layer = LAYER + 7, click = b[1] }); mark('btnt' .. i)
    end

    if not pic and not levels then
        SetOverlayText('none', missing and 'This server has no map picture.' or 'Loading the map...', AX, AY + AH / 2 - 0.02,
            { width = AW, align = 'center', size = 20, color = SOFT, layer = LAYER + 2 }); mark('none')
    else
        local scale, cw, ch = clampView(sw, sh)
        local sx, sy = cx - cw / 2, cy - ch / 2
        if levels then
            -- the level whose pixels match the zoom (a tile pixel per screen pixel, or more); level 0 under it only
            -- while some of its tiles are still on their way
            local best = levels[1]
            for _, L in ipairs(levels) do
                best = L
                if levels[1].upp / L.upp >= scale then break end
            end
            pauseView.x, pauseView.y, pauseView.w, pauseView.h = AX, AY, AW, AH
            local complete = drawTiles(pauseView, best, LAYER + 2, sx, sy, scale, sw, sh, mark, true)
            if best ~= levels[1] and not complete then
                drawTiles(pauseView, levels[1], LAYER + 1, sx, sy, scale, sw, sh, mark, true)
            end
            dropOldTiles()
        else
            SetOverlayImageView('map', AX - sx * scale / sw, AY - sy * scale / sh, picH * scale / sh)
            SetOverlayClip('map', AX, AY, AW, AH)
            mark('map')
        end

        local function screen(x, y)
            local px, py = toPicture(x, y)
            local fx, fy = AX + (px - sx) * scale / sw, AY + (py - sy) * scale / sh
            if fx < AX or fx > AX + AW or fy < AY or fy > AY + AH then return nil end
            return fx, fy
        end
        local names = Config.ShowNames and zoom >= 3
        local sizeH = Config.IconSize or 0.03
        local function label(id, text, fx, fy)
            if not text or text == '' then return end
            SetOverlayText(id .. ':n', text, fx, fy, { size = 14, height = 0.022, background = 200, backgroundColor = PANEL, radius = 4,
                color = { 255, 235, 248 }, layer = LAYER + 3 }); mark(id .. ':n')
        end
        -- A picture (Config.Icons) with its bottom centre on the point; false when there is no such icon.
        local function icon(id, x, y, name, text)
            local ic = name and icons[name]
            if not ic then return false end
            local fx, fy = screen(x, y)
            if not fx then return true end
            local wFrac = sizeH * sh * ic.w / ic.h / sw
            local ix, iy = fx - wFrac / 2, fy - sizeH
            if last[id] then
                SetOverlayImageView(id, ix, iy, sizeH)
            else
                SetOverlayImage(id, ic.pixels, ic.w, ic.h, ix, iy, { height = sizeH, layer = LAYER + 4 })
            end
            mark(id)
            label(id, text, fx + wFrac / 2 + 0.003, fy - sizeH * 0.8)
            return true
        end
        local function dot(id, x, y, glyph, color, text, size)
            local fx, fy = screen(x, y)
            if not fx then return end
            SetOverlayText(id, glyph, fx - 0.01, fy - 0.014, { width = 0.02, height = 0.028, align = 'center', size = size or 20, color = color, layer = LAYER + 4 }); mark(id)
            label(id, text, fx + 0.008, fy - 0.012)
        end
        if Config.SpawnIcon then
            for i, p in ipairs(spawns) do
                if not icon('s' .. i, p.x, p.y, Config.SpawnIcon, names and p.name or nil) then
                    dot('s' .. i, p.x, p.y, '▼', SOFT, names and p.name or nil, 16)
                end
            end
        end
        if Config.ShowBlips then
            for i, b in ipairs(blips) do
                if not icon('b' .. i, b.x, b.y, b.mapIcon, names and b.name or nil) then
                    dot('b' .. i, b.x, b.y, '◆', PURPLE, names and b.name or nil, 18)
                end
            end
        end
        if Config.ShowPlayers and GetPlayerMapPositions then
            for _, p in ipairs(GetPlayerMapPositions()) do
                if p.me then
                    dot('me', p.x, p.y, '●', SOFT, 'You', 24)
                else
                    dot('p' .. p.id, p.x, p.y, '●', PINK, Config.ShowNames and p.name or nil, 20)
                end
            end
        end
    end
    -- what is not shown any more
    for id in pairs(last) do if not used[id] then RemoveOverlayText(id) end end
    last = used
end

local function centreOnMe()
    if not pic and not levels then return end
    local p = GetEntityCoords(PlayerPedId())
    if p then cx, cy = toPicture(p.x, p.y) end
end

local function hide()
    if not open then return end
    open = false
    for id in pairs(last) do RemoveOverlayText(id) end
    RemoveOverlayText('map')
    last = {}
    for k in pairs(pauseView.made) do
        RemoveOverlayText('t' .. k)   -- made again (from the bytes kept) at the next opening
    end
    pauseView.made = {}
end

-- VI-MP's pause menu gives the map its place: [x, y, w, h], or nothing when the map is not shown.
AddEventHandler('VI-MP:pauseMap', function(x, y, w, h)
    if not x then return hide() end
    AX, AY, AW, AH = x, y, w, h
    if not open then
        open = true
        zoom = Config.StartZoom or 3
        if pic then SetOverlayImage('map', pic, picW, picH, 0, 0, { height = 0.5, layer = LAYER + 1 }) end
        if not pic and not levels and not missing then TriggerServerEvent('VI-MPMaps:get') end
        centreOnMe()
        TriggerEvent('VI-MPBlips:request')
        TriggerEvent('VI-MPSpawn:points')
        CreateThread(function()
            while open do
                Wait(500)   -- the players move: their dots
                if open then draw() end
            end
        end)
    end
    draw()
end)

local function zoomBy(f)
    zoom = math.max(1, math.min(Config.MaxZoom or 16, zoom * f))
end

AddEventHandler('VI-MP:pauseMapKey', function(key)
    if not open or not picH then return end
    local step = picH / zoom * 0.06
    if key == 'LEFT' then cx = (cx or 0) - step
    elseif key == 'RIGHT' then cx = (cx or 0) + step
    elseif key == 'UP' then cy = (cy or 0) - step
    elseif key == 'DOWN' then cy = (cy or 0) + step
    elseif key == 'PAGEUP' or key == 'ZOOMIN' or key == 'WHEELUP' then zoomBy(1.5)
    elseif key == 'PAGEDOWN' or key == 'ZOOMOUT' or key == 'WHEELDOWN' then zoomBy(1 / 1.5)
    elseif key == 'HOME' then centreOnMe()
    else return end
    draw()
end)

AddEventHandler('onOverlayClick', function(id)
    if not open then return end
    if id == 'zoomin' then zoomBy(1.5)
    elseif id == 'zoomout' then zoomBy(1 / 1.5)
    elseif id == 'me' then centreOnMe()
    else return end
    draw()
end)

-- The mouse dragging the map: dx, dy in 0..1 of the window.
AddEventHandler('onOverlayDrag', function(id, dx, dy)
    if not open or id ~= 'area' or not picW then return end
    local sw, sh = screenSize()
    local scale = scaleOf(sw, sh)
    cx = (cx or 0) - dx * sw / scale
    cy = (cy or 0) - dy * sh / scale
    draw()
end)

-- The server's tiles: their levels, then each tile asked for (.jpg bytes, base64).
RegisterNetEvent('VI-MPMaps:tiles', function(list)
    if type(list) ~= 'table' or #list == 0 then return end
    levels = list
    local c = Config.Calibration
    if c and c.Width and c.Height then
        picW, picH = c.Width, c.Height   -- the map without the tiles' empty edge
    else
        picW, picH = levels[1].cols * TILE, levels[1].rows * TILE
    end
    -- the whole-map level is fetched right away, in the background: the map shows at once when the menu opens
    local L = levels[1]
    if L.cols * L.rows <= 32 then
        for ty = 0, L.rows - 1 do
            for tx = 0, L.cols - 1 do
                local key = tileKey(L.level, tx, ty)
                if not tiles[key] and not pending[key] then
                    pending[key] = GetGameTimer()
                    TriggerServerEvent('VI-MPMaps:tile', L.level, tx, ty)
                end
            end
        end
    end
    miniClear()
    miniPos = nil
    if open then
        centreOnMe()
        draw()
    end
end)

RegisterNetEvent('VI-MPMaps:tile', function(level, x, y, data)
    if type(data) ~= 'string' then return end
    local key = tileKey(level, x, y)
    pending[key] = nil
    if not tiles[key] then tileCount = tileCount + 1 end
    tiles[key] = { data = data, used = GetGameTimer() }
    if open then draw() end
end)

RegisterNetEvent('VI-MPMaps:picture', function(pixels, w, h)
    if not pixels then
        missing = true
        print('VI-MPMaps: this server has no map picture')
    else
        pic, picW, picH = pixels, w, h
        if open then
            SetOverlayImage('map', pic, picW, picH, 0, 0, { height = 0.5, layer = LAYER + 1 })
            centreOnMe()
        end
    end
    if open then draw() end
end)

RegisterNetEvent('VI-MPMaps:icons', function(list)
    if type(list) == 'table' then icons = list end
end)

AddEventHandler('VI-MPSpawn:pointList', function(list)
    if type(list) == 'table' then spawns = list end
end)

AddEventHandler('VI-MPBlips:list', function(list)
    if type(list) == 'table' then blips = list end
end)

-- The minimap: north up, on this player, in the card VI-MPHealth draws at the bottom left (it gives the place with
-- VI-MP:minimapArea). Tiles of the sharpest level (level 0 under them while they come), the players and the
-- server's icons, this player's arrow, and an "N" chip. Off with Config.Minimap = false.
local ARROWS = { '↑', '↗', '→', '↘', '↓', '↙', '←', '↖' }   -- clockwise from north

miniClear = function()
    for id in pairs(miniLast) do RemoveOverlayText(id) end
    miniLast = {}
    for k in pairs(miniView.made) do RemoveOverlayText('m' .. k) end
    miniView.made = {}
end

local function drawMini(force)
    if not miniView.x then return end
    if not levels then
        -- no tiles on the server (yet): the place stays, with a word
        local key = ('none %s %.4f %.4f'):format(tostring(missing), miniView.x, miniView.y)
        if key == miniPos and not force then return end
        miniPos = key
        local v = miniView
        miniClear()
        SetOverlayRect('mmbg', v.x, v.y, v.w, v.h, { backgroundColor = { 20, 10, 28 }, background = 255, radius = 4, layer = 2 })
        SetOverlayText('mmnone', missing and 'No map tiles on this server' or 'Loading the map...', v.x, v.y + v.h / 2 - 0.011,
            { width = v.w, height = 0.022, align = 'center', size = 13, color = SOFT, layer = 4 })
        miniLast = { mmbg = true, mmnone = true }
        return
    end
    local ped = PlayerPedId()
    local p = ped and GetEntityCoords(ped)
    if not p then return end
    local sw, sh = screenSize()
    local px, py = toPicture(p.x, p.y)
    local head = GetEntityHeading and GetEntityHeading(ped) or 0
    -- the game's heading: radians, counter-clockwise from north (Config.MinimapHeadingSign = 1 if it turns the other way)
    local sign = Config.MinimapHeadingSign or -1
    local turn = (sign * head) % (2 * math.pi)
    local arrow = ARROWS[math.floor(turn / (math.pi / 4) + 0.5) % 8 + 1]
    local key = ('%.1f %.1f %s %.4f %.4f %.4f %.4f'):format(px, py, arrow, miniView.x, miniView.y, miniView.w, miniView.h)
    if key == miniPos and not force then return end
    miniPos = key
    local v = miniView
    local L = levels[#levels]
    local scale = levels[1].upp / L.upp * (Config.MinimapZoom or 1) * sh / 1440   -- level pixels at 1440p
    local cw, ch = v.w * sw / scale, v.h * sh / scale
    local sx, sy = px - cw / 2, py - ch / 2
    local used = {}
    local function mark(id) used[id] = true end
    SetOverlayRect('mmbg', v.x, v.y, v.w, v.h, { backgroundColor = { 20, 10, 28 }, background = 255, radius = 4, layer = 2 }); mark('mmbg')
    local complete = drawTiles(v, L, 4, sx, sy, scale, sw, sh, mark, true)
    if L ~= levels[1] and not complete then drawTiles(v, levels[1], 3, sx, sy, scale, sw, sh, mark, false) end
    dropOldTiles()
    local function at(x, y)
        local qx, qy = toPicture(x, y)
        local fx, fy = v.x + (qx - sx) * scale / sw, v.y + (qy - sy) * scale / sh
        if fx < v.x + 0.004 or fx > v.x + v.w - 0.004 or fy < v.y + 0.007 or fy > v.y + v.h - 0.007 then return nil end
        return fx, fy
    end
    local function dot(id, x, y, glyph, color, size)
        local fx, fy = at(x, y)
        if not fx then return end
        SetOverlayText(id, glyph, fx - 0.008, fy - 0.011, { width = 0.016, height = 0.022, align = 'center', size = size, color = color, layer = 6 }); mark(id)
    end
    if Config.ShowBlips then
        for i, b in ipairs(blips) do dot('mb' .. i, b.x, b.y, '◆', { 176, 132, 255 }, 13) end
    end
    if Config.ShowPlayers and GetPlayerMapPositions then
        for _, q in ipairs(GetPlayerMapPositions()) do
            if not q.me then dot('mp' .. q.id, q.x, q.y, '●', PINK, 15) end
        end
    end
    -- this player: the arrow in the middle
    local cxm, cym = v.x + v.w / 2, v.y + v.h / 2
    SetOverlayText('mme', arrow, cxm - 0.01, cym - 0.014, { width = 0.02, height = 0.028, align = 'center', size = 22, color = SOFT, layer = 7 }); mark('mme')
    -- the "N" chip, top right
    local nw = 0.022
    SetOverlayText('mmn', 'N ▲', v.x + v.w - nw - 0.004, v.y + 0.006, { width = nw, height = 0.02, align = 'center', size = 12, color = { 255, 240, 250 },
        background = 200, backgroundColor = { 44, 16, 54 }, radius = 4, layer = 7 }); mark('mmn')
    for id in pairs(miniLast) do if not used[id] then RemoveOverlayText(id) end end
    miniLast = used
end

AddEventHandler('VI-MP:minimapArea', function(x, y, w, h)
    if Config.Minimap == false or type(x) ~= 'number' then return end
    local changed = miniView.x ~= x or miniView.y ~= y or miniView.w ~= w or miniView.h ~= h
    if changed and miniView.x then miniClear() end
    miniView.x, miniView.y, miniView.w, miniView.h = x, y, w, h
    if changed then drawMini(true) end
end)

CreateThread(function()
    while IsWorldReady and not IsWorldReady() do Wait(500) end
    if Config.Minimap == false then return end
    TriggerEvent('VI-MPBlips:request')   -- the server's icons, on the minimap too
    local said = 0
    while true do
        Wait(250)
        local now = GetGameTimer()
        if now - said > 4000 then
            said = now
            TriggerEvent('VI-MPMaps:minimap', true)   -- VI-MPHealth makes room in its card
            if Config.HideGameRadar ~= false and DisplayRadar then DisplayRadar(false) end
        end
        drawMini(false)
    end
end)

-- M: VI-MP's pause menu, with the map in the middle (M again or Esc closes it).
local function show()
    if IsTextInputOpen and IsTextInputOpen() then return end
    if OpenPauseMenu then OpenPauseMenu('session') end
end
AddEventHandler('VI-MPMaps:open', show)

RegisterCommand('map', show)
RegisterKeyMapping('map', 'Open the map', 'keyboard', Config.Key)

CreateThread(function()
    while IsWorldReady and not IsWorldReady() do Wait(500) end
    if Config.DisableGamePauseMenu and SetGamePauseMenu then
        SetGamePauseMenu(false)
        print('VI-MPMaps: the game\'s pause menu and map are off, ' .. Config.Key .. ' opens the pause menu with the server\'s map')
    end
    TriggerServerEvent('VI-MPMaps:get')   -- the levels (or the picture), in the background
end)

AddEventHandler('onClientResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    hide()
    miniClear()
    TriggerEvent('VI-MPMaps:minimap', false)
    if Config.HideGameRadar ~= false and DisplayRadar then DisplayRadar(true) end
    if SetGamePauseMenu then SetGamePauseMenu(true) end
end)
