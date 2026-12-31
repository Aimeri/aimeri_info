# aimeri_info

A read-only character/player information dashboard for FiveM. Character and framework data are retrieved through `aimeri_bridge`; live ped, location and vehicle telemetry are collected client-side for the player opening the UI.

## Dependencies
- `aimeri_bridge` (must start before `aimeri_info`)
- `ox_lib` (also required by the current aimeri_bridge release)

The resource does not call QBOX or QBCore exports directly. Framework selection and character access are delegated to `aimeri_bridge`.

## Installation
1. Place `aimeri_info` in your resources directory.
2. Ensure `aimeri_bridge` and `ox_lib` are started first.
3. Add `ensure aimeri_info` after `ensure aimeri_bridge` in `server.cfg`.
4. In game, use `/info`.

## Commands
- `/info` — open your character information dashboard.
- `/inforefresh` — refresh the dashboard while it is open (configurable).

## Configuration
Edit `config.lua`:
- `Config.Command` — open command.
- `Config.RefreshCommand` — refresh command; set to an empty string to disable.
- `Config.ShowRawMetadata` — show the full framework metadata table.
- `Config.ShowRawPlayerData` — show additional raw player data fields.
- `Config.MaxRawDepth` and `Config.MaxRawEntries` — bound raw data serialization.
- `Config.Debug` — additional server logging.

## Information collected
Character identity, character slot, employment, duty, gang, account balances, framework metadata, available permission fields, player/session ID and ping, live health/armor/stamina/wanted level, street/zone/coordinates/heading/interior, current weapon/ammo, and current vehicle details including plate, model, class, fuel and health values.

Fields that the active framework does not provide are shown as `Unavailable`. Vehicle information appears when the player is seated in a vehicle. Some optional fields vary by framework and server resources.

## Notes
- This is a self-view only. The server callback only returns the requesting player's own data.
- The script is read-only and does not modify character data.
- No SQL tables or additional inventory/target resources are required.
- Raw player data can contain server-specific metadata. It is only sent to the requesting player and can be disabled in config.
