include("shared.lua")

local metalMaterial = Material("models/shiny")
local TAU = math.pi * 2

-- Draws a compact pair of linked steel cuff rings. This is generated locally,
-- so the addon does not require a separate Workshop model download.
local function drawTorus(origin, angles, majorRadius, tubeRadius, segments, sides, centerOffset)
    local right = angles:Right()
    local up = angles:Up()
    local forward = angles:Forward()
    local center = origin + right * centerOffset

    mesh.Begin(MATERIAL_TRIANGLES, segments * sides * 6)
    for i = 0, segments - 1 do
        local u0 = (i / segments) * TAU
        local u1 = ((i + 1) / segments) * TAU
        for j = 0, sides - 1 do
            local v0 = (j / sides) * TAU
            local v1 = ((j + 1) / sides) * TAU

            local function vertex(u, v)
                local cu, su = math.cos(u), math.sin(u)
                local cv, sv = math.cos(v), math.sin(v)
                local radial = majorRadius + tubeRadius * cv
                local pos = center + right * (radial * cu) + up * (radial * su) + forward * (tubeRadius * sv)
                local normal = right * (cv * cu) + up * (cv * su) + forward * sv
                mesh.Position(pos)
                mesh.Normal(normal)
                mesh.TexCoord(0, i / segments, j / sides)
                mesh.AdvanceVertex()
            end

            vertex(u0, v0)
            vertex(u1, v0)
            vertex(u1, v1)
            vertex(u0, v0)
            vertex(u1, v1)
            vertex(u0, v1)
        end
    end
    mesh.End()
end

local function drawHandcuffs(origin, angles, scale)
    if not origin or not angles then return end
    scale = scale or 1
    local oldBlend = render.GetBlend()
    render.SetMaterial(metalMaterial)
    render.SetColorModulation(0.72, 0.78, 0.86)
    render.SetBlend(1)

    drawTorus(origin, angles, 3.25 * scale, 0.62 * scale, 28, 9, -3.8 * scale)
    drawTorus(origin, angles, 3.25 * scale, 0.62 * scale, 28, 9, 3.8 * scale)
    -- Small connecting link between the two cuffs.
    drawTorus(origin + angles:Up() * 0.1 * scale, angles, 1.0 * scale, 0.28 * scale, 18, 7, 0)

    render.SetColorModulation(1, 1, 1)
    render.SetBlend(oldBlend)
end

function SWEP:PreDrawViewModel()
    -- Hide the placeholder weapon model; the handcuff mesh is drawn instead.
    return true
end

function SWEP:ViewModelDrawn()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    local eyeAngles = owner:EyeAngles()
    local origin = owner:EyePos()
        + eyeAngles:Forward() * 25
        + eyeAngles:Right() * 10
        - eyeAngles:Up() * 12
    local angles = Angle(eyeAngles.p, eyeAngles.y, eyeAngles.r)
    drawHandcuffs(origin, angles, 1.15)
end

function SWEP:DrawWorldModel()
    local owner = self:GetOwner()
    if IsValid(owner) then
        local attachmentID = owner:LookupAttachment("anim_attachment_RH")
        local attachment = attachmentID and attachmentID > 0 and owner:GetAttachment(attachmentID) or nil
        if attachment then
            local angles = attachment.Ang
            local origin = attachment.Pos + angles:Forward() * 2 + angles:Right() * 1.5
            drawHandcuffs(origin, angles, 0.8)
        else
            local angles = owner:EyeAngles()
            drawHandcuffs(owner:GetShootPos() + angles:Forward() * 18, angles, 0.8)
        end
    else
        drawHandcuffs(self:GetPos(), self:GetAngles(), 0.8)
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
