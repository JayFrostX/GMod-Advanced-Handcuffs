# Advanced Handcuffs

A standalone Garry's Mod handcuff SWEP designed for Sandbox and DarkRP.

## Install

1. Download the repository as a ZIP.
2. Place the extracted addon folder in `garrysmod/addons/`.
3. Restart the game or server.
4. Spawn **Advanced Handcuffs** from **Weapons > Law Enforcement**.

## Controls

- **Left click:** Handcuff a player/NPC, or release a restrained target.
- **Right click:** Start or stop escorting a restrained target.
- **Reload:** Release a restrained target.

## Current features

- Server-authoritative restraint state.\n- Custom locally rendered steel handcuffs for first-person and third-person views; no extra Workshop model dependency.
- Supports players and standard scripted NPC entities (`IsNPC()`).
- Restrained players cannot move, switch weapons, pick up weapons, use entities, or enter vehicles.
- Player weapons are temporarily removed and restored on release, including the previously active weapon when available.
- NPCs are restrained in a stationary scripted state.
- NPC escort uses the NPC's native last-position navigation and forced-go schedule instead of teleporting the NPC with repeated `SetPos()` calls. It refreshes stale destinations and retries when the NPC stalls, while preserving normal locomotion animation when its AI/navigation supports the schedule.
- Player escort movement.
- Cleanup when players die/disconnect or entities are removed.
- Default permissions: admins in Sandbox; DarkRP CP jobs and admins.

## Configuration

Edit the defaults in `lua/autorun/advanced_handcuffs.lua`:

- `ADVHC.Config.Range`: cuff interaction range.
- `ADVHC.Config.AllowNPCs`: enable/disable NPC restraints.
- `ADVHC.Config.AllowPlayers`: enable/disable player restraints.
- `ADVHC.Config.NPCFollowDistance`: NPC distance behind the escorting officer.
- `ADVHC.Config.NPCFollowUpdate`: how often the NPC follow destination is refreshed.
- `ADVHC.Config.PlayerEscortSpeed`: escorted player movement speed.
- `ADVHC.Config.AllowCuffing(ply)`: permission callback.

Example permission customization:

```lua
ADVHC.Config.AllowCuffing = function(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if ply:IsAdmin() then return true end
    return DarkRP and ply.isCP and ply:isCP() or false
end
```

## Compatibility notes

- NPC escort depends on the NPC having a functional native navigator and supporting `SCHED_FORCED_GO`. Some custom NPCs disable or replace normal Source NPC navigation and may not follow.
- NextBots and custom non-NPC actors are not supported by this version.
- DarkRP job permissions depend on the server's DarkRP CP job setup.
- Test on a staging server before deploying to a live server.

## Not implemented yet

This is still an evolving addon. Arrest/jail integration, escape and lockpick mechanics, a dedicated interaction menu, confiscation/inspection, custom cuff models, and sound/animation polish are not included yet.


## Building the real handcuff model

The repository includes `handcuffs.zip` and a GitHub Actions workflow that converts its `source/cuffs.glb` asset into a Source-engine model:

1. Open **Actions → Build handcuff Source model** and run the workflow, or push a change to `handcuffs.zip` / the conversion script.
2. The workflow extracts the GLB and texture maps, exports the geometry to SMD, converts the diffuse and normal maps to VTF, and compiles the QC with StudioMDL-CE.
3. On success, it commits the compiled model files into `models/weapons/` and the materials into `materials/models/weapons/advanced_handcuffs/`.
4. It also uploads an `advanced-handcuffs-gmod-model` build artifact.

The SWEP references `models/weapons/w_advanced_handcuffs.mdl`. The compiled model is required for the weapon's real first- and third-person handcuff appearance.

The workflow uses Blender for GLB import, StudioMDL-CE for Source model compilation, and VTFCmd for VTF texture conversion. Build logs are available in the Actions run if any conversion stage fails.
