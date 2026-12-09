-------------------------------------------------------------------------------
-- AkameUI_UnitFrames.lua
-- Modern flat EllesmereUI-inspired styling for Player, Target, Focus, Pet
-- and Target-of-Target unit frames in WoW 3.3.5a (Interface 30300).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local UF = {}
local hooked = false
local styledFrames = {}

-------------------------------------------------------------------------------
-- Helper: Safe hide of Blizzard classic frame textures
-------------------------------------------------------------------------------
local function HideRegion(region)
    if not region then return end
    if region.SetAlpha then region:SetAlpha(0) end
    if region.Hide then region:Hide() end
    if not region._akameHideHooked and region.Show then
        region._akameHideHooked = true
        hooksecurefunc(region, "Show", function(self)
            if AkameUI.db and AkameUI.db.unitframes and AkameUI.db.unitframes.enabled and AkameUI.db.unitframes.hideBlizzardArt then
                if self.SetAlpha then self:SetAlpha(0) end
                self:Hide()
            end
        end)
    end
end

local function ApplyBarTexture(bar)
    if not bar or not bar.SetStatusBarTexture then return end
    local texPath = AkameUI:GetStatusBarTexture()
    bar:SetStatusBarTexture(texPath)
    local tex = bar:GetStatusBarTexture()
    if tex then
        tex:SetHorizTile(false)
        tex:SetVertTile(false)
    end
end

local function UpdateHealthColor(bar, unit)
    if not bar or not unit or not UnitExists(unit) then return end
    if not AkameUI.db or not AkameUI.db.unitframes.enabled then return end

    if AkameUI.db.unitframes.classColorHealth then
        local r, g, b = AkameUI:GetUnitColor(unit)
        bar:SetStatusBarColor(r, g, b)
    else
        bar:SetStatusBarColor(0.18, 0.72, 0.34)
    end
end

local function UpdateHealthText(unit, textFS)
    if not textFS or not unit then return end
    if not UnitExists(unit) then
        textFS:SetText("")
        return
    end

    if not UnitIsConnected(unit) then
        textFS:SetText("|cff888888Desconectado|r")
        return
    end

    if UnitIsDeadOrGhost(unit) then
        textFS:SetText("|cffdc2626Muerto|r")
        return
    end

    local cur = UnitHealth(unit) or 0
    local max = UnitHealthMax(unit) or 1
    if max <= 0 then max = 1 end
    local pct = math.floor((cur / max) * 100 + 0.5)

    if AkameUI.db and AkameUI.db.unitframes.showPercent then
        textFS:SetText(AkameUI:FormatNumber(cur) .. " |cff9ca3af| " .. pct .. "%|r")
    else
        textFS:SetText(AkameUI:FormatNumber(cur))
    end
end

local function UpdatePowerColor(bar, unit)
    if not bar or not unit or not UnitExists(unit) then return end
    local powerType, powerToken = UnitPowerType(unit)
    local info = PowerBarColor[powerToken] or PowerBarColor[powerType]
    if info then
        bar:SetStatusBarColor(info.r, info.g, info.b)
    else
        bar:SetStatusBarColor(0.15, 0.45, 0.90)
    end
end

-------------------------------------------------------------------------------
-- Core flat card builder for a Blizzard unit frame
-------------------------------------------------------------------------------
local function StyleUnitFrame(cfg)
    local frame     = cfg.frame
    local healthBar = cfg.healthBar
    local manaBar   = cfg.manaBar
    local nameText  = cfg.nameText
    local unit      = cfg.unit

    if not frame or not healthBar then return end
    local db = AkameUI.db.unitframes
    if not db.enabled then return end

    -- Apply fork statusbar texture
    ApplyBarTexture(healthBar)
    if manaBar then
        ApplyBarTexture(manaBar)
    end

    -- Hide default Blizzard statusbar text so our clean overlay doesn't collide
    if cfg.defaultTexts then
        for _, fs in ipairs(cfg.defaultTexts) do
            if fs then
                fs:SetAlpha(0)
            end
        end
    end

    -- Hide heavy Blizzard portraits & ornate borders if enabled
    if db.hideBlizzardArt and cfg.blizzArt then
        for _, reg in ipairs(cfg.blizzArt) do
            HideRegion(reg)
        end
    end

    -- Create flat obsidian backdrop card behind health + power bars
    if not frame._akameCard then
        local card = CreateFrame("Frame", nil, frame)
        card:SetFrameLevel(math.max(1, frame:GetFrameLevel() - 1))
        AkameUI:CreateBackdrop(card, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

        -- Subtle top accent bar (1px Akame Crimson for player, muted for others)
        local accent = AkameUI:CreateSolidTexture(card, "OVERLAY",
            AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3],
            unit == "player" and 0.90 or 0.45)
        accent:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
        accent:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -1)
        accent:SetHeight(1)
        card._accent = accent

        -- Dark track behind health bar
        local hpBg = AkameUI:CreateSolidTexture(healthBar, "BACKGROUND",
            AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.92)
        hpBg:SetAllPoints(healthBar)
        card._hpBg = hpBg

        -- Clean HP / Percentage overlay text
        local textLayer = CreateFrame("Frame", nil, healthBar)
        textLayer:SetAllPoints(healthBar)
        textLayer:SetFrameLevel(healthBar:GetFrameLevel() + 2)

        local hpText = textLayer:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(hpText, cfg.hpFontSize or 11, "OUTLINE", false)
        hpText:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
        hpText:SetPoint("RIGHT", textLayer, "RIGHT", -6, 0)
        hpText:SetJustifyH("RIGHT")
        card._hpText = hpText

        -- Clean Name text on left side of health bar (when Blizzard art is hidden)
        local customName = textLayer:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(customName, cfg.nameFontSize or 11, "OUTLINE", true)
        customName:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
        customName:SetPoint("LEFT", textLayer, "LEFT", 6, 0)
        customName:SetPoint("RIGHT", hpText, "LEFT", -6, 0)
        customName:SetJustifyH("LEFT")
        card._nameText = customName

        frame._akameCard = card
    end

    local card = frame._akameCard

    -- Reposition bars into a crisp flat rectangular layout (only outside combat)
    if db.hideBlizzardArt and not InCombatLockdown() then
        local w = cfg.width or 190
        local hpH = cfg.hpHeight or 26
        local mpH = cfg.mpHeight or 6
        local totalH = hpH + (manaBar and (mpH + 1) or 0) + 2

        card:ClearAllPoints()
        card:SetPoint("CENTER", frame, "CENTER", cfg.offsetX or 0, cfg.offsetY or 0)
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
        -- Keep Blizzard geometry but still wrap the bars cleanly
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", healthBar, "TOPLEFT", -1, 1)
        if manaBar then
            card:SetPoint("BOTTOMRIGHT", manaBar, "BOTTOMRIGHT", 1, -1)
        else
            card:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", 1, -1)
        end
        if nameText then
            nameText:SetAlpha(1)
            AkameUI:SetFont(nameText, 11, "OUTLINE", true)
        end
        card._nameText:Hide()
    end

    -- Refresh texts & colors
    UpdateHealthColor(healthBar, unit)
    UpdateHealthText(unit, card._hpText)
    if manaBar then
        UpdatePowerColor(manaBar, unit)
    end
    if UnitExists(unit) then
        local lvl = UnitLevel(unit)
        local lvlStr = (lvl and lvl > 0) and (tostring(lvl) .. " ") or (lvl == -1 and "?? " or "")
        card._nameText:SetText("|cff9ca3af" .. lvlStr .. "|r" .. (UnitName(unit) or ""))
    else
        card._nameText:SetText("")
    end

    styledFrames[unit] = cfg
end

-------------------------------------------------------------------------------
-- Frame Definitions for WoW 3.3.5a
-------------------------------------------------------------------------------
local function GetUnitConfigs()
    return {
        {
            unit = "player",
            frame = PlayerFrame,
            healthBar = PlayerFrameHealthBar,
            manaBar = PlayerFrameManaBar,
            nameText = PlayerName,
            width = 200,
            hpHeight = 28,
            mpHeight = 6,
            hpFontSize = 11,
            nameFontSize = 11,
            offsetX = 12,
            offsetY = 2,
            defaultTexts = { PlayerFrameHealthBarText, PlayerFrameManaBarText },
            blizzArt = {
                PlayerFrameTexture,
                PlayerFrameBackground,
                PlayerFrameVehicleTexture,
                PlayerPortrait,
                PlayerFrameFlash,
                PlayerStatusTexture,
                PlayerStatusGlow,
                PlayerRestGlow,
                PlayerRestIcon,
                PlayerAttackIcon,
                PlayerAttackGlow,
                PlayerAttackBackground,
                PlayerFrameGroupIndicator,
                PlayerLevelText,
            },
        },
        {
            unit = "target",
            frame = TargetFrame,
            healthBar = TargetFrameHealthBar,
            manaBar = TargetFrameManaBar,
            nameText = TargetFrameTextureFrameName,
            width = 200,
            hpHeight = 28,
            mpHeight = 6,
            hpFontSize = 11,
            nameFontSize = 11,
            offsetX = -12,
            offsetY = 2,
            defaultTexts = { TargetFrameTextureFrameHealthBarText, TargetFrameTextureFrameManaBarText },
            blizzArt = {
                TargetFrameTextureFrameTexture,
                TargetFrameBackground,
                TargetFrameNameBackground,
                TargetFramePortrait,
                TargetFrameFlash,
                TargetFrameNumericalThreat,
                TargetFrameTextureFrameLevelText,
                TargetFrameTextureFrameHighLevelTexture,
            },
        },
        {
            unit = "focus",
            frame = FocusFrame,
            healthBar = FocusFrameHealthBar,
            manaBar = FocusFrameManaBar,
            nameText = FocusFrameTextureFrameName,
            width = 165,
            hpHeight = 22,
            mpHeight = 5,
            hpFontSize = 10,
            nameFontSize = 10,
            offsetX = -8,
            offsetY = 0,
            defaultTexts = { FocusFrameTextureFrameHealthBarText, FocusFrameTextureFrameManaBarText },
            blizzArt = {
                FocusFrameTextureFrameTexture,
                FocusFrameBackground,
                FocusFrameNameBackground,
                FocusFramePortrait,
                FocusFrameFlash,
                FocusFrameNumericalThreat,
                FocusFrameTextureFrameLevelText,
                FocusFrameTextureFrameHighLevelTexture,
            },
        },
        {
            unit = "pet",
            frame = PetFrame,
            healthBar = PetFrameHealthBar,
            manaBar = PetFrameManaBar,
            nameText = PetName,
            width = 125,
            hpHeight = 16,
            mpHeight = 4,
            hpFontSize = 9,
            nameFontSize = 9,
            offsetX = 6,
            offsetY = 0,
            defaultTexts = { PetFrameHealthBarText, PetFrameManaBarText },
            blizzArt = {
                PetFrameTexture,
                PetPortrait,
                PetAttackModeTexture,
            },
        },
        {
            unit = "targettarget",
            frame = TargetFrameToT,
            healthBar = TargetFrameToTHealthBar,
            manaBar = TargetFrameToTManaBar,
            nameText = TargetFrameToTTextureFrameName,
            width = 110,
            hpHeight = 15,
            mpHeight = 3,
            hpFontSize = 9,
            nameFontSize = 9,
            offsetX = 0,
            offsetY = 0,
            blizzArt = {
                TargetFrameToTTextureFrameTexture,
                TargetFrameToTBackground,
                TargetFrameToTPortrait,
            },
        },
    }
end

-------------------------------------------------------------------------------
-- Refresh helper for a single unit
-------------------------------------------------------------------------------
local function RefreshUnit(unit)
    local cfg = styledFrames[unit]
    if not cfg or not cfg.frame or not cfg.frame._akameCard then return end
    local card = cfg.frame._akameCard

    UpdateHealthColor(cfg.healthBar, unit)
    UpdateHealthText(unit, card._hpText)
    if cfg.manaBar then
        UpdatePowerColor(cfg.manaBar, unit)
    end
    if UnitExists(unit) then
        local lvl = UnitLevel(unit)
        local lvlStr = (lvl and lvl > 0) and (tostring(lvl) .. " ") or (lvl == -1 and "?? " or "")
        card._nameText:SetText("|cff9ca3af" .. lvlStr .. "|r" .. (UnitName(unit) or ""))
    else
        card._nameText:SetText("")
    end
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function UF:Apply()
    if not AkameUI.db or not AkameUI.db.unitframes.enabled then return end
    for _, cfg in ipairs(GetUnitConfigs()) do
        StyleUnitFrame(cfg)
    end
end

function UF:Init()
    self:Apply()

    if not hooked then
        hooked = true

        -- Preserve class/reaction colors whenever Blizzard updates health bars
        hooksecurefunc("UnitFrameHealthBar_Update", function(statusbar, unit)
            if not statusbar or not unit then return end
            if styledFrames[unit] and statusbar == styledFrames[unit].healthBar then
                UpdateHealthColor(statusbar, unit)
                local card = styledFrames[unit].frame and styledFrames[unit].frame._akameCard
                if card then
                    UpdateHealthText(unit, card._hpText)
                end
            end
        end)

        hooksecurefunc("HealthBar_OnValueChanged", function(self)
            if not self or not self.unit then return end
            if styledFrames[self.unit] and self == styledFrames[self.unit].healthBar then
                UpdateHealthColor(self, self.unit)
                local card = styledFrames[self.unit].frame and styledFrames[self.unit].frame._akameCard
                if card then
                    UpdateHealthText(self.unit, card._hpText)
                end
            end
        end)

        if TargetFrame_CheckFaction then
            hooksecurefunc("TargetFrame_CheckFaction", function()
                if TargetFrameNameBackground and AkameUI.db.unitframes.hideBlizzardArt then
                    TargetFrameNameBackground:SetAlpha(0)
                    TargetFrameNameBackground:Hide()
                end
                RefreshUnit("target")
            end)
        end

        local ev = CreateFrame("Frame")
        ev:RegisterEvent("PLAYER_ENTERING_WORLD")
        ev:RegisterEvent("PLAYER_TARGET_CHANGED")
        ev:RegisterEvent("PLAYER_FOCUS_CHANGED")
        ev:RegisterEvent("UNIT_PET")
        ev:RegisterEvent("UNIT_HEALTH")
        ev:RegisterEvent("UNIT_MAXHEALTH")
        ev:RegisterEvent("UNIT_DISPLAYPOWER")
        ev:RegisterEvent("UNIT_LEVEL")
        ev:RegisterEvent("UNIT_NAME_UPDATE")

        ev:SetScript("OnEvent", function(_, event, unit)
            if not AkameUI.db or not AkameUI.db.unitframes.enabled then return end
            if event == "PLAYER_ENTERING_WORLD" then
                UF:Apply()
            elseif event == "PLAYER_TARGET_CHANGED" then
                RefreshUnit("target")
                RefreshUnit("targettarget")
            elseif event == "PLAYER_FOCUS_CHANGED" then
                RefreshUnit("focus")
            elseif event == "UNIT_PET" then
                RefreshUnit("pet")
            elseif unit and styledFrames[unit] then
                RefreshUnit(unit)
            end
        end)
    end
end

AkameUI:RegisterModule("UnitFrames", UF)
