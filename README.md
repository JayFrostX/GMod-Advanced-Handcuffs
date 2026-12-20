# Advanced Handcuffs

Standalone Garry's Mod handcuff SWEP for Sandbox and DarkRP.

## Install
Place this repository folder inside garrysmod/addons/, then restart the game/server.

Spawn **Advanced Handcuffs** from Weapons > Law Enforcement.

## Controls
- Left click: cuff a target, or release an already cuffed target.
- Right click: start/stop escorting a cuffed target.
- Reload: release a cuffed target.

## Included in this first implementation
- Server-authoritative restraint state.
- Standard player and NPC support.
- Restrained players cannot move, switch weapons, pick up weapons, use entities, or enter vehicles.
- Player weapons are temporarily stripped and restored on release.
- NPCs are placed in a stationary scripted state and their movement/collision settings are restored.
- Escort behavior for players and NPCs.
- Cleanup when players die/disconnect or entities are removed.
- Permission defaults: admins in Sandbox; DarkRP CP jobs and admins.

## Configuration
Edit the defaults in lua/autorun/advanced_handcuffs.lua:
- ADVHC.Config.Range
- ADVHC.Config.AllowNPCs / AllowPlayers
- ADVHC.Config.NPCFollowDistance
- ADVHC.Config.AllowCuffing(ply)

## Current limitations
This is the initial functional foundation, not yet a finished commercial-grade arrest package. Next planned work includes a proper interaction UI, arrest/jail integration, escape/lockpick mechanics, cuff models and sounds, improved NPC follow locomotion, and compatibility adapters for NextBots/custom actors. Test on a staging server first. It has not been tested in-game by the authoring assistant.
