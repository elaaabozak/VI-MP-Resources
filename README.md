# VI-MP Resources

<img width="1344" height="756" alt="Gemini_Generated_Image_wrxhakwrxhakwrxh" src="https://github.com/user-attachments/assets/eb97ffd2-b349-4430-b473-4cad15cfaaa2" />


The base resources for **VI-MP** servers: chat, spawn points, a free roam menu, health and kill feed,
weapon damage, map icons, a map and a server logo. Like the base packs of other multiplayer mods: take them all,
or only the ones you want, and change their `config.lua`.

Lua 5.4, FiveM-style manifests (`fxmanifest.lua`). Needs **VI-MP 0.1.3** or newer (server and game).

## Install

1. Download this repository (**Code > Download ZIP**, or `git clone`).
2. Copy the `VI-MP*` folders into the `resources` folder beside `Launch Server.exe`.
3. Add these lines to `server.cfg` (keep this order: `VI-MPServer` first):

```cfg
ensure VI-MPServer
ensure VI-MPChat
ensure VI-MPSpawn
ensure VI-MPFreeroam
ensure VI-MPHealth
ensure VI-MPWeapons
ensure VI-MPBlips
ensure VI-MPMaps
ensure VI-MPIcon
ensure VI-MPVehicle
```

4. Restart the server, or type `ensure <name>` in its console.

Players get the client scripts by themselves when they join: nothing to install on their side.

## The resources

| Resource | What it does | Needs |
|---|---|---|
| `VI-MPServer` | base resource: welcome message, `/players`, `/me`, `/roll`, `/pos`, console `announce`, stamina settings | |
| `VI-MPChat` | chat in game: **T** to write, lines fade after 15 s, command suggestions (`/ki` → `/kill`, Tab completes), `/clearchat` | VI-MPServer |
| `VI-MPSpawn` | spawn points (one or several) for arrivals and respawns | VI-MPServer |
| `VI-MPFreeroam` | small menu on the right at each spawn: character (woman / man), spawn point, vehicle (none by default), weapon (none by default), then PLAY; **F3** reopens it. Mouse and controller | VI-MPServer (VI-MPSpawn for the spawn choice) |
| `VI-MPHealth` | health and stamina above the minimap, kill feed in the chat, `/stats`, `/heal`, `/kill`, console `heal <id> [hp]`, `kill <id>` | VI-MPServer, `server_health=1` in the game's `VI-MP.ini` (default) |
| `VI-MPVehicle` | vehicle menu (**F5**, `/vehicle`): repair, clean, dirt, paints / looks and parts you list in its config; `/repair`, `/dirt` | VI-MPServer |
| `VI-MPWeapons` | the damage of each weapon on players | VI-MPServer, VI-MP server health |
| `VI-MPBlips` | your own icons on the map, minimap on or off (experimental) | VI-MPServer |
| `VI-MPMaps` | the server's own map inside VI-MP's pause menu (**M** opens its MAP tab) with the players and the server's icons, instead of the game's pause map. Bring your own map tiles or `map.jpg` (see `VI-MPMaps/README.md`) | VI-MPServer (VI-MPBlips for its icons) |
| `VI-MPGuard` | anti-cheat: forbidden weapons and vehicles (none by default), hit distance / damage, speed, chat spam, heartbeat checks; kick, ban or log | VI-MPServer |
| `VI-MPIcon` | your server's logo, small, top right: replace `logo.png` | VI-MPServer |

Every command and key: see `docs/wiki/commands.md` in the VI-MP repository.

## Configure

Each resource has a `config.lua` with comments. The most used:

- `VI-MPSpawn/config.lua`: `Config.Spawns`, one line per point (`x, y, z`, heading in **radians**). Your position: the admin menu (**F1**) > Self > Copy my position.
- `VI-MPServer/config.lua`: the welcome message and the stamina (`Config.StaminaSeconds`: seconds of sprint, `Config.StaminaRegenSeconds`).
- `VI-MPHealth/config.lua`: the bars' place, `/heal` for everyone or the staff only and its cooldown, `/kill`.
- `VI-MPVehicle/config.lua`: who may use it, the repair cooldown, `Config.Presets` (paints / looks) and `Config.Items` (parts) by name or hash ("Show my look" in the menu writes your car's current ones to the log).
- `VI-MPFreeroam/config.lua`: the vehicles and weapons in the menu, the menu key, the ammo, the vehicle cooldown.
- `VI-MPWeapons/config.lua`: damage by weapon kind (`Config.Kinds`), by weapon (`Config.Weapons`), `Config.Multiplier` (0: nobody can hurt anyone).
- `VI-MPBlips/config.lua`: `Config.Minimap = true / false`, `Config.Blips`.
- `VI-MPGuard/config.lua`: `Config.Action` (`kick`, `ban`, `log`), `Config.ForbiddenWeapons` / `ForbiddenWeaponKinds` / `ForbiddenVehicles`, the checks' limits and strikes.
- `VI-MPIcon`: put your own `logo.png` (PNG or JPG, transparent background works) in its folder.

## Save data

Resources can keep data on the server (inventories, weapons, money...) with the key-value functions
(`SetResourceKvp`, `GetResourceKvpString`, `GetResourceKvpInt`, `DeleteResourceKvp`, `GetResourceKvpKeys`...),
like FiveM's. Each resource has its own file in the server's `data\kvp` folder. See `server/resources/README.md`.

## Make your own

Copy a resource folder, rename it, and change its `fxmanifest.lua`. The server and client functions
are listed in `server/resources/README.md` of the VI-MP repository.

## License

GPL-3.0-or-later, like VI-MP. See `LICENSE`.
