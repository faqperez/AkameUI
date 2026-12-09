-------------------------------------------------------------------------------
-- AkameUI_GroupFrames.lua
-- EllesmereUI-styled Party (PartyMemberFrame1..4) and Raid Pullout frames
-- for WoW 3.3.5a (Interface 30300).
-- Uses statusbar_gradient.tga, class colors, 1px obsidian border, and thin mana bar.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local GF = {}
local hooked = false
local partyBars = {}

-------------------------------------------------------------------------------
-- Helpers
-------------------------------------------------------------------------------
local function HideRegion(reg)
    if not reg then return end
    if reg.SetAlpha then reg:SetAlpha(0) end
    if reg.Hide then reg:Hide() end
end

local function ApplyGradientTexture(bar)
    if not bar or not bar.SetStatusBarTexture then return end
    bar:SetStatusBarTexture(AkameUI.Media.STATUSBAR_GRADIENT)
    local tex = bar:GetStatusBarTexture()
    if tex then
        tex:SetHorizTile(false)
        tex:SetVertTile(false)
    end
end

local function UpdatePartyHealthColor(bar, unit)
    if not bar or not unit or not UnitExists(unit) then return end
    if not AkameUI.db or not AkameUI.db.groupframes.enabled then return end

    if AkameUI.db.groupframes.classColorHealth then
        local r, g, b = AkameUI:GetUnitColor(unit)
        bar:SetStatusBarColor(r, g, b)
    else
        bar:SetStatusBarColor(0.18, 0.72, 0.34)
    end
end

local function UpdatePartyPowerColor(bar, unit)
    if not bar or not unit or not UnitExists(unit) then return end
    local powerType, powerToken = UnitPowerType(unit)
    local info = PowerBarColor[powerToken] or PowerBarColor[powerType]
    if info then
        bar:SetStatusBarColor(info.r, info.g, info.b)
    else
        bar:SetStatusBarColor(0.15, 0.45, 0.90)
    end
end

local function UpdatePartyText(unit, card)
    if not card or not unit then return end
    if not UnitExists(unit) then
        if card._nameText then card._nameText:SetText("") end
        if card._hpText then card._hpText:SetText("") end
        return
    end

    if card._nameText then
        card._nameText:SetText(UnitName(unit) or "")
    end

    if card._hpText then
        if not UnitIsConnected(unit) then
            card._hpText:SetText("|cff888888DC|r")
        elseif UnitIsDeadOrGhost(unit) then
            card._hpText:SetText("|cffdc2626Muerto|r")
        else
            local cur = UnitHealth(unit) or 0
            local max = UnitHealthMax(unit) or 1
            if max <= 0 then max = 1 end
            local pct = math.floor((cur / max) * 100 + 0.5)
            if AkameUI.db and AkameUI.db.groupframes.showPercent then
                card._hpText:SetText(pct .. "%")
            else
                card._hpText:SetText(AkameUI:FormatNumber(cur))
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Style PartyMemberFrame1..4
-------------------------------------------------------------------------------
local function StylePartyFrame(index)
    local frame     = _G["PartyMemberFrame" .. index]
    local healthBar = _G["PartyMemberFrame" .. index .. "HealthBar"]
    local manaBar   = _G["PartyMemberFrame" .. index .. "ManaBar"]
    local nameText  = _G["PartyMemberFrame" .. index .. "Name"]
    local unit      = "party" .. index

    if not frame or not healthBar then return end
    local db = AkameUI.db.groupframes
    if not db.enabled then return end

    ApplyGradientTexture(healthBar)
    if manaBar then
        ApplyGradientTexture(manaBar)
    end

    if db.hideBlizzardArt then
        local blizzArt = {
            _G["PartyMemberFrame" .. index .. "Texture"],
            _G["PartyMemberFrame" .. index .. "Background"],
            _G["PartyMemberFrame" .. index .. "Portrait"],
            _G["PartyMemberFrame" .. index .. "Flash"],
            _G["PartyMemberFrame" .. index .. "VehicleTexture"],
        }
        for _, reg in ipairs(blizzArt) do
            HideRegion(reg)
        end
    end

    -- Create flat 1px dark obsidian card
    if not frame._akameCard then
        local card = CreateFrame("Frame", nil, frame)
        card:SetFrameLevel(math.max(1, frame:GetFrameLevel() - 1))
        AkameUI:CreateBackdrop(card, AkameUI.Colors.bg, AkameUI.Colors.borderDark, 1)

        local hpBg = AkameUI:CreateSolidTexture(healthBar, "BACKGROUND",
            AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.94)
        hpBg:SetAllPoints(healthBar)
        card._hpBg = hpBg

        local textLayer = CreateFrame("Frame", nil, healthBar)
        textLayer:SetAllPoints(healthBar)
        textLayer:SetFrameLevel(healthBar:GetFrameLevel() + 2)

        local hpFS = textLayer:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(hpFS, 10, "OUTLINE", false)
        hpFS:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
        hpFS:SetPoint("RIGHT", textLayer, "RIGHT", -5, 0)
        hpFS:SetJustifyH("RIGHT")
        card._hpText = hpFS

        local nameFS = textLayer:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(nameFS, 10, "OUTLINE", true)
        nameFS:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
        nameFS:SetPoint("LEFT", textLayer, "LEFT", 5, 0)
        nameFS:SetPoint("RIGHT", hpFS, "LEFT", -4, 0)
        nameFS:SetJustifyH("LEFT")
        card._nameText = nameFS

        frame._akameCard = card
    end

    local card = frame._akameCard

    if db.hideBlizzardArt and not InCombatLockdown() then
        local w = 136
        local hpH = 20
        local mpH = 4
        local totalH = hpH + mpH + 3

        card:ClearAllPoints()
        card:SetPoint("LEFT", frame, "LEFT", 8, 2)
        card:SetWidth(w + 2)
        card:SetHeight(totalH)

        healthBar:ClearAllPoints()
        healthBar:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
        healthBar:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -1)
        healthBar:SetHeight(hpH)

        if manaBar then
            manaBar:ClearAllPoints()
            manaBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 0, -1)
            manaBar:SetPoint("TOPRIGHT", healthBar, "BOTTOMRIGHT", 0, -1)
            manaBar:SetHeight(mpH)

            if not manaBar._akameBg then
                local mpBg = AkameUI:CreateSolidTexture(manaBar, "BACKGROUND", 0.03, 0.03, 0.05, 0.95)
                mpBg:SetAllPoints(manaBar)
                manaBar._akameBg = mpBg
            end
        end

        if nameText then
            nameText:SetAlpha(0)
        end
        card._nameText:Show()
    elseif not InCombatLockdown() then
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", healthBar, "TOPLEFT", -1, 1)
        if manaBar then
            card:SetPoint("BOTTOMRIGHT", manaBar, "BOTTOMRIGHT", 1, -1)
        else
            card:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", 1, -1)
        end
        if nameText then
            nameText:SetAlpha(1)
            AkameUI:SetFont(nameText, 10, "OUTLINE", true)
        end
        card._nameText:Hide()
    end

    UpdatePartyHealthColor(healthBar, unit)
    if manaBar then
        UpdatePartyPowerColor(manaBar, unit)
    end
    UpdatePartyText(unit, card)

    partyBars[unit] = {
        frame = frame,
        healthBar = healthBar,
        manaBar = manaBar,
        card = card,
    }
end

-------------------------------------------------------------------------------
-- Style Blizzard 3.3.5a Raid Pullout frames (if opened)
-------------------------------------------------------------------------------
local function StyleRaidPullouts()
    if not AkameUI.db or not AkameUI.db.groupframes.enabled then return end
    local numPullouts = NUM_RAID_PULLOUT_FRAMES or 0
    for i = 1, numPullouts do
        local pullout = _G["RaidPullout" .. i]
        if pullout and pullout.numPulloutButtons then
            for j = 1, pullout.numPulloutButtons do
                local btn = _G["RaidPullout" .. i .. "Button" .. j]
                if btn then
                    local hp = _G[btn:GetName() .. "HealthBar"]
                    local mp = _G[btn:GetName() .. "ManaBar"]
                    local nm = _G[btn:GetName() .. "Name"]
                    if hp then
                        ApplyGradientTexture(hp)
                        AkameUI:CreatePixelBorder(hp, AkameUI.Colors.borderDark, 1, 1)
                        if btn.unit and AkameUI.db.groupframes.classColorHealth then
                            local r, g, b = AkameUI:GetUnitColor(btn.unit)
                            hp:SetStatusBarColor(r, g, b)
                        end
                    end
                    if mp then
                        ApplyGradientTexture(mp)
                        if not InCombatLockdown() then
                            mp:SetHeight(4)
                        end
                    end
                    if nm then
                        AkameUI:SetFont(nm, 9, "OUTLINE", true)
                    end
                end
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function GF:Apply()
    if not AkameUI.db or not AkameUI.db.groupframes.enabled then return end
    for i = 1, 4 do
        StylePartyFrame(i)
    end
    StyleRaidPullouts()
end

function GF:Init()
    self:Apply()

    if not hooked then
        hooked = true

        hooksecurefunc("UnitFrameHealthBar_Update", function(statusbar, unit)
            if not statusbar or not unit then return end
            local info = partyBars[unit]
            if info and statusbar == info.healthBar then
                UpdatePartyHealthColor(statusbar, unit)
                UpdatePartyText(unit, info.card)
            end
        end)

        if RaidPullout_Update then
            hooksecurefunc("RaidPullout_Update", function()
                StyleRaidPullouts()
            end)
        end

        local ev = CreateFrame("Frame")
        ev:RegisterEvent("PARTY_MEMBERS_CHANGED")
        ev:RegisterEvent("RAID_ROSTER_UPDATE")
        ev:RegisterEvent("UNIT_HEALTH")
        ev:RegisterEvent("UNIT_MAXHEALTH")
        ev:RegisterEvent("UNIT_DISPLAYPOWER")
        ev:RegisterEvent("UNIT_NAME_UPDATE")

        ev:SetScript("OnEvent", function(_, event, unit)
            if not AkameUI.db or not AkameUI.db.groupframes.enabled then return end
            if event == "PARTY_MEMBERS_CHANGED" then
                for i = 1, 4 do
                    StylePartyFrame(i)
                end
            elseif event == "RAID_ROSTER_UPDATE" then
                StyleRaidPullouts()
            elseif unit and partyBars[unit] then
                local info = partyBars[unit]
                UpdatePartyHealthColor(info.healthBar, unit)
                if info.manaBar then
                    UpdatePartyPowerColor(info.manaBar, unit)
                end
                UpdatePartyText(unit, info.card)
            end
        end)
    end
end

AkameUI:RegisterModule("GroupFrames", GF)
