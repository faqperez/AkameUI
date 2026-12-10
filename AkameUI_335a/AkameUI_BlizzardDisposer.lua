-------------------------------------------------------------------------------
-- AkameUI_BlizzardDisposer.lua (v3.0.0 - WotLK 3.3.5a)
-- Oculta por completo los marcos viejos de Blizzard (circulos, dragones y
-- brillos rojos de combate) moviendolos a un contenedor oculto seguro.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local BD = {}

local UIHider = CreateFrame("Frame", "AkameUI_UIHider", UIParent)
UIHider:Hide()
AkameUI.UIHider = UIHider

local function KillSubRegions(names)
    for i = 1, #names do
        local reg = _G[names[i]]
        if reg then
            if reg.SetAlpha then reg:SetAlpha(0) end
            if reg.Hide then reg:Hide() end
            if not reg._akameKilled and reg.Show then
                reg._akameKilled = true
                hooksecurefunc(reg, "Show", function(self)
                    if self.SetAlpha then self:SetAlpha(0) end
                    self:Hide()
                end)
            end
        end
    end
end

function AkameUI:KillBlizzardFrame(frame, keepVehicleEvents)
    if not frame then return end
    self.CombatQueue:Defer("kill_" .. tostring(frame:GetName() or frame), function()
        frame:UnregisterAllEvents()
        if keepVehicleEvents then
            frame:RegisterEvent("UNIT_ENTERING_VEHICLE")
            frame:RegisterEvent("UNIT_ENTERED_VEHICLE")
            frame:RegisterEvent("UNIT_EXITING_VEHICLE")
            frame:RegisterEvent("UNIT_EXITED_VEHICLE")
        end
        frame:Hide()
        frame:SetParent(UIHider)
    end)
end

function BD:Apply()
    local db = AkameUI.db
    if not db then return end

    if db.unitframes and db.unitframes.enabled then
        KillSubRegions({
            "PlayerStatusTexture", "PlayerStatusGlow", "PlayerAttackGlow",
            "PlayerAttackBackground", "PlayerRestGlow", "PlayerFrameFlash",
            "TargetFrameFlash", "FocusFrameFlash",
        })

        AkameUI:KillBlizzardFrame(PlayerFrame, true)
        AkameUI:KillBlizzardFrame(RuneFrame, false)
        AkameUI:KillBlizzardFrame(ComboFrame, false)
        AkameUI:KillBlizzardFrame(TargetFrame, false)
        AkameUI:KillBlizzardFrame(TargetFrameToT, false)
        AkameUI:KillBlizzardFrame(FocusFrame, false)
        AkameUI:KillBlizzardFrame(FocusFrameToT, false)
        AkameUI:KillBlizzardFrame(PetFrame, false)

        for i = 1, 4 do
            local bf = _G["Boss" .. i .. "TargetFrame"]
            if bf then AkameUI:KillBlizzardFrame(bf, false) end
        end

        if db.unitframes.castbarPlayer then
            AkameUI:KillBlizzardFrame(CastingBarFrame, false)
            AkameUI:KillBlizzardFrame(PetCastingBarFrame, false)
        end
    end

    if db.groupframes and db.groupframes.enabled and db.groupframes.partyEnabled then
        for i = 1, 4 do
            local pf = _G["PartyMemberFrame" .. i]
            if pf then AkameUI:KillBlizzardFrame(pf, false) end
            local ppet = _G["PartyMemberFrame" .. i .. "PetFrame"]
            if ppet then AkameUI:KillBlizzardFrame(ppet, false) end
        end
        if PartyMemberBackground then
            AkameUI:KillBlizzardFrame(PartyMemberBackground, false)
        end
    end
end

function BD:Init()
    self:Apply()
end

AkameUI:RegisterModule("BlizzardDisposer", BD)
