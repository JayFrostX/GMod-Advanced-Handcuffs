SWEP.Base = "weapon_base"
SWEP.PrintName = "Advanced Handcuffs"
SWEP.Author = "JayFrostX"
SWEP.Instructions = "Left click: cuff/release  |  Right click: escort  |  Reload: release"
SWEP.Category = "Law Enforcement"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/w_advanced_handcuffs.mdl"
SWEP.WorldModel = "models/weapons/w_advanced_handcuffs.mdl"
SWEP.HoldType = "normal"
SWEP.DrawAmmo = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

local function getOwnerAndTarget(weapon)
    local owner = weapon:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() or not ADVHC then return end
    if not ADVHC.CanUse(owner) then
        owner:ChatPrint("[Handcuffs] Not authorized.")
        return
    end
    return owner, ADVHC.GetTarget(owner)
end

function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime() + 0.7)
    if CLIENT then return end

    local owner, target = getOwnerAndTarget(self)
    if not IsValid(owner) then return end
    if not IsValid(target) then
        owner:ChatPrint("[Handcuffs] No valid target in range.")
        return
    end

    if ADVHC.IsRestrained(target) then
        ADVHC.Uncuff(owner, target)
    else
        ADVHC.Cuff(owner, target)
    end
end

function SWEP:SecondaryAttack()
    self:SetNextSecondaryFire(CurTime() + 0.5)
    if CLIENT then return end

    local owner, target = getOwnerAndTarget(self)
    if not IsValid(owner) then return end
    if not IsValid(target) or not ADVHC.IsRestrained(target) then
        owner:ChatPrint("[Handcuffs] Aim at a restrained target.")
        return
    end

    ADVHC.ToggleEscort(owner, target)
end

function SWEP:Reload()
    if self:GetNextPrimaryFire() > CurTime() then return end
    self:SetNextPrimaryFire(CurTime() + 1)
    if CLIENT then return end

    local owner, target = getOwnerAndTarget(self)
    if not IsValid(owner) then return end
    if IsValid(target) and ADVHC.IsRestrained(target) then
        ADVHC.Uncuff(owner, target)
    else
        owner:ChatPrint("[Handcuffs] Aim at a restrained target to release.")
    end
end
