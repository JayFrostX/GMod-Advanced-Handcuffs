include("shared.lua")
function SWEP:DrawHUD()
    local p=LocalPlayer()
    if not IsValid(p) then return end
    local tr=p:GetEyeTrace()
    local e=tr.Entity
    if not IsValid(e) or not (e:IsPlayer() or e:IsNPC()) then return end
    local cuffed=e:GetNWBool("advhc_restrained",false)
    draw.SimpleTextOutlined(cuffed and "RESTRAINED" or "HANDCUFF","DermaDefaultBold",ScrW()/2,ScrH()/2+24,
        cuffed and Color(90,210,130) or Color(235,190,80),TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP,1,Color(0,0,0,220))
end
