-------------------------------------------------------------------------------
-- AkameUI_Minimap.lua
-- Clean square EllesmereUI minimap for WoW 3.3.5a (Interface 30300).
-- Square WHITE8x8 mask, 1px obsidian border with crimson top accent,
-- mouse wheel zoom, zone label on top, clock + coordinates on bottom,
-- and official 3.3.5a circular Akame emblem button (SetPortraitToTexture).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local MM = {}
local initialized = false

-------------------------------------------------------------------------------
-- Zone PvP color helper
-------------------------------------------------------------------------------
local function GetZoneColor()
    local pvpType = GetZonePVPInfo()
    if pvpType == "sanctuary" then
        return 0.41, 0.80, 0.94
    elseif pvpType == "arena" or pvpType == "hostile" then
        return 0.863, 0.149, 0.149
    elseif pvpType == "friendly" then
        return 0.22, 0.82, 0.36
    elseif pvpType == "contested" then
        return 0.95, 0.72, 0.22
    end
    return AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3]
end

local function UpdateZoneLabel()
    if not MM.zoneText then return end
    local zone = GetMinimapZoneText() or ""
    local r, g, b = GetZoneColor()
    MM.zoneText:SetText(zone)
    MM.zoneText:SetTextColor(r, g, b, 1)
end

-------------------------------------------------------------------------------
-- Build top zone bar, bottom clock/coords bar, and circular Akame button
-------------------------------------------------------------------------------
local function BuildMinimapOverlays()
    if MM.container then return end

    -- Top Zone Bar
    local topBar = CreateFrame("Frame", "AkameUI_MinimapTopBar", Minimap)
    topBar:SetPoint("BOTTOMLEFT", Minimap, "TOPLEFT", -2, 3)
    topBar:SetPoint("BOTTOMRIGHT", Minimap, "TOPRIGHT", 2, 3)
    topBar:SetHeight(18)
    AkameUI:CreateBackdrop(topBar, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local topAccent = AkameUI:CreateSolidTexture(topBar, "OVERLAY",
        AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
    topAccent:SetPoint("TOPLEFT", topBar, "TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", topBar, "TOPRIGHT", -1, -1)
    topAccent:SetHeight(2)

    local zoneText = topBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(zoneText, 10, "OUTLINE", true)
    zoneText:SetPoint("LEFT", topBar, "LEFT", 5, -1)
    zoneText:SetPoint("RIGHT", topBar, "RIGHT", -5, -1)
    zoneText:SetJustifyH("CENTER")
    MM.topBar = topBar
    MM.zoneText = zoneText

    -- Bottom Info Bar (Clock left + Coords right)
    local botBar = CreateFrame("Frame", "AkameUI_MinimapBottomBar", Minimap)
    botBar:SetPoint("TOPLEFT", Minimap, "BOTTOMLEFT", -2, -3)
    botBar:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 2, -3)
    botBar:SetHeight(18)
    AkameUI:CreateBackdrop(botBar, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local clockText = botBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(clockText, 10, "OUTLINE", false)
    clockText:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
    clockText:SetPoint("LEFT", botBar, "LEFT", 6, 0)
    clockText:SetJustifyH("LEFT")

    local coordText = botBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(coordText, 10, "OUTLINE", false)
    coordText:SetTextColor(AkameUI.Colors.textMuted[1], AkameUI.Colors.textMuted[2], AkameUI.Colors.textMuted[3], 1)
    coordText:SetPoint("RIGHT", botBar, "RIGHT", -6, 0)
    coordText:SetJustifyH("RIGHT")

    MM.botBar = botBar
    MM.clockText = clockText
    MM.coordText = coordText

    -- Periodic updater (0.5s via OnUpdate - WotLK 3.3.5a native)
    local elapsedAcc = 0.5
    botBar:SetScript("OnUpdate", function(_, elapsed)
        elapsedAcc = elapsedAcc + elapsed
        if elapsedAcc < 0.5 then return end
        elapsedAcc = 0

        local db = AkameUI.db and AkameUI.db.minimap
        if not db or not db.enabled then return end

        if db.showClock then
            clockText:SetText(date("%H:%M"))
            clockText:Show()
        else
            clockText:Hide()
        end

        if db.showCoords then
            local x, y = GetPlayerMapPosition("player")
            if x and y and (x > 0 or y > 0) then
                coordText:SetText(string.format("%.1f, %.1f", x * 100, y * 100))
            else
                coordText:SetText("--, --")
            end
            coordText:Show()
        else
            coordText:Hide()
        end
    end)

    -- Official WoW 3.3.5a 100% ROUND Minimap Button (31x31 + MiniMap-TrackingBorder)
    local akameBtn = CreateFrame("Button", "AkameUI_MinimapButton", Minimap)
    akameBtn:SetWidth(31)
    akameBtn:SetHeight(31)
    akameBtn:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", -10, -10)
    akameBtn:SetFrameStrata("MEDIUM")
    akameBtn:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    akameBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    -- Circular dark backing
    local bg = akameBtn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetWidth(24)
    bg:SetHeight(24)
    bg:SetPoint("CENTER", akameBtn, "CENTER", 0, 1)

    -- Round portrait-masked Akame emblem icon
    local icon = akameBtn:CreateTexture(nil, "ARTWORK")
    icon:SetWidth(20)
    icon:SetHeight(20)
    icon:SetPoint("CENTER", akameBtn, "CENTER", 0, 1)
    SetPortraitToTexture(icon, "Interface\\AddOns\\AkameUI\\media\\akame_icon.tga")
    akameBtn._icon = icon

    -- Official WoW 3.3.5a circular tracking ring border (54x54 at TOPLEFT 0, 0)
    local border = akameBtn:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetWidth(54)
    border:SetHeight(54)
    border:SetPoint("TOPLEFT", akameBtn, "TOPLEFT", 0, 0)
    akameBtn._border = border

    akameBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    akameBtn:SetScript("OnClick", function(_, button)
        if button == "LeftButton" then
            if AkameUI.ToggleOptions then
                AkameUI:ToggleOptions()
            end
        elseif button == "RightButton" then
            if IsShiftKeyDown() then
                ReloadUI()
            elseif AkameUI.ToggleEditMode then
                AkameUI:ToggleEditMode()
            elseif MiniMapTrackingButton and MiniMapTrackingButton:GetScript("OnClick") then
                MiniMapTrackingButton:Click()
            end
        end
    end)

    akameBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cffdc2626Akame|r|cffffffffUI|r v" .. AkameUI.Version, 1, 1, 1)
        GameTooltip:AddLine("Click izquierdo: Abrir configuracion (/akameui)", 0.85, 0.85, 0.88)
        GameTooltip:AddLine("Click derecho: Modo Edicion (/akameui move)", 0.85, 0.85, 0.88)
        GameTooltip:AddLine("Shift + Click derecho: Recargar UI", 0.65, 0.67, 0.72)
        GameTooltip:Show()
    end)
    akameBtn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    MM.akameBtn = akameBtn
    MM.container = true
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function MM:Apply()
    if not AkameUI.db or not AkameUI.db.minimap.enabled then return end
    local db = AkameUI.db.minimap

    -- Square mask (EllesmereUI signature)
    if db.squareMask then
        Minimap:SetMaskTexture(AkameUI.Media.SOLID)
    else
        Minimap:SetMaskTexture("Textures\\MinimapMask")
    end

    -- Hide classic Blizzard circular clutter
    local toHide = {
        MinimapBorder,
        MinimapBorderTop,
        MinimapZoomIn,
        MinimapZoomOut,
        MiniMapWorldMapButton,
        MinimapToggleButton,
        MinimapNorthTag,
        MinimapZoneTextButton,
        GameTimeFrame,
        TimeManagerClockButton,
    }
    for _, f in ipairs(toHide) do
        if f then
            f:Hide()
            if f.SetAlpha then f:SetAlpha(0) end
        end
    end

    -- Crisp 1px obsidian border around the square minimap
    if not Minimap._akameFrame then
        local borderFrame = CreateFrame("Frame", nil, Minimap)
        borderFrame:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -2, 2)
        borderFrame:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 2, -2)
        borderFrame:SetFrameLevel(math.max(1, Minimap:GetFrameLevel() - 1))
        AkameUI:CreateBackdrop(borderFrame, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        Minimap._akameFrame = borderFrame
    end

    -- Reposition MinimapCluster cleanly (only if user has no EditMode custom pos)
    local savedPos = AkameUI.db.positions and AkameUI.db.positions["Minimap"]
    if MinimapCluster and not InCombatLockdown() and not savedPos then
        MinimapCluster:ClearAllPoints()
        MinimapCluster:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -14, -26)
    end

    -- Mouse wheel zoom
    if db.wheelZoom then
        Minimap:EnableMouseWheel(true)
        Minimap:SetScript("OnMouseWheel", function(_, delta)
            if delta > 0 then
                Minimap_ZoomIn()
            else
                Minimap_ZoomOut()
            end
        end)
    else
        Minimap:EnableMouseWheel(false)
    end

    -- Build & toggle overlays
    BuildMinimapOverlays()

    if MM.topBar then
        if db.showZone then MM.topBar:Show() else MM.topBar:Hide() end
    end
    if MM.botBar then
        if db.showClock or db.showCoords then MM.botBar:Show() else MM.botBar:Hide() end
    end
    if MM.akameBtn then
        if db.showAkameButton then MM.akameBtn:Show() else MM.akameBtn:Hide() end
    end

    UpdateZoneLabel()
end

function MM:Init()
    self:Apply()

    if not initialized then
        initialized = true
        local ev = CreateFrame("Frame")
        ev:RegisterEvent("PLAYER_ENTERING_WORLD")
        ev:RegisterEvent("ZONE_CHANGED")
        ev:RegisterEvent("ZONE_CHANGED_INDOORS")
        ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        ev:SetScript("OnEvent", function()
            if AkameUI.db and AkameUI.db.minimap.enabled then
                UpdateZoneLabel()
            end
        end)
    end
end

AkameUI:RegisterModule("Minimap", MM)
