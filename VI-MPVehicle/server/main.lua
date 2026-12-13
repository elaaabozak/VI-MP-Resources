-- VI-MP vehicle, on the server: who may use the menu (Config.Allowed), the repair cooldown.
local lastRepair = {}

local function allowed(src)
    return Config.Allowed == 'everyone' or (IsPlayerStaff and IsPlayerStaff(src))
end

local function tell(src, text)
    TriggerClientEvent('VI-MP:notify', src, text, 'VEHICLE')
end

-- The game asks before each action; the answer comes back as 'VI-MPVehicle:ok' (or a notification).
RegisterNetEvent('VI-MPVehicle:ask', function(action, a, b)
    local src = source
    if not allowed(src) then return tell(src, 'The vehicle menu is for the staff on this server.') end
    if action == 'repair' and not (IsPlayerStaff and IsPlayerStaff(src)) and Config.RepairCooldown > 0 then
        local wait = (lastRepair[src] or -1e9) + Config.RepairCooldown * 1000 - GetGameTimer()
        if wait > 0 then return tell(src, ('You can repair again in %d s.'):format(math.ceil(wait / 1000))) end
        lastRepair[src] = GetGameTimer()
    end
    TriggerClientEvent('VI-MPVehicle:ok', src, action, a, b)
end)

AddEventHandler('playerDropped', function()
    lastRepair[source] = nil
end)
