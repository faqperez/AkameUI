-------------------------------------------------------------------------------
-- AkameUI_Minimap.lua (v3.0.0 - Movable Square Minimap + Addon Button Drawer)
-- Minimapa cuadrado Obsidiana 100% movible + Cajon Agrupador de Botones del
-- Mapa (agrupa todos los iconos de addons en 1 solo boton acorde al mapa).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local MM = {}
local holder, zoneText, clockText, coordText
local drawerBtn, drawerPanel, akameSelfBtn
local collectedButtons = {}
local savedButtonState = {}

local IGNORE_BUTTONS = {
    MinimapBackdrop = true,
    MinimapCompassTexture = true,
    MiniMapMailFrame = true,
    MiniMapBattlefieldFrame = true,
    MiniMapLFGFrame = true,
    MiniMapTracking = true,
    MiniMapTrackingButton = true,
    MiniMapMeetingStoneFrame = true,
    MiniMapVoiceChatFrame = true,
    MiniMapWorldMapButton = true,
    MiniMapInstanceDifficulty = true,
    GuildInstanceDifficulty = true,
    GameTimeFrame = true,
    TimeManagerClockButton = true,
    MinimapZoomIn = true,
    MinimapZoomOut = true,
    MinimapZoneTextButton = true,
    AkameUI_MinimapHolder = true,
    AkameUI_MinimapDrawerBtn = true,
    AkameUI_MinimapDrawerPanel = true,
}

local function IsAddonMinimapButton(f)
    if not f or type(f) ~= "table" or not f.GetObjectType then return false end
    local oType = f:GetObjectType()
    if oType ~= "Button" and oType ~= "Frame" then return false end
    local name = f:GetName()
    if not name or IGNORE_BUTTONS[name] then return false end
    -- Ignorar pines dinámicos de Questie/Astrolabe sobre el mapa
    if name:find("^QuestieFrame") or name:find("^Astrolabe") or name:find("^GatherMatePin") then
        return false
    end
    if oType == "Button" then return true end
    if name:find("Minimap") or name:find("LibDBIcon") or name:find("MapBtn") then
        return true
    end
    return false
end

local function StripCircularRingAndSquareSkin(btn)
    if not savedButtonState[btn] then
        local pts = {}
        for i = 1, btn:GetNumPoints() do
            pts[i] = { btn:GetPoint(i) }
        end
        savedButtonState[btn] = {
            parent = btn:GetParent(),
            points = pts,
            w = btn:GetWidth(),
            h = btn:GetHeight(),
            strata = btn:GetFrameStrata(),
        }
    end

    for _, reg in ipairs({ btn:GetRegions() }) do
        if reg and reg:GetObjectType() == "Texture" then
            local tex = tostring(reg:GetTexture() or "")
            local low = tex:lower()
            local dl = reg:GetDrawLayer()
            if low:find("trackingborder") or low:find("minimap%-background") or low:find("zoombutton%-highlight") or (dl == "OVERLAY" and reg ~= btn.icon and reg ~= btn.Icon) then
                reg:SetAlpha(0)
                reg:Hide()
            else
                if dl == "ARTWORK" or dl == "BACKGROUND" or dl == "BORDER" or reg == btn.icon or reg == btn.Icon then
                    reg:ClearAllPoints()
                    reg:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
                    reg:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
                    AkameUI:SkinIcon(reg)
                end
            end
        end
    end

    if not btn._akameDrawerSkin then
        local bg = CreateFrame("Frame", nil, btn)
        bg:SetAllPoints(btn)
        bg:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
        AkameUI:CreateBackdrop(bg, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        btn._akameDrawerSkin = bg
    end
    btn._akameDrawerSkin:Show()
end

local function RestoreAddonButtons()
    for btn, st in pairs(savedButtonState) do
        if btn._akameDrawerSkin then btn._akameDrawerSkin:Hide() end
        btn:SetParent(st.parent or Minimap)
        btn:SetSize(st.w or 31, st.h or 31)
        btn:ClearAllPoints()
        if #st.points > 0 then
            for _, p in ipairs(st.points) do
                btn:SetPoint(p[1], p[2], p[3], p[4], p[5])
            end
        else
            btn:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -12, -12)
        end
        btn:Show()
    end
end

local function RefreshAddonDrawer()
    if not drawerBtn or not drawerPanel or not holder then return end
    local db = AkameUI.db.minimap
    if not db.enabled or not db.buttonDrawerEnabled then
        drawerBtn:Hide()
        drawerPanel:Hide()
        RestoreAddonButtons()
        return
    end

    wipe(collectedButtons)
    local seen = {}
    local function TryCollect(f)
        if f and not seen[f] and IsAddonMinimapButton(f) and (f:IsShown() or savedButtonState[f]) then
            seen[f] = true
            table.insert(collectedButtons, f)
        end
    end

    TryCollect(akameSelfBtn)
    TryCollect(_G.AkameCoreMinimapBtn)
    TryCollect(_G.AkameStoreMinimapBtn)
    TryCollect(_G.AkameBugMinimapBtn)

    for _, container in ipairs({ Minimap, MinimapCluster, MinimapBackdrop }) do
        if container and container.GetChildren then
            for i = 1, select("#", container:GetChildren()) do
                TryCollect(select(i, container:GetChildren()))
            end
        end
    end

    table.sort(collectedButtons, function(a, b)
        return (a:GetName() or "") < (b:GetName() or "")
    end)

    local bSize = db.drawerBtnSize or 26
    local cols = math.max(2, db.drawerCols or 4)
    local gap = 4
    local pad = 6
    local count = #collectedButtons
    local actualCols = math.min(cols, math.max(1, count))
    local rows = math.max(1, math.ceil(count / actualCols))

    drawerPanel:SetSize(pad * 2 + actualCols * bSize + (actualCols - 1) * gap, pad * 2 + rows * bSize + (rows - 1) * gap)

    for idx, btn in ipairs(collectedButtons) do
        StripCircularRingAndSquareSkin(btn)
        btn:SetParent(drawerPanel)
        btn:SetFrameStrata("DIALOG")
        btn:SetSize(bSize, bSize)
        local col = (idx - 1) % actualCols
        local row = math.floor((idx - 1) / actualCols)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", drawerPanel, "TOPLEFT", pad + col * (bSize + gap), -pad - row * (bSize + gap))
        -- Anular scripts OnDragStart que intentan orbitar el minimapa redondo
        btn:SetScript("OnDragStart", nil)
        btn:SetScript("OnDragStop", nil)
        btn:Show()
    end

    drawerBtn.badge:SetText(tostring(count))
    drawerBtn:Show()
end

function MM:Apply()
    local db = AkameUI.db and AkameUI.db.minimap
    if not db or not db.enabled or not holder then return end

    local sz = db.size or 156
    holder:SetSize(sz + 4, sz + 38)
    holder.accent:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)

    -- Ocultar decoraciones circulares viejas de Blizzard y anclar Minimap dentro de holder
    for _, name in ipairs({
        "MinimapBorder", "MinimapBorderTop", "MinimapZoomIn", "MinimapZoomOut",
        "MiniMapWorldMapButton", "MinimapZoneTextButton", "GameTimeFrame",
        "MiniMapTracking", "MiniMapTrackingButton",
        "MiniMapTrackingButtonBorder", "MiniMapMailBorder", "TimeManagerClockButton",
    }) do
        local f = _G[name]
        if f then
            if f.SetAlpha then f:SetAlpha(0) end
            if f.Hide then f:Hide() end
        end
    end

    if MinimapCluster then
        MinimapCluster:EnableMouse(false)
    end

    Minimap:SetParent(holder)
    Minimap:SetSize(sz, sz)
    Minimap:ClearAllPoints()
    Minimap:SetPoint("TOP", holder, "TOP", 0, -18)
    Minimap:SetMaskTexture("Interface\\ChatFrame\\ChatFrameBackground")

    if MiniMapMailFrame then
        MiniMapMailFrame:SetParent(Minimap)
        MiniMapMailFrame:ClearAllPoints()
        MiniMapMailFrame:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", -2, -2)
    end
    if MiniMapLFGFrame then
        MiniMapLFGFrame:SetParent(Minimap)
        MiniMapLFGFrame:ClearAllPoints()
        MiniMapLFGFrame:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", -2, 16)
    end
    if MiniMapBattlefieldFrame then
        MiniMapBattlefieldFrame:SetParent(Minimap)
        MiniMapBattlefieldFrame:ClearAllPoints()
        MiniMapBattlefieldFrame:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", 2, 16)
    end
    if MiniMapInstanceDifficulty then
        MiniMapInstanceDifficulty:SetParent(Minimap)
        MiniMapInstanceDifficulty:ClearAllPoints()
        MiniMapInstanceDifficulty:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 2, -2)
    end

    if db.showZone then zoneText:Show() else zoneText:Hide() end
    if db.showClock then clockText:Show() else clockText:Hide() end
    if db.showCoords then coordText:Show() else coordText:Hide() end
    if Minimap.EnableMouseWheel then
        Minimap:EnableMouseWheel(db.wheelZoom ~= false)
    end

    RefreshAddonDrawer()
end

function MM:Init()
    local db = AkameUI.db.minimap
    local sz = db.size or 156

    holder = CreateFrame("Frame", "AkameUI_MinimapHolder", UIParent)
    holder:SetSize(sz + 4, sz + 38)
    AkameUI:CreateBackdrop(holder, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local accent = AkameUI:CreateSolidTexture(holder, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
    accent:SetPoint("TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", -1, -1)
    accent:SetHeight(1)
    holder.accent = accent

    zoneText = holder:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(zoneText, 10, "OUTLINE", true)
    zoneText:SetPoint("TOP", holder, "TOP", 0, -4)
    zoneText:SetWidth(sz - 6)
    zoneText:SetWordWrap(false)

    clockText = holder:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(clockText, 9.5, "OUTLINE", false)
    clockText:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 28, 3)

    coordText = holder:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(coordText, 9.5, "OUTLINE", false)
    coordText:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -5, 3)
    coordText:SetTextColor(0.82, 0.84, 0.90)

    -- Botón propio de AkameUI (entra automáticamente dentro del cajón agrupador)
    akameSelfBtn = CreateFrame("Button", "AkameUI_MinimapButton", Minimap)
    akameSelfBtn:SetSize(26, 26)
    local selfIcon = akameSelfBtn:CreateTexture(nil, "ARTWORK")
    selfIcon:SetAllPoints(akameSelfBtn)
    selfIcon:SetTexture(AkameUI.Media.LOGO_ICON)
    akameSelfBtn.icon = selfIcon
    akameSelfBtn:RegisterForClicks("AnyUp")
    akameSelfBtn:SetScript("OnClick", function(_, button)
        if IsShiftKeyDown() and AkameUI.ToggleClickToEdit then
            AkameUI:ToggleClickToEdit()
        elseif button == "RightButton" and AkameUI.ToggleEditMode then
            AkameUI:ToggleEditMode()
        elseif AkameUI.ToggleOptions then
            AkameUI:ToggleOptions()
        end
    end)
    akameSelfBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cff" .. AkameUI.Colors.accentHex .. "Akame|r|cffffffffUI|r v" .. AkameUI.Version)
        GameTooltip:AddLine("Clic Izq: Abrir Opciones (/aui)", 0.85, 0.85, 0.9)
        GameTooltip:AddLine("Clic Der: Mover Interfaz (/unlock)", 0.85, 0.85, 0.9)
        GameTooltip:AddLine("Shift+Clic: Editar al Clic (/auiedit)", 0.85, 0.85, 0.9)
        GameTooltip:Show()
    end)
    akameSelfBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Botón Único Agrupador de Addons del Minimapa (acorde al diseño cuadrado del mapa)
    drawerBtn = CreateFrame("Button", "AkameUI_MinimapDrawerBtn", holder)
    drawerBtn:SetSize(22, 16)
    drawerBtn:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 2, 2)
    AkameUI:CreateBackdrop(drawerBtn, AkameUI.Colors.panelLight, AkameUI.Colors.accent, 1)

    local dBadge = drawerBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(dBadge, 9.5, "OUTLINE", true)
    dBadge:SetPoint("CENTER", 0, 0)
    dBadge:SetText("0")
    drawerBtn.badge = dBadge

    drawerPanel = CreateFrame("Frame", "AkameUI_MinimapDrawerPanel", holder)
    drawerPanel:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", -4, 0)
    drawerPanel:SetFrameStrata("DIALOG")
    AkameUI:CreateBackdrop(drawerPanel, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
    drawerPanel:Hide()

    drawerBtn:SetScript("OnClick", function()
        RefreshAddonDrawer()
        if drawerPanel:IsShown() then
            drawerPanel:Hide()
        else
            drawerPanel:Show()
        end
    end)
    drawerBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cff" .. AkameUI.Colors.accentHex .. "Cajon de Addons|r")
        GameTooltip:AddLine("Clic para desplegar los botones del minimapa agrupados.", 0.8, 0.82, 0.88)
        GameTooltip:Show()
    end)
    drawerBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Zoom con rueda (en el minimapa y en el borde del contenedor) + menú de rastreo con clic derecho
    local function HandleMinimapWheel(_, delta)
        if AkameUI.db and AkameUI.db.minimap and AkameUI.db.minimap.wheelZoom == false then return end
        if delta > 0 then Minimap_ZoomIn() else Minimap_ZoomOut() end
    end
    Minimap:EnableMouseWheel(db.wheelZoom ~= false)
    Minimap:SetScript("OnMouseWheel", HandleMinimapWheel)
    holder:EnableMouseWheel(db.wheelZoom ~= false)
    holder:SetScript("OnMouseWheel", HandleMinimapWheel)
    Minimap:HookScript("OnMouseUp", function(_, button)
        if button == "RightButton" and MiniMapTrackingDropDown then
            ToggleDropDownMenu(1, nil, MiniMapTrackingDropDown, "cursor", 0, 0)
        elseif button == "MiddleButton" and GameTimeFrame then
            GameTimeFrame:Click()
        end
    end)

    AkameUI:RegisterMover({
        key = "Minimap",
        label = "Minimapa",
        frame = holder,
        width = sz + 4,
        height = sz + 38,
        defaultPoint = "TOPRIGHT",
        defaultX = -16,
        defaultY = -36,
        tab = "minimap",
    })

    local acc = 0
    local rescanAcc = 0
    holder:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        rescanAcc = rescanAcc + elapsed
        if acc >= 0.40 then
            acc = 0
            clockText:SetText(date("%H:%M"))
            local px, py = GetPlayerMapPosition("player")
            if px and py and (px > 0 or py > 0) then
                coordText:SetText(string.format("%.1f, %.1f", px * 100, py * 100))
            else
                coordText:SetText("")
            end
        end
        -- Re-escanear cada 2.5s por si algún addon tardío creó botón en el minimapa
        if rescanAcc >= 2.5 then
            rescanAcc = 0
            if AkameUI.db.minimap.buttonDrawerEnabled then
                RefreshAddonDrawer()
            end
        end
    end)

    local function UpdateZoneBanner()
        local z = GetMinimapZoneText() or GetRealZoneText() or ""
        zoneText:SetText(z)
        local pvp = GetZonePVPInfo()
        if pvp == "sanctuary" then
            zoneText:SetTextColor(0.42, 0.82, 1.0)
        elseif pvp == "friendly" then
            zoneText:SetTextColor(0.20, 0.90, 0.42)
        elseif pvp == "hostile" or pvp == "combat" then
            zoneText:SetTextColor(0.95, 0.25, 0.25)
        elseif pvp == "contested" then
            zoneText:SetTextColor(1.0, 0.72, 0.15)
        else
            zoneText:SetTextColor(0.95, 0.95, 0.97)
        end
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ZONE_CHANGED")
    ev:RegisterEvent("ZONE_CHANGED_INDOORS")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:SetScript("OnEvent", function(_, event)
        UpdateZoneBanner()
        if event == "PLAYER_ENTERING_WORLD" then
            MM:Apply()
        end
    end)

    self:Apply()
    UpdateZoneBanner()
end

AkameUI:RegisterModule("Minimap", MM)
