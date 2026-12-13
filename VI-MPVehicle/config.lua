Config = {}

-- The key that opens the vehicle menu (in a vehicle), and its command (/vehicle).
Config.MenuKey = 'F5'

-- Who may use the menu and /repair, /dirt: 'everyone' or 'staff'.
Config.Allowed = 'everyone'

-- Seconds between two repairs of a player (not the staff). 0: no limit.
Config.RepairCooldown = 30

-- Paints and looks offered (a look preset sets the paint and the variant in one hash). VI-MP lists the ones
-- that fit the vehicle by itself when the game allows it; these are added to them:
--   { label = 'Pink', preset = 'name_of_the_preset' or 0x12345678 }
Config.Presets = { }

-- Parts offered (added or taken off): { label = 'Spoiler', item = 'name_of_the_item' or 0x12345678 }.
Config.Items = { }

-- Where the menu is (0..1 of the screen: its top left corner) and its width.
Config.X = 0.735
Config.Y = 0.2
Config.Width = 0.245
