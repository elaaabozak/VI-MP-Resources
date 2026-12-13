-- VI-MP health: health and stamina above the minimap, who killed whom in the chat. /stats, /heal, /kill.
-- Add "ensure VI-MPHealth" to server.cfg.
fx_version 'cerulean'
game 'gta6'

author 'VI-MP'
description 'Health and stamina bars, kill feed, /heal, /kill, /stats'
version '1.0.0'

shared_script 'config.lua'
client_script 'client/main.lua'
server_script 'server/main.lua'
