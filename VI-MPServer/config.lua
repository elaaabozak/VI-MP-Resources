Config = {}

-- Shown to each player who joins ({name} is their name). Empty: no message.
Config.Welcome = 'Welcome {name}! Type /help for the commands.'

-- Words that are not sent in the chat (the player is told why).
Config.BlockedWords = { }

-- A notice sent to everyone every few minutes (0: none).
Config.AnnounceEveryMinutes = 0
Config.Announce = 'Join our Discord: discord.gg/RwxdJ8BHn7'

-- Stamina (VI-MPHealth shows it and applies it): how many seconds of sprint a full bar gives, how many
-- seconds it takes to fill again, and how full it must be (0..1) before the player can sprint again once
-- empty. Stamina = false: unlimited sprint.
Config.Stamina = true
Config.StaminaSeconds = 20
Config.StaminaRegenSeconds = 10
Config.StaminaResume = 0.25
