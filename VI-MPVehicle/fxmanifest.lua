-- VI-MP vehicle: a small menu for the vehicle you are in (repair, clean, dirt, paint and look presets, parts),
-- and /repair, /dirt. Other players see the look within 2 seconds (VI-MP's look sync).
-- Add "ensure VI-MPVehicle" to server.cfg.
fx_version 'cerulean'
game 'gta6'

author 'VI-MP'
description 'Vehicle menu: repair, clean, colour and parts'
version '1.0.0'

shared_script 'config.lua'
client_script 'client/main.lua'
server_script 'server/main.lua'
