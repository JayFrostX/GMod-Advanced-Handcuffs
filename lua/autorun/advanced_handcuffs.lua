ADVHC = ADVHC or {}
ADVHC.Config = ADVHC.Config or {}

local defaults = {
    Range = 110,
    AllowNPCs = true,
    AllowPlayers = true,
    NPCFollowDistance = 85,
    NPCFollowUpdate = 0.4,
    PlayerEscortSpeed = 115,
    AllowCuffing = function(ply)
        if not IsValid(ply) or not ply:IsPlayer() then return false end
        if DarkRP and ply.isCP and ply:isCP() then return true end
        return ply:IsAdmin()
    end
}
for key, value in pairs(defaults) do
    if ADVHC.Config[key] == nil then ADVHC.Config[key] = value end
end

ADVHC.Targets = ADVHC.Targets or setmetatable({}, {__mode = "k"})
ADVHC.Escorts = ADVHC.Escorts or setmetatable({}, {__mode = "k"})

local function validTarget(ent)
    return IsValid(ent) and (
        (ent:IsPlayer() and ADVHC.Config.AllowPlayers) or
        (ent:IsNPC() and ADVHC.Config.AllowNPCs)
    )
end

local function notify(ply, message)
    if IsValid(ply) and ply:IsPlayer() then
        ply:ChatPrint("[Handcuffs] " .. message)
    end
end

function ADVHC.CanUse(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if not isfunction(ADVHC.Config.AllowCuffing) then return false end
    return ADVHC.Config.AllowCuffing(ply) == true
end

function ADVHC.IsRestrained(ent)
    return IsValid(ent) and ADVHC.Targets[ent] ~= nil
end

local function snapshotNPC(ent)
    return {
        moveType = ent:GetMoveType(),
        npcState = ent:GetNPCState(),
        collision = ent:GetCollisionGroup()
    }
end

local function stopNPC(ent, state)
    if not IsValid(ent) then return end
    if state and state.npc then
        ent:SetMoveType(state.npc.moveType or MOVETYPE_STEP)
        ent:SetNPCState(state.npc.npcState or NPC_STATE_IDLE)
        ent:SetCollisionGroup(state.npc.collision or COLLISION_GROUP_NPC)
    end
    ent:SetSchedule(SCHED_IDLE_STAND)
end

function ADVHC.GetTarget(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local trace = ply:GetEyeTrace()
    if not trace or not validTarget(trace.Entity) then return end
    if ply:GetPos():DistToSqr(trace.Entity:GetPos()) > ADVHC.Config.Range ^ 2 then return end
    return trace.Entity
end

function ADVHC.Cuff(actor, target)
    if not ADVHC.CanUse(actor) then
        notify(actor, "Not authorized.")
        return false
    end
    if not validTarget(target) or actor == target or ADVHC.IsRestrained(target) then return false end
    if actor:GetPos():DistToSqr(target:GetPos()) > ADVHC.Config.Range ^ 2 then
        notify(actor, "Target is too far away.")
        return false
    end
    if target:IsPlayer() and (not target:Alive() or target:InVehicle()) then return false end
    if target:IsNPC() and target:Health() <= 0 then return false end

    local state = {by = actor, kind = target:IsPlayer() and "player" or "npc", time = CurTime()}
    if target:IsPlayer() then
        state.weapons = {}
        local active = target:GetActiveWeapon()
        state.activeWeapon = IsValid(active) and active:GetClass() or nil
        for _, weapon in ipairs(target:GetWeapons()) do
            if IsValid(weapon) then state.weapons[#state.weapons + 1] = weapon:GetClass() end
        end
        target:StripWeapons()
    else
        state.npc = snapshotNPC(target)
        target:SetNPCState(NPC_STATE_SCRIPT)
        target:SetSchedule(SCHED_IDLE_STAND)
        target:SetMoveType(MOVETYPE_NONE)
        target:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    end

    ADVHC.Targets[target] = state
    target:SetNWBool("advhc_restrained", true)
    notify(actor, "Target restrained.")
    if target:IsPlayer() then notify(target, "You have been handcuffed.") end
    hook.Run("ADVHC_OnCuffed", actor, target)
    return true
end

function ADVHC.Uncuff(actor, target, reason)
    if not IsValid(target) or not ADVHC.IsRestrained(target) then return false end
    if IsValid(actor) and actor:IsPlayer() then
        if not ADVHC.CanUse(actor) then notify(actor, "Not authorized.") return false end
        local stateCheck = ADVHC.Targets[target]
        if stateCheck and IsValid(stateCheck.by) and stateCheck.by ~= actor and not actor:IsAdmin() then
            notify(actor, "Only the restraining officer or an admin can release this target.")
            return false
        end
    end

    local state = ADVHC.Targets[target]
    ADVHC.Targets[target] = nil
    ADVHC.Escorts[target] = nil
    target:SetNWBool("advhc_restrained", false)

    if target:IsNPC() then
        stopNPC(target, state)
    elseif target:IsPlayer() and target:Alive() then
        for _, class in ipairs(state.weapons or {}) do
            if weapons.GetStored(class) then target:Give(class) end
        end
        if state.activeWeapon and target:HasWeapon(state.activeWeapon) then
            target:SelectWeapon(state.activeWeapon)
        end
    end

    notify(actor, "Target released.")
    if target:IsPlayer() then notify(target, reason or "You have been released.") end
    hook.Run("ADVHC_OnUncuffed", actor, target, reason)
    return true
end

function ADVHC.ToggleEscort(actor, target)
    if not ADVHC.CanUse(actor) then notify(actor, "Not authorized.") return false end
    if not IsValid(target) or not ADVHC.IsRestrained(target) then return false end
    if actor:GetPos():DistToSqr(target:GetPos()) > (ADVHC.Config.Range * 1.5) ^ 2 then
        notify(actor, "Target is too far away.")
        return false
    end

    if ADVHC.Escorts[target] == actor then
        ADVHC.Escorts[target] = nil
        if target:IsNPC() then
            local state = ADVHC.Targets[target]
            stopNPC(target, state)
            -- Keep the NPC restrained, but restore its original locomotion while it waits.
            if state and state.npc then
                state.npc.escortMoveType = target:GetMoveType()
            end
            target:SetMoveType(MOVETYPE_NONE)
            target:SetNPCState(NPC_STATE_SCRIPT)
        end
        notify(actor, "Escort stopped.")
    else
        ADVHC.Escorts[target] = actor
        if target:IsNPC() then
            local state = ADVHC.Targets[target]
            if state and state.npc then
                target:SetMoveType(state.npc.moveType or MOVETYPE_STEP)
                target:SetCollisionGroup(state.npc.collision or COLLISION_GROUP_NPC)
                target:SetNPCState(NPC_STATE_ALERT)
                state.nextGoal = 0
                state.lastGoal = nil
            end
        end
        notify(actor, "Now escorting target.")
    end
    return true
end

hook.Add("SetupMove", "ADVHC_PlayerMovement", function(ply, move)
    if not ADVHC.IsRestrained(ply) then return end
    local escorter = ADVHC.Escorts[ply]
    if IsValid(escorter) then
        local destination = escorter:GetPos() - escorter:GetForward() * 55 - escorter:GetRight() * 22
        local delta = destination - ply:GetPos()
        delta.z = 0
        if delta:Length() > 18 then
            delta:Normalize()
            move:SetVelocity(delta * ADVHC.Config.PlayerEscortSpeed)
        else
            move:SetVelocity(vector_origin)
        end
        move:SetMaxSpeed(ADVHC.Config.PlayerEscortSpeed)
        move:SetMaxClientSpeed(ADVHC.Config.PlayerEscortSpeed)
    else
        move:SetVelocity(vector_origin)
        move:SetMaxSpeed(0)
        move:SetMaxClientSpeed(0)
    end
    move:SetButtons(0)
end)

hook.Add("PlayerSwitchWeapon", "ADVHC_NoSwitch", function(ply)
    if ADVHC.IsRestrained(ply) then return true end
end)
hook.Add("PlayerCanPickupWeapon", "ADVHC_NoPickup", function(ply)
    if ADVHC.IsRestrained(ply) then return false end
end)
hook.Add("PlayerUse", "ADVHC_NoUse", function(ply)
    if ADVHC.IsRestrained(ply) then return false end
end)
hook.Add("CanPlayerEnterVehicle", "ADVHC_NoVehicle", function(ply)
    if ADVHC.IsRestrained(ply) then return false end
end)
hook.Add("PlayerDeath", "ADVHC_Death", function(ply)
    if ADVHC.IsRestrained(ply) then ADVHC.Uncuff(nil, ply, "Restraints removed after death.") end
end)
hook.Add("PlayerDisconnected", "ADVHC_Disconnect", function(ply)
    ADVHC.Targets[ply] = nil
    for entity, escorter in pairs(ADVHC.Escorts) do
        if escorter == ply then
            ADVHC.Escorts[entity] = nil
            if IsValid(entity) and entity:IsNPC() then
                local state = ADVHC.Targets[entity]
                stopNPC(entity, state)
                if state and state.npc then
                    entity:SetMoveType(MOVETYPE_NONE)
                    entity:SetNPCState(NPC_STATE_SCRIPT)
                end
            end
        end
    end
end)
hook.Add("EntityRemoved", "ADVHC_EntityRemoved", function(entity)
    ADVHC.Targets[entity] = nil
    ADVHC.Escorts[entity] = nil
end)

-- NPCs use their native navigator and schedules. No repeated SetPos calls:
-- this preserves normal locomotion and animation sequences.
timer.Create("ADVHC_EscortNPCs", 0.25, 0, function()
    for entity, state in pairs(ADVHC.Targets) do
        if not IsValid(entity) then
            ADVHC.Targets[entity] = nil
            ADVHC.Escorts[entity] = nil
        elseif entity:IsNPC() then
            local escorter = ADVHC.Escorts[entity]
            if not IsValid(escorter) then
                if ADVHC.Escorts[entity] ~= nil then ADVHC.Escorts[entity] = nil end
            elseif CurTime() >= (state.nextGoal or 0) then
                -- Refresh the destination regularly, but only restart the schedule when
                -- the escort has moved enough or the NPC has stalled on its previous path.
                state.nextGoal = CurTime() + math.max(0.35, ADVHC.Config.NPCFollowUpdate)
                local destination = escorter:GetPos()
                    - escorter:GetForward() * ADVHC.Config.NPCFollowDistance
                    - escorter:GetRight() * 12
                local distanceSqr = entity:GetPos():DistToSqr(destination)
                local velocity = entity:GetVelocity():Length2D()
                local goalChanged = not state.lastGoal or state.lastGoal:DistToSqr(destination) > 28 ^ 2
                local stalled = velocity < 8 and distanceSqr > 100 ^ 2

                if distanceSqr > 72 ^ 2 then
                    if goalChanged or stalled then
                        state.lastGoal = destination
                        entity:SetLastPosition(destination)
                        entity:SetSchedule(SCHED_FORCED_GO)
                    end
                else
                    state.lastGoal = nil
                    if velocity > 8 then entity:SetSchedule(SCHED_IDLE_STAND) end
                end
            end
        end
    end
end)
