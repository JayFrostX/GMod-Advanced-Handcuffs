ADVHC = ADVHC or {}
ADVHC.Config = ADVHC.Config or {
    Range = 110, AllowNPCs = true, AllowPlayers = true, NPCFollowDistance = 85,
    AllowCuffing = function(ply)
        if not IsValid(ply) or not ply:IsPlayer() then return false end
        if DarkRP and ply.isCP and ply:isCP() then return true end
        return ply:IsAdmin()
    end
}
ADVHC.Targets = ADVHC.Targets or setmetatable({}, {__mode = "k"})
ADVHC.Escorts = ADVHC.Escorts or setmetatable({}, {__mode = "k"})

local function validTarget(ent)
    return IsValid(ent) and ((ent:IsPlayer() and ADVHC.Config.AllowPlayers) or (ent:IsNPC() and ADVHC.Config.AllowNPCs))
end
local function notify(ply, msg)
    if IsValid(ply) and ply:IsPlayer() then ply:ChatPrint("[Handcuffs] " .. msg) end
end
function ADVHC.IsRestrained(ent) return IsValid(ent) and ADVHC.Targets[ent] ~= nil end
local function snapshotNPC(ent)
    return {moveType=ent:GetMoveType(), npcState=ent:GetNPCState(), collision=ent:GetCollisionGroup()}
end
function ADVHC.GetTarget(ply)
    if not IsValid(ply) then return end
    local tr=ply:GetEyeTrace()
    if not tr or not validTarget(tr.Entity) then return end
    if ply:GetPos():DistToSqr(tr.Entity:GetPos()) > ADVHC.Config.Range^2 then return end
    return tr.Entity
end
function ADVHC.Cuff(actor, target)
    if not IsValid(actor) or not actor:IsPlayer() or not validTarget(target) or actor==target or ADVHC.IsRestrained(target) then return false end
    if actor:GetPos():DistToSqr(target:GetPos()) > ADVHC.Config.Range^2 then notify(actor,"Target is too far away.") return false end
    if target:IsPlayer() and (not target:Alive() or target:InVehicle()) then return false end
    if target:IsNPC() and target:Health()<=0 then return false end
    local state={by=actor, kind=target:IsPlayer() and "player" or "npc", time=CurTime()}
    if target:IsPlayer() then
        state.weapons={}
        for _,w in ipairs(target:GetWeapons()) do if IsValid(w) then state.weapons[#state.weapons+1]=w:GetClass() end end
        target:StripWeapons()
        target:SetNWBool("advhc_restrained",true)
    else
        state.npc=snapshotNPC(target)
        target:SetNPCState(NPC_STATE_SCRIPT)
        target:SetSchedule(SCHED_IDLE_STAND)
        target:SetMoveType(MOVETYPE_NONE)
        target:SetCollisionGroup(COLLISION_GROUP_WEAPON)
        target:SetNWBool("advhc_restrained",true)
    end
    ADVHC.Targets[target]=state
    notify(actor,"Target restrained.")
    if target:IsPlayer() then notify(target,"You have been handcuffed.") end
    hook.Run("ADVHC_OnCuffed",actor,target)
    return true
end
function ADVHC.Uncuff(actor,target,reason)
    if not IsValid(target) or not ADVHC.IsRestrained(target) then return false end
    local state=ADVHC.Targets[target]
    ADVHC.Targets[target]=nil
    ADVHC.Escorts[target]=nil
    target:SetNWBool("advhc_restrained",false)
    if target:IsNPC() and state.npc then
        target:SetMoveType(state.npc.moveType or MOVETYPE_STEP)
        target:SetNPCState(state.npc.npcState or NPC_STATE_IDLE)
        target:SetCollisionGroup(state.npc.collision or COLLISION_GROUP_NPC)
        target:SetSchedule(SCHED_IDLE_STAND)
    elseif target:IsPlayer() and target:Alive() then
        for _,class in ipairs(state.weapons or {}) do if weapons.GetStored(class) then target:Give(class) end end
    end
    notify(actor,"Target released.")
    if target:IsPlayer() then notify(target,reason or "You have been released.") end
    hook.Run("ADVHC_OnUncuffed",actor,target,reason)
    return true
end
function ADVHC.ToggleEscort(actor,target)
    if not IsValid(actor) or not IsValid(target) or not ADVHC.IsRestrained(target) then return false end
    if actor:GetPos():DistToSqr(target:GetPos()) > (ADVHC.Config.Range*1.5)^2 then return false end
    if ADVHC.Escorts[target]==actor then ADVHC.Escorts[target]=nil notify(actor,"Escort stopped.")
    else ADVHC.Escorts[target]=actor notify(actor,"Now escorting target.") end
    return true
end

hook.Add("SetupMove","ADVHC_PlayerMovement",function(ply,mv)
    if not ADVHC.IsRestrained(ply) then return end
    local escorter=ADVHC.Escorts[ply]
    if IsValid(escorter) then
        local dest=escorter:GetPos()-escorter:GetForward()*55-escorter:GetRight()*22
        local delta=dest-ply:GetPos() delta.z=0
        if delta:Length()>18 then delta:Normalize() mv:SetVelocity(delta*115) else mv:SetVelocity(vector_origin) end
        mv:SetMaxSpeed(115)
        mv:SetMaxClientSpeed(115)
    else
        mv:SetVelocity(vector_origin)
        mv:SetMaxSpeed(0)
        mv:SetMaxClientSpeed(0)
    end
    mv:SetButtons(0)
end)
hook.Add("PlayerSwitchWeapon","ADVHC_NoSwitch",function(p) if ADVHC.IsRestrained(p) then return true end end)
hook.Add("PlayerCanPickupWeapon","ADVHC_NoPickup",function(p) if ADVHC.IsRestrained(p) then return false end end)
hook.Add("PlayerUse","ADVHC_NoUse",function(p) if ADVHC.IsRestrained(p) then return false end end)
hook.Add("CanPlayerEnterVehicle","ADVHC_NoVehicle",function(p) if ADVHC.IsRestrained(p) then return false end end)
hook.Add("PlayerDeath","ADVHC_Death",function(p) if ADVHC.IsRestrained(p) then ADVHC.Uncuff(nil,p,"Restraints removed after death.") end end)
hook.Add("PlayerDisconnected","ADVHC_Disconnect",function(p)
    ADVHC.Targets[p]=nil
    for ent,escorter in pairs(ADVHC.Escorts) do if escorter==p then ADVHC.Escorts[ent]=nil end end
end)
hook.Add("EntityRemoved","ADVHC_EntityRemoved",function(e) ADVHC.Targets[e]=nil ADVHC.Escorts[e]=nil end)

timer.Create("ADVHC_EscortNPCs",0.15,0,function()
    for ent in pairs(ADVHC.Targets) do
        if not IsValid(ent) then ADVHC.Targets[ent]=nil ADVHC.Escorts[ent]=nil
        elseif ent:IsNPC() then
            local escorter=ADVHC.Escorts[ent]
            if IsValid(escorter) then
                local dest=escorter:GetPos()-escorter:GetForward()*ADVHC.Config.NPCFollowDistance
                local tr=util.TraceHull({start=ent:GetPos(),endpos=dest,mins=ent:OBBMins(),maxs=ent:OBBMaxs(),filter={ent,escorter},mask=MASK_NPCSOLID})
                if not tr.Hit then ent:SetPos(dest) end
                ent:SetAngles(Angle(0,escorter:EyeAngles().y,0))
            end
        end
    end
end)
