# VI-MP Resources

![VI-MP Resources](assets/banner.png)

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
```

4. Restart the server, or type `ensure <name>` in its console.

Players get the client scripts by themselves when they join: nothing to install on their side.

## The resources

| Resource | What it does | Needs |
|---|---|---|
| `VI-MPServer` | base resource: welcome message, `/players`, `/me`, `/roll`, `/pos`, console `announce` | |
| `VI-MPChat` | chat in game: **T** to write, lines fade after 15 s, `/clearchat` | VI-MPServer |
| `VI-MPSpawn` | spawn points (one or several) for arrivals and respawns | VI-MPServer |
| `VI-MPFreeroam` | menu at each spawn: character (woman / man), spawn point, vehicle, weapon, then PLAY; **F3** reopens it | VI-MPServer (VI-MPSpawn for the spawn choice) |
| `VI-MPHealth` | health bar, kill feed in the chat, `/stats`, console `heal <id> [hp]` | VI-MPServer, `server_health=1` in the game's `VI-MP.ini` (default) |
| `VI-MPWeapons` | the damage of each weapon on players | VI-MPServer, VI-MP server health |
| `VI-MPBlips` | your own icons on the map, minimap on or off (experimental) | VI-MPServer |
| `VI-MPMaps` | the server's own map (**M**) with the players and the server's icons, instead of the game's pause map. Bring your own `map.jpg` (see `VI-MPMaps/README.md`) | VI-MPServer (VI-MPBlips for its icons) |
| `VI-MPIcon` | your server's logo, small, top right: replace `logo.png` | VI-MPServer |

Every command and key: see `docs/wiki/commands.md` in the VI-MP repository.

## Configure

Each resource has a `config.lua` with comments. The most used:

- `VI-MPSpawn/config.lua`: `Config.Spawns`, one line per point (`x, y, z`, heading in **radians**). Your position: the admin menu's TOOLS tab (**F1**).
- `VI-MPFreeroam/config.lua`: the vehicles and weapons in the menu, the menu key, the ammo, the vehicle cooldown.
- `VI-MPWeapons/config.lua`: damage by weapon kind (`Config.Kinds`), by weapon (`Config.Weapons`), `Config.Multiplier` (0: nobody can hurt anyone).
- `VI-MPBlips/config.lua`: `Config.Minimap = true / false`, `Config.Blips`.
- `VI-MPIcon`: put your own `logo.png` (PNG or JPG, transparent background works) in its folder.

## Make your own

Copy a resource folder, rename it, and change its `fxmanifest.lua`. The server and client functions
are listed in `server/resources/README.md` of the VI-MP repository.

## License

GPL-3.0-or-later, like VI-MP. See `LICENSE`.
