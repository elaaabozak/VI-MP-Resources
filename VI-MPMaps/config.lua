Config = {}

-- The key that opens VI-MP's pause menu (as Esc does): the map is drawn in its middle.
Config.Key = 'M'

-- true: the game's own pause menu and map stay closed (their icons cannot be hidden online).
Config.DisableGamePauseMenu = true

-- The map (not included, see README.md). Best: a tiles\ folder in this resource (tiles.txt and
-- <level>_<x>_<y>.jpg, 512 x 512): sharp at every zoom, and players only download the tiles they look at.
-- Without tiles\tiles.txt, the server sends one picture instead: Config.Image, at most ImageHeight pixels
-- high (up to 1024: sharper, but more to download when they join).
Config.Image = 'map.jpg'
Config.ImageHeight = 1024

-- Where the game's positions fall on the picture, in pixels of the picture as it is in the folder:
--   px = OriginX + x / UnitsPerPixel        py = OriginY - y / UnitsPerPixel      (north up)
-- These fit the 1240 x 1640 Leonida day map; change them for another picture. With tiles, tiles.txt gives
-- each level's own values, and Width / Height are the size of the whole map at level 0.
Config.Calibration = { OriginX = 840.55, OriginY = 887.05, UnitsPerPixel = 12.2, Width = 1240, Height = 1640 }

-- On the map: the players (with their names) and the server's icons (VI-MPBlips).
Config.ShowPlayers = true
Config.ShowNames = true
Config.ShowBlips = true

-- Small pictures (.png, transparent background) for the map, in this resource's folder: a name and its file.
-- The point's place is the picture's bottom centre (a pin's tip). Add your own and use their names below,
-- or in VI-MPBlips (mapIcon = 'name' on an icon line).
Config.Icons = {
    spawn = 'icons/spawn.png',
}
Config.IconSize = 0.032         -- their height, 0..1 of the window

-- The spawn points of VI-MPSpawn on the map, with this icon (false: not shown).
Config.SpawnIcon = 'spawn'

-- The zoom: 1 = the map fills its place in the pause menu (it can never show past its edges), from MinZoom up
-- to MaxZoom; StartZoom when the pause menu opens (on you). MinZoom 2: zooming out stops before the far tiles
-- that looked broken.
Config.MinZoom = 2
Config.MaxZoom = 16
Config.StartZoom = 3

-- The minimap: the server's map in VI-MPHealth's card at the bottom left (north up, on you), with the players
-- and the server's icons. MinimapZoom: 1 = the sharpest tiles at their own size on a 1440p screen (bigger: closer).
-- HideGameRadar: the game's own radar is turned off while ours shows. MinimapHeadingSign: -1 for the game's
-- headings (counter-clockwise), 1 if your arrow turns the wrong way.
-- Off by default: the game's own minimap stays (it shows the server's icons of VI-MPBlips and the players).
Config.Minimap = true
Config.MinimapZoom = 1.0
Config.HideGameRadar = true
Config.MinimapHeadingSign = -1
