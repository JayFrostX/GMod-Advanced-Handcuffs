# Advanced Handcuffs

A standalone Garry's Mod handcuff SWEP for Sandbox and DarkRP.

## Install

1. Download this repository as a ZIP.
2. Extract the addon folder into `garrysmod/addons/`.
3. Restart the game or reload addons.
4. Spawn **Advanced Handcuffs** from **Weapons → Law Enforcement**.

The addon ships with its compiled handcuff model and material files. No separate Workshop model subscription is required.

## Controls

- **Left click:** Handcuff a player or NPC; left-click again to release.
- **Right click:** Start or stop escorting a restrained target.
- **Reload:** Release the aimed-at restrained target.

## Features

- Server-authoritative restraint state.
- Player and standard NPC support.
- Restrained players cannot move, switch weapons, pick up weapons, use entities, or enter vehicles.
- Player weapons are temporarily removed and restored on release, including the previously active weapon when available.
- NPCs enter a restrained idle state; escort uses native NPC navigation rather than repeated teleportation.
- Player escort movement.
- Cleanup when players die or disconnect, or restrained entities are removed.
- Default permissions: admins in Sandbox; DarkRP CP jobs and admins.

## Configuration

Edit the defaults in `lua/autorun/advanced_handcuffs.lua`:

- `ADVHC.Config.Range`: cuff interaction range.
- `ADVHC.Config.AllowNPCs`: enable or disable NPC restraints.
- `ADVHC.Config.AllowPlayers`: enable or disable player restraints.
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

## Model source and rebuild

The compiled model is included at `models/weapons/w_advanced_handcuffs.*`, with its VMT/VTF materials under `materials/models/weapons/advanced_handcuffs/`.

The original asset pack is retained as `handcuffs.zip` because it is the reproducible source for the model build. It is not loaded by Garry's Mod at runtime.

To rebuild after changing the source asset:

1. Open the repository's **Actions** tab.
2. Run **Build handcuff Source model**.
3. Download the `advanced-handcuffs-gmod-model` artifact or let the workflow commit the generated model/material files.

The workflow uses Blender to import the GLB and export Source SMD/QC, VTFCmd to create VTF textures, and StudioMDL-CE to compile the model.

## Compatibility notes

- NPC escort requires a working native NPC navigator. Some custom NPCs disable or replace Source navigation and may not follow.
- NextBots and custom non-NPC actors are not supported.
- DarkRP job permissions depend on the server's CP job setup.
- Test on a staging server before deploying to a live server.

## Not included

Arrest/jail integration, escape or lockpick mechanics, confiscation/inspection, and custom sound/animation systems are not part of the current addon.
