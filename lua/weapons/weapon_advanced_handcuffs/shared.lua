SWEP.Base="weapon_base"
SWEP.PrintName="Advanced Handcuffs"
SWEP.Author="JayFrostX"
SWEP.Instructions="Left click: cuff/release  |  Right click: escort  |  Reload: release"
SWEP.Category="Law Enforcement"
SWEP.Spawnable=true
SWEP.AdminOnly=false
SWEP.UseHands=true
SWEP.ViewModel="models/weapons/c_slam.mdl"
SWEP.WorldModel="models/props_c17/TrapPropeller_Engine.mdl"
SWEP.HoldType="normal"
SWEP.DrawAmmo=false
SWEP.Primary.ClipSize=-1 SWEP.Primary.DefaultClip=-1 SWEP.Primary.Automatic=false SWEP.Primary.Ammo="none"
SWEP.Secondary.ClipSize=-1 SWEP.Secondary.DefaultClip=-1 SWEP.Secondary.Automatic=false SWEP.Secondary.Ammo="none"
function SWEP:Initialize() self:SetHoldType(self.HoldType) end
function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime()+0.7)
    if CLIENT then return end
    local owner=self:GetOwner()
    if not IsValid(owner) or not ADVHC then return end
    if ADVHC.Config.AllowCuffing and not ADVHC.Config.AllowCuffing(owner) then owner:ChatPrint("[Handcuffs] Not authorized.") return end
    local target=ADVHC.GetTarget(owner)
    if not IsValid(target) then owner:ChatPrint("[Handcuffs] No valid target in range.") return end
    if ADVHC.IsRestrained(target) then ADVHC.Uncuff(owner,target) else ADVHC.Cuff(owner,target) end
end
function SWEP:SecondaryAttack()
    self:SetNextSecondaryFire(CurTime()+0.5)
    if CLIENT then return end
    local owner=self:GetOwner()
    if not IsValid(owner) or not ADVHC then return end
    local target=ADVHC.GetTarget(owner)
    if not IsValid(target) or not ADVHC.IsRestrained(target) then owner:ChatPrint("[Handcuffs] Aim at a restrained target.") return end
    ADVHC.ToggleEscort(owner,target)
end
function SWEP:Reload()
    if self:GetNextPrimaryFire()>CurTime() then return end
    self:SetNextPrimaryFire(CurTime()+1)
    if CLIENT then return end
    local owner=self:GetOwner()
    if not IsValid(owner) or not ADVHC then return end
    local target=ADVHC.GetTarget(owner)
    if IsValid(target) and ADVHC.IsRestrained(target) then ADVHC.Uncuff(owner,target)
    else owner:ChatPrint("[Handcuffs] Aim at a restrained target to release.") end
end
