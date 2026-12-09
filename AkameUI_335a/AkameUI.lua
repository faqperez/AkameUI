-- ─────────────────────────────────────────────────────────────────────────────
-- AkameUI v1.0.0 — Interfaz oscura minimalista de Akame Studio (WoW 3.3.5a)
-- Fork & adaptación de EllesmereUI con paleta Carmesí/Obsidiana y Logo Akame.
-- Comandos: /akameui  |  /aui  |  /eui
-- ─────────────────────────────────────────────────────────────────────────────

local ADDON_NAME = "AkameUI"
local LOGO_TEX = "Interface\\AddOns\\AkameUI\\media\\akame_logo.tga"
local ICON_TEX = "Interface\\AddOns\\AkameUI\\media\\akame_icon.tga"

-- Paleta oficial Akame Studio
local CRIMSON_R, CRIMSON_G, CRIMSON_B = 0.725, 0.110, 0.110 -- #B91C1C
local BRIGHT_R, BRIGHT_G, BRIGHT_B    = 0.863, 0.149, 0.149 -- #DC2626
local DARK_R, DARK_G, DARK_B          = 0.18,  0.18,  0.22  -- Tinte oscuro frames

local DEFAULTS = {
    darkFrames   = true,
    classColors  = true,
    hideGryphons = true,
    centerFrames = true,
    castbarScale = 1.15,
    minimapClean = true,
}

local function InitDB()
    if type(AkameUIDB) ~= "table" then AkameUIDB = {} end
    for k, v in pairs(DEFAULTS) do
        if AkameUIDB[k] == nil then AkameUIDB[k] = v end
    end
end

local function ApplyClassColor(bar, unit)
    if not AkameUIDB or not AkameUIDB.classColors then return end
    if not bar or not UnitExists(unit) then return end
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        local c = RAID_CLASS_COLORS[class]
        if c then
            bar:SetStatusBarColor(c.r, c.g, c.b)
        end
    end
end

local function TintFramesDark(enable)
    local r, g, b = 1, 1, 1
    if enable then r, g, b = DARK_R, DARK_G, DARK_B end
    local textures = {
        PlayerFrameTexture,
        TargetFrameTextureFrameTexture,
        PetFrameTexture,
        PartyMemberFrame1Texture,
        PartyMemberFrame2Texture,
        PartyMemberFrame3Texture,
        PartyMemberFrame4Texture,
        FocusFrameTextureFrameTexture,
        MainMenuBarTexture0,
        MainMenuBarTexture1,
        MainMenuBarTexture2,
        MainMenuBarTexture3,
        MainMenuMaxLevelBar0,
        MainMenuMaxLevelBar1,
        MainMenuMaxLevelBar2,
        MainMenuMaxLevelBar3,
        MinimapBorder,
        MinimapBorderTop,
        CastingBarFrameBorder,
    }
    for _, tex in ipairs(textures) do
        if tex and tex.SetVertexColor then
            tex:SetVertexColor(r, g, b)
        end
    end
end

local function ApplyAkameLayout()
    InitDB()

    -- 1. Grifos laterales
    if MainMenuBarLeftEndCap then
        if AkameUIDB.hideGryphons then MainMenuBarLeftEndCap:Hide() else MainMenuBarLeftEndCap:Show() end
    end
    if MainMenuBarRightEndCap then
        if AkameUIDB.hideGryphons then MainMenuBarRightEndCap:Hide() else MainMenuBarRightEndCap:Show() end
    end

    -- 2. Tinte oscuro obsidiana en marcos clásicos
    TintFramesDark(AkameUIDB.darkFrames)

    -- 3. Posición moderna centrada (estilo EllesmereUI)
    if AkameUIDB.centerFrames and not InCombatLockdown() then
        PlayerFrame:ClearAllPoints()
        PlayerFrame:SetPoint("CENTER", UIParent, "CENTER", -225, -155)
        TargetFrame:ClearAllPoints()
        TargetFrame:SetPoint("CENTER", UIParent, "CENTER", 225, -155)
    end

    -- 4. Colores de clase en barras de vida
    ApplyClassColor(PlayerFrameHealthBar, "player")
    ApplyClassColor(TargetFrameHealthBar, "target")

    -- 5. Barra de casteo centrada con acento carmesí Akame
    if CastingBarFrame and not InCombatLockdown() then
        CastingBarFrame:ClearAllPoints()
        CastingBarFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -210)
        CastingBarFrame:SetScale(AkameUIDB.castbarScale or 1.15)
        CastingBarFrame:SetStatusBarColor(BRIGHT_R, BRIGHT_G, BRIGHT_B)
    end

    -- 6. Minimapa limpio con zoom por rueda del ratón
    if AkameUIDB.minimapClean then
        if MinimapZoomIn then MinimapZoomIn:Hide() end
        if MinimapZoomOut then MinimapZoomOut:Hide() end
        if MinimapBorderTop then MinimapBorderTop:Hide() end
        Minimap:EnableMouseWheel(true)
        Minimap:SetScript("OnMouseWheel", function(self, delta)
            if delta > 0 then Minimap_ZoomIn() else Minimap_ZoomOut() end
        end)
    end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Panel de Configuración /akameui con Logo Oficial y Paleta Akame
-- ─────────────────────────────────────────────────────────────────────────────
local configFrame = nil

local function CreateCheckbox(parent, label, key, yOffset)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, yOffset)
    cb:SetChecked(AkameUIDB[key])
    local txt = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    txt:SetPoint("LEFT", cb, "RIGHT", 6, 0)
    txt:SetText(label)
    cb:SetScript("OnClick", function(self)
        AkameUIDB[key] = self:GetChecked() and true or false
        ApplyAkameLayout()
    end)
    return cb
end

local function ToggleConfigFrame()
    InitDB()
    if not configFrame then
        local f = CreateFrame("Frame", "AkameUIConfigFrame", UIParent)
        f:SetSize(380, 355)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetBackdrop({
            bgFile   = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false, edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        f:SetBackdropColor(0.04, 0.04, 0.06, 0.96)
        f:SetBackdropBorderColor(CRIMSON_R, CRIMSON_G, CRIMSON_B, 1)

        -- Franja superior carmesí
        local topBar = f:CreateTexture(nil, "ARTWORK")
        topBar:SetTexture("Interface\\Buttons\\WHITE8x8")
        topBar:SetVertexColor(CRIMSON_R, CRIMSON_G, CRIMSON_B, 0.9)
        topBar:SetHeight(3)
        topBar:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
        topBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -3)

        -- Logo oficial Akame
        local logo = f:CreateTexture(nil, "ARTWORK")
        logo:SetTexture(LOGO_TEX)
        logo:SetSize(180, 90)
        logo:SetPoint("TOP", f, "TOP", 0, -10)

        local sub = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        sub:SetPoint("TOP", logo, "BOTTOM", 0, 8)
        sub:SetText("|cffdc2626AkameUI v1.0|r |cff9ca3af— Edicion WoW 3.3.5a (Fork EllesmereUI)|r")

        -- Botón cerrar
        local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)

        -- Opciones
        CreateCheckbox(f, "Marcos oscuros Obsidiana (Akame Dark)", "darkFrames", -118)
        CreateCheckbox(f, "Colores de clase en barras de vida", "classColors", -148)
        CreateCheckbox(f, "Ocultar grifos laterales de la barra", "hideGryphons", -178)
        CreateCheckbox(f, "Centrar PlayerFrame y TargetFrame", "centerFrames", -208)
        CreateCheckbox(f, "Minimapa limpio + zoom con rueda", "minimapClean", -238)

        -- Botón aplicar / restaurar
        local applyBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        applyBtn:SetSize(150, 28)
        applyBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 24, 22)
        applyBtn:SetText("Aplicar Layout")
        applyBtn:SetScript("OnClick", function()
            ApplyAkameLayout()
            print("|cffdc2626[AkameUI]:|r Layout y paleta carmesi aplicados.")
        end)

        -- Botón reload UI
        local reloadBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        reloadBtn:SetSize(150, 28)
        reloadBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -24, 22)
        reloadBtn:SetText("Recargar UI")
        reloadBtn:SetScript("OnClick", function() ReloadUI() end)

        configFrame = f
    end

    if configFrame:IsShown() then
        configFrame:Hide()
    else
        configFrame:Show()
    end
end

-- Botón compacto de AkameUI junto al minimapa
local function CreateMinimapBadge()
    if _G["AkameUIMinimapBtn"] then return end
    local btn = CreateFrame("Button", "AkameUIMinimapBtn", Minimap)
    btn:SetSize(26, 26)
    btn:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", -2, -2)
    btn:SetFrameStrata("MEDIUM")
    local tex = btn:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    tex:SetTexture(ICON_TEX)
    btn:SetScript("OnClick", ToggleConfigFrame)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cffdc2626AkameUI|r", 1, 1, 1)
        GameTooltip:AddLine("Clic para abrir configuracion (/akameui)", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Eventos principales
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("UNIT_HEALTH")
ev:SetScript("OnEvent", function(self, event, unit)
    if event == "PLAYER_ENTERING_WORLD" then
        ApplyAkameLayout()
        CreateMinimapBadge()
        print("|cffdc2626[AkameUI]:|r Interfaz cargada. Usa |cffffffff/akameui|r para configurar.")
    elseif event == "PLAYER_TARGET_CHANGED" then
        ApplyClassColor(TargetFrameHealthBar, "target")
    elseif event == "UNIT_HEALTH" then
        if unit == "player" then ApplyClassColor(PlayerFrameHealthBar, "player")
        elseif unit == "target" then ApplyClassColor(TargetFrameHealthBar, "target") end
    end
end)

SLASH_AKAMEUI1 = "/akameui"
SLASH_AKAMEUI2 = "/aui"
SLASH_AKAMEUI3 = "/eui"
SlashCmdList["AKAMEUI"] = ToggleConfigFrame
