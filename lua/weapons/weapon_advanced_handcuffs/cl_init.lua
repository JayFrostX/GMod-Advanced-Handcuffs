include("shared.lua")

local handcuffModelPath = "models/weapons/w_advanced_handcuffs.mdl"

local function getHandcuffModel(weapon)
    if not IsValid(weapon.HandcuffClientModel) then
        weapon.HandcuffClientModel = ClientsideModel(handcuffModelPath, RENDERGROUP_VIEWMODEL)
        if IsValid(weapon.HandcuffClientModel) then
            weapon.HandcuffClientModel:SetNoDraw(true)
        end
    end
    return weapon.HandcuffClientModel
end

function SWEP:PreDrawViewModel()
    -- The compiled handcuff prop is drawn separately in the first-person view.
    return true
end

function SWEP:ViewModelDrawn()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    local model = getHandcuffModel(self)
    if not IsValid(model) then return end

    local eyeAngles = owner:EyeAngles()
    local origin = owner:EyePos()
        + eyeAngles:Forward() * 25
        + eyeAngles:Right() * 10
        - eyeAngles:Up() * 12

    model:SetRenderOrigin(origin)
    model:SetRenderAngles(Angle(eyeAngles.p, eyeAngles.y, eyeAngles.r))
    model:SetModelScale(1, 0)
    model:DrawModel()
end

function SWEP:OnRemove()
    if IsValid(self.HandcuffClientModel) then
        self.HandcuffClientModel:Remove()
    end
end

function SWEP:DrawHUD()
    local player = LocalPlayer()
    if not IsValid(player) then return end
    local trace = player:GetEyeTrace()
    local entity = trace.Entity
    if not IsValid(entity) or not (entity:IsPlayer() or entity:IsNPC()) then return end

    local restrained = entity:GetNWBool("advhc_restrained", false)
    draw.SimpleTextOutlined(
        restrained and "RESTRAINED" or "HANDCUFF",
        "DermaDefaultBold",
        ScrW() / 2,
        ScrH() / 2 + 24,
        restrained and Color(90, 210, 130) or Color(235, 190, 80),
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_TOP,
        1,
        Color(0, 0, 0, 220)
    )
end
