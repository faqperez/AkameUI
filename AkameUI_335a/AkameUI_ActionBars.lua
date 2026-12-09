-------------------------------------------------------------------------------
-- AkameUI_ActionBars.lua
-- Modern EllesmereUI flat action bar skinning for WoW 3.3.5a (Interface 30300).
-- Skins ActionButton1..12, MultiBarBottomLeft, MultiBarBottomRight,
-- MultiBarRight, MultiBarLeft, BonusActionButton, PetActionButton,
-- ShapeshiftButton, and MainMenuExpBar / ReputationWatchStatusBar.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local AB = {}
local hooked = false

-------------------------------------------------------------------------------
-- Helper: Skin a single action button
-------------------------------------------------------------------------------
local function SkinButton(btn, isSmall)
    if not btn then return end
    local name = btn:GetName()
    if not name then return end

    local db = AkameUI.db.actionbars
    local icon       = _G[name .. "Icon"]
    local border     = _G[name .. "Border"]
    local hotkey     = _G[name .. "HotKey"]
    local count      = _G[name .. "Count"]
    local macroName  = _G[name .. "Name"]
    local flash      = _G[name .. "Flash"]
    local floatingBG = _G[name .. "FloatingBG"]
    local normalTex  = _G[name .. "NormalTexture"] or _G[name .. "NormalTexture2"]

    -- Clean icon crop (removes Blizzard's rounded/beveled icon edges)
    if icon then
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
    end

    -- Hide classic Blizzard button chrome
    if normalTex then
        normalTex:SetTexture("")
        normalTex:SetAlpha(0)
        normalTex:Hide()
    end
    if btn.SetNormalTexture then
        btn:SetNormalTexture("")
    end
    if floatingBG then
        floatingBG:SetAlpha(0)
        floatingBG:Hide()
    end
    if border then
        border:SetTexture("")
        border:SetAlpha(0)
    end
    if flash then
        flash:SetTexture(AkameUI.Media.SOLID)
        flash:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.35)
    end

    -- Obsidian dark backdrop + crisp 1px dark border
    if not btn._akameBg then
        local bg = AkameUI:CreateSolidTexture(btn, "BACKGROUND",
            AkameUI.Colors.bg[1], AkameUI.Colors.bg[2], AkameUI.Colors.bg[3], 0.92)
        bg:SetAllPoints(btn)
        btn._akameBg = bg
    end

    AkameUI:CreatePixelBorder(btn, AkameUI.Colors.border, 1, 0)

    -- Akame Crimson hover / pushed / checked feedback
    if db.crimsonHover then
        local hl = btn:GetHighlightTexture()
        if hl then
            hl:SetTexture(AkameUI.Media.SOLID)
            hl:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.30)
            hl:ClearAllPoints()
            hl:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
            hl:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
        end

        local pushed = btn:GetPushedTexture()
        if pushed then
            pushed:SetTexture(AkameUI.Media.SOLID)
            pushed:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.45)
            pushed:ClearAllPoints()
            pushed:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
            pushed:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
        end

        local checked = btn:GetCheckedTexture()
        if checked then
            checked:SetTexture(AkameUI.Media.SOLID)
            checked:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.35)
            checked:ClearAllPoints()
            checked:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
            checked:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
        end

        if not btn._akameHoverHooked then
            btn._akameHoverHooked = true
            btn:HookScript("OnEnter", function(self)
                if AkameUI.db and AkameUI.db.actionbars.crimsonHover then
                    AkameUI:SetPixelBorderColor(self,
                        AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
                end
            end)
            btn:HookScript("OnLeave", function(self)
                AkameUI:SetPixelBorderColor(self,
                    AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            end)
        end
    end

    -- Typography using real fork font (EUI_Highway.ttf)
    local fontSize = isSmall and 9 or 10
    if hotkey then
        AkameUI:SetFont(hotkey, fontSize, "OUTLINE", false)
        hotkey:ClearAllPoints()
        hotkey:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
        hotkey:SetJustifyH("RIGHT")
        hotkey:SetAlpha(db.showHotkeys and 1 or 0)
    end
    if count then
        AkameUI:SetFont(count, fontSize + 1, "OUTLINE", true)
        count:ClearAllPoints()
        count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
        count:SetJustifyH("RIGHT")
    end
    if macroName then
        AkameUI:SetFont(macroName, fontSize - 1, "OUTLINE", false)
        macroName:ClearAllPoints()
        macroName:SetPoint("BOTTOM", btn, "BOTTOM", 0, 2)
    end
end

-------------------------------------------------------------------------------
-- Hide classic MainMenuBar artwork & gryphons
-------------------------------------------------------------------------------
local function HideBlizzardBarArt()
    local db = AkameUI.db.actionbars

    if db.hideGryphons then
        if MainMenuBarLeftEndCap then MainMenuBarLeftEndCap:Hide() end
        if MainMenuBarRightEndCap then MainMenuBarRightEndCap:Hide() end
    else
        if MainMenuBarLeftEndCap then MainMenuBarLeftEndCap:Show() end
        if MainMenuBarRightEndCap then MainMenuBarRightEndCap:Show() end
    end

    if db.hideBarArt then
        local texturesToHide = {
            MainMenuBarTexture0, MainMenuBarTexture1, MainMenuBarTexture2, MainMenuBarTexture3,
            MainMenuMaxLevelBar0, MainMenuMaxLevelBar1, MainMenuMaxLevelBar2, MainMenuMaxLevelBar3,
            BonusActionBarTexture0, BonusActionBarTexture1,
            SlidingActionBarTexture0, SlidingActionBarTexture1,
            ShapeshiftBarLeft, ShapeshiftBarMiddle, ShapeshiftBarRight,
            PossessBackground1, PossessBackground2,
        }
        for _, tex in ipairs(texturesToHide) do
            if tex then
                tex:SetAlpha(0)
                tex:Hide()
            end
        end
        if MainMenuBarPageNumber then MainMenuBarPageNumber:SetAlpha(0) end
        if ActionBarUpButton then ActionBarUpButton:SetAlpha(0) end
        if ActionBarDownButton then ActionBarDownButton:SetAlpha(0) end
    end
end

-------------------------------------------------------------------------------
-- Skin Experience & Reputation bars into sleek thin EllesmereUI bars
-------------------------------------------------------------------------------
local function SkinDataBars()
    if not AkameUI.db.actionbars.skinXPBar then return end
    local texPath = AkameUI:GetStatusBarTexture()

    -- Experience bar
    if MainMenuExpBar then
        MainMenuExpBar:SetStatusBarTexture(texPath)
        MainMenuExpBar:SetStatusBarColor(0.54, 0.22, 0.82, 1) -- deep arcane purple
        if not InCombatLockdown() then
            MainMenuExpBar:SetHeight(7)
        end

        for i = 0, 3 do
            local t = _G["MainMenuXPBarTexture" .. i]
            if t then
                t:SetAlpha(0)
                t:Hide()
            end
        end
        if ExhaustionTick then ExhaustionTick:SetAlpha(0) end

        if not MainMenuExpBar._akameBg then
            local bg = AkameUI:CreateSolidTexture(MainMenuExpBar, "BACKGROUND",
                AkameUI.Colors.bg[1], AkameUI.Colors.bg[2], AkameUI.Colors.bg[3], 0.94)
            bg:SetAllPoints(MainMenuExpBar)
            MainMenuExpBar._akameBg = bg
        end
        AkameUI:CreatePixelBorder(MainMenuExpBar, AkameUI.Colors.border, 1, 1)

        if MainMenuBarExpText then
            AkameUI:SetFont(MainMenuBarExpText, 9, "OUTLINE", false)
        end
    end

    -- Reputation bar
    if ReputationWatchStatusBar then
        ReputationWatchStatusBar:SetStatusBarTexture(texPath)
        if not InCombatLockdown() then
            ReputationWatchStatusBar:SetHeight(7)
        end
        for i = 0, 3 do
            local t = _G["ReputationWatchBarTexture" .. i]
            if t then
                t:SetAlpha(0)
                t:Hide()
            end
            local t2 = _G["ReputationXPBarTexture" .. i]
            if t2 then
                t2:SetAlpha(0)
                t2:Hide()
            end
        end

        if not ReputationWatchStatusBar._akameBg then
            local bg = AkameUI:CreateSolidTexture(ReputationWatchStatusBar, "BACKGROUND",
                AkameUI.Colors.bg[1], AkameUI.Colors.bg[2], AkameUI.Colors.bg[3], 0.94)
            bg:SetAllPoints(ReputationWatchStatusBar)
            ReputationWatchStatusBar._akameBg = bg
        end
        AkameUI:CreatePixelBorder(ReputationWatchStatusBar, AkameUI.Colors.border, 1, 1)

        if ReputationWatchStatusBarText then
            AkameUI:SetFont(ReputationWatchStatusBarText, 9, "OUTLINE", false)
        end
    end
end

-------------------------------------------------------------------------------
-- Skin all action bar sets
-------------------------------------------------------------------------------
local function SkinAllButtons()
    local mainSets = {
        "ActionButton",
        "BonusActionButton",
        "MultiBarBottomLeftButton",
        "MultiBarBottomRightButton",
        "MultiBarRightButton",
        "MultiBarLeftButton",
    }

    for _, prefix in ipairs(mainSets) do
        for i = 1, 12 do
            SkinButton(_G[prefix .. i], false)
        end
    end

    for i = 1, 10 do
        SkinButton(_G["PetActionButton" .. i], true)
        SkinButton(_G["ShapeshiftButton" .. i], true)
    end
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function AB:Apply()
    if not AkameUI.db or not AkameUI.db.actionbars.enabled then return end
    HideBlizzardBarArt()
    SkinAllButtons()
    SkinDataBars()
end

function AB:Init()
    self:Apply()

    if not hooked then
        hooked = true

        if ActionButton_Update then
            hooksecurefunc("ActionButton_Update", function(self)
                if not AkameUI.db or not AkameUI.db.actionbars.enabled then return end
                local name = self and self:GetName()
                if not name then return end
                local nt = _G[name .. "NormalTexture"]
                if nt then
                    nt:SetTexture("")
                    nt:SetAlpha(0)
                end
            end)
        end

        local ev = CreateFrame("Frame")
        ev:RegisterEvent("PLAYER_ENTERING_WORLD")
        ev:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
        ev:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
        ev:RegisterEvent("UPDATE_EXHAUSTION")
        ev:RegisterEvent("PLAYER_XP_UPDATE")
        ev:RegisterEvent("UPDATE_FACTION")

        ev:SetScript("OnEvent", function()
            if AkameUI.db and AkameUI.db.actionbars.enabled then
                HideBlizzardBarArt()
                SkinDataBars()
            end
        end)
    end
end

AkameUI:RegisterModule("ActionBars", AB)
