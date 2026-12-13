Config = {}

-- Health and stamina in a card at the bottom left: its left edge, its width and where its bottom is (0..1 of
-- the screen). false: no card.
Config.Bar = true
Config.X = 0.012
Config.Width = 0.14
Config.Bottom = 0.975

-- The server's minimap (VI-MPMaps) at the top of the card, this high (0..1 of the screen). false: none.
Config.Minimap = true
Config.MinimapHeight = 0.15

-- Full health when the player appears (first spawn and after each death).
Config.FullHealthOnSpawn = true

-- A hit counts for the kill when it came at most this many seconds before the death.
Config.KillWindow = 10

-- Kills and deaths in the chat, for everyone.
Config.KillFeed = true

-- /heal for the players themselves: 'everyone', 'staff' or false (the staff can always heal anyone).
Config.HealCommand = 'everyone'
-- Seconds between two /heal of a player (not the staff).
Config.HealCooldown = 60
-- /kill (kill yourself) for everyone; the staff can always kill another player with /kill <id>.
Config.KillCommand = true

-- Stamina: sprinting uses it; at 0 the player cannot sprint until it is back to StaminaResume (0..1).
-- VI-MPServer's config (Config.StaminaSeconds / StaminaRegenSeconds) wins over these when it runs.
Config.Stamina = true
Config.StaminaSeconds = 20
Config.StaminaRegenSeconds = 10
Config.StaminaResume = 0.25
