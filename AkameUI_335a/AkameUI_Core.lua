-------------------------------------------------------------------------------
-- AkameUI_Core.lua
-- Core namespace, theme palette, real fork media registry, SavedVariables
-- and WoW 3.3.5a (Interface 30300) compatibility helpers.
-------------------------------------------------------------------------------

local ADDON_NAME = "AkameUI"
local AkameUI = {}
_G[ADDON_NAME] = AkameUI

AkameUI.Version = "2.5.0"
AkameUI.Build = "WotLK 3.3.5a"
AkameUI.Modules = {}
AkameUI.ModuleOrder = {}

-------------------------------------------------------------------------------
-- Real media assets copied from the AkameUI (EllesmereUI) fork
-------------------------------------------------------------------------------
local MEDIA_PATH = "Interface\\AddOns\\AkameUI\\media\\"

AkameUI.Media = {
    FONT_REGULAR       = MEDIA_PATH .. "fonts\\EUI_Highway.ttf",
    FONT_BOLD          = MEDIA_PATH .. "fonts\\EUI_Grotesk_Bold.ttf",
    STATUSBAR_FLAT     = MEDIA_PATH .. "statusbar_flat.tga",
    STATUSBAR_GRADIENT = MEDIA_PATH .. "statusbar_gradient.tga",
    CAST_SPARK         = MEDIA_PATH .. "cast_spark.tga",
    LOGO_FULL          = MEDIA_PATH .. "akame_logo.tga",
    LOGO_ICON          = MEDIA_PATH .. "akame_icon.tga",
    PANEL_BG           = MEDIA_PATH .. "eui_panel_bg.tga",
    SOLID              = "Interface\\Buttons\\WHITE8x8",
}

-------------------------------------------------------------------------------
-- EllesmereUI + Akame Studio Palette (Obsidian & Akame Crimson)
-------------------------------------------------------------------------------
AkameUI.Colors = {
    bg           = { 0.04, 0.04, 0.06, 0.96 },
    panel        = { 0.08, 0.08, 0.11, 0.88 },
    panelLight   = { 0.11, 0.11, 0.15, 0.92 },
    sidebar      = { 0.055, 0.055, 0.08, 0.88 },
    border       = { 0.16, 0.16, 0.20, 1.00 },
    borderDark   = { 0.02, 0.02, 0.03, 1.00 },
    accent       = { 0.863, 0.149, 0.149, 1.00 }, -- #DC2626 Akame Crimson
    accentHover  = { 0.937, 0.267, 0.267, 1.00 }, -- #EF4444
    accentDim    = { 0.863, 0.149, 0.149, 0.22 },
    text         = { 0.95, 0.95, 0.97, 1.00 },
    textMuted    = { 0.58, 0.60, 0.66, 1.00 },
    textDark     = { 0.40, 0.42, 0.48, 1.00 },
    barBg        = { 0.06, 0.06, 0.09, 0.92 },
    success      = { 0.133, 0.773, 0.369, 1.00 },
    warning      = { 0.918, 0.702, 0.031, 1.00 },
}

-------------------------------------------------------------------------------
-- Default SavedVariables (AkameUIDB)
-------------------------------------------------------------------------------
AkameUI.Defaults = {
    general = {
        uiScale = 0.85,
        applyUIScale = false,
        statusbarStyle = "flat", -- "flat" | "gradient"
        welcomeMessage = true,
    },
    unitframes = {
        enabled = true,
        hideBlizzardArt = true,
        classColorHealth = true,
        showPercent = true,
    },
    groupframes = {
        enabled = true,
        hideBlizzardArt = true,
        classColorHealth = true,
        showPercent = true,
    },
    actionbars = {
        enabled = true,
        hideGryphons = true,
        hideBarArt = true,
        crimsonHover = true,
        skinXPBar = true,
        showHotkeys = true,
    },
    castbar = {
        enabled = true,
        width = 260,
        height = 22,
        scale = 1.0,
        posY = -175,
        showIcon = true,
        showTime = true,
    },
    cooldowns = {
        enabled = true,
        iconSize = 34,
        maxIcons = 8,
        spacing = 6,
    },
    nameplates = {
        enabled = true,
        width = 112,
        height = 10,
    },
    minimap = {
        enabled = true,
        squareMask = true,
        wheelZoom = true,
        showZone = true,
        showClock = true,
        showCoords = true,
        showAkameButton = true,
    },
    qol = {
        enabled = true,
        autoSellGrey = true,
        autoRepair = true,
        useGuildRepair = false,
        cleanChat = true,
    },
    positions = {},
}

-------------------------------------------------------------------------------
-- Table utilities
-------------------------------------------------------------------------------
local function CopyDefaults(src, dst)
    if type(src) ~= "table" then return dst end
    if type(dst) ~= "table" then dst = {} end
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

local function DeepCopy(src)
    if type(src) ~= "table" then return src end
    local copy = {}
    for k, v in pairs(src) do
        copy[k] = DeepCopy(v)
    end
    return copy
end

function AkameUI:ResetDB()
    AkameUIDB = DeepCopy(self.Defaults)
    self.db = AkameUIDB
end

-------------------------------------------------------------------------------
-- Printing & Formatting helpers
-------------------------------------------------------------------------------
function AkameUI:Print(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffdc2626Akame|r|cffffffffUI|r: " .. tostring(msg))
    end
end

function AkameUI:FormatNumber(val)
    if not val then return "0" end
    if val >= 1000000 then
        return string.format("%.2fM", val / 1000000)
    elseif val >= 10000 then
        return string.format("%.1fk", val / 1000)
    elseif val >= 1000 then
        return string.format("%.2fk", val / 1000)
    end
    return tostring(math.floor(val + 0.5))
end

function AkameUI:FormatMoney(copper)
    copper = math.floor(tonumber(copper) or 0)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then
        return string.format("|cffffd700%dg|r |cffc7c7cf%ds|r |cffeda55f%dc|r", g, s, c)
    elseif s > 0 then
        return string.format("|cffc7c7cf%ds|r |cffeda55f%dc|r", s, c)
    end
    return string.format("|cffeda55f%dc|r", c)
end

function AkameUI:GetStatusBarTexture()
    if self.db and self.db.general and self.db.general.statusbarStyle == "gradient" then
        return self.Media.STATUSBAR_GRADIENT
    end
    return self.Media.STATUSBAR_FLAT
end

-------------------------------------------------------------------------------
-- WoW 3.3.5a Safe Drawing Helpers (NO SetColorTexture, NO BackdropTemplate)
-------------------------------------------------------------------------------
function AkameUI:SetFont(fontString, size, flags, bold)
    if not fontString then return end
    local path = bold and self.Media.FONT_BOLD or self.Media.FONT_REGULAR
    local ok = fontString:SetFont(path, size or 12, flags or "")
    if not ok then
        fontString:SetFont(STANDARD_TEXT_FONT, size or 12, flags or "")
    end
    fontString:SetShadowOffset(1, -1)
    fontString:SetShadowColor(0, 0, 0, 0.85)
end

function AkameUI:CreateSolidTexture(parent, layer, r, g, b, a)
    local tex = parent:CreateTexture(nil, layer or "BACKGROUND")
    tex:SetTexture(self.Media.SOLID)
    tex:SetVertexColor(r or 0.04, g or 0.04, b or 0.06, a or 1)
    return tex
end

function AkameUI:CreateBackdrop(frame, bgColor, borderColor, edgeSize)
    if not frame or not frame.SetBackdrop then return end
    local bg = bgColor or self.Colors.bg
    local bd = borderColor or self.Colors.border
    local edge = edgeSize or 1

    frame:SetBackdrop({
        bgFile   = self.Media.SOLID,
        edgeFile = (edge > 0) and self.Media.SOLID or nil,
        tile     = false,
        tileSize = 0,
        edgeSize = edge,
        insets   = { left = edge, right = edge, top = edge, bottom = edge },
    })
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.96)
    if edge > 0 then
        frame:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1)
    end
end

function AkameUI:CreatePixelBorder(frame, color, thickness, offset)
    if not frame then return nil end
    local c = color or self.Colors.border
    local t = thickness or 1
    local o = offset or 0

    if not frame._akameBorder then
        local b = {}
        b.top    = self:CreateSolidTexture(frame, "OVERLAY", c[1], c[2], c[3], c[4] or 1)
        b.bottom = self:CreateSolidTexture(frame, "OVERLAY", c[1], c[2], c[3], c[4] or 1)
        b.left   = self:CreateSolidTexture(frame, "OVERLAY", c[1], c[2], c[3], c[4] or 1)
        b.right  = self:CreateSolidTexture(frame, "OVERLAY", c[1], c[2], c[3], c[4] or 1)

        b.top:SetPoint("TOPLEFT", frame, "TOPLEFT", -o, o)
        b.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", o, o)
        b.top:SetHeight(t)

        b.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -o, -o)
        b.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", o, -o)
        b.bottom:SetHeight(t)

        b.left:SetPoint("TOPLEFT", frame, "TOPLEFT", -o, o)
        b.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -o, -o)
        b.left:SetWidth(t)

        b.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", o, o)
        b.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", o, -o)
        b.right:SetWidth(t)

        frame._akameBorder = b
    else
        local b = frame._akameBorder
        b.top:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        b.bottom:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        b.left:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        b.right:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    end
    return frame._akameBorder
end

function AkameUI:SetPixelBorderColor(frame, r, g, b, a)
    if not frame or not frame._akameBorder then return end
    local bd = frame._akameBorder
    bd.top:SetVertexColor(r, g, b, a or 1)
    bd.bottom:SetVertexColor(r, g, b, a or 1)
    bd.left:SetVertexColor(r, g, b, a or 1)
    bd.right:SetVertexColor(r, g, b, a or 1)
end

function AkameUI:GetUnitColor(unit)
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        local color = class and RAID_CLASS_COLORS[class]
        if color then
            return color.r, color.g, color.b
        end
    end
    if UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) then
        return 0.55, 0.55, 0.55
    end
    local reaction = UnitReaction(unit, "player")
    if reaction then
        if reaction >= 5 then
            return 0.22, 0.78, 0.35
        elseif reaction == 4 then
            return 0.90, 0.75, 0.20
        else
            return 0.86, 0.19, 0.19
        end
    end
    return 0.863, 0.149, 0.149
end

-------------------------------------------------------------------------------
-- Lightweight 3.3.5a Timer (replaces C_Timer which does not exist in WotLK)
-------------------------------------------------------------------------------
local timerFrame = CreateFrame("Frame")
local pendingTimers = {}

timerFrame:SetScript("OnUpdate", function(self, elapsed)
    local count = #pendingTimers
    if count == 0 then
        self:Hide()
        return
    end
    local i = 1
    while i <= #pendingTimers do
        local t = pendingTimers[i]
        t.remaining = t.remaining - elapsed
        if t.remaining <= 0 then
            table.remove(pendingTimers, i)
            if t.fn then
                pcall(t.fn)
            end
        else
            i = i + 1
        end
    end
end)
timerFrame:Hide()

function AkameUI:Delay(seconds, fn)
    if type(fn) ~= "function" then return end
    table.insert(pendingTimers, { remaining = seconds or 0.1, fn = fn })
    timerFrame:Show()
end

-------------------------------------------------------------------------------
-- Module Registry & Lifecycle
-------------------------------------------------------------------------------
function AkameUI:RegisterModule(name, moduleTable)
    if not name or not moduleTable then return end
    self.Modules[name] = moduleTable
    table.insert(self.ModuleOrder, name)
end

function AkameUI:ApplyGeneralSettings()
    if not self.db or not self.db.general then return end
    if self.db.general.applyUIScale and not InCombatLockdown() then
        local scale = tonumber(self.db.general.uiScale) or 0.85
        if scale < 0.64 then scale = 0.64 end
        if scale > 1.15 then scale = 1.15 end
        SetCVar("useUiScale", 1)
        SetCVar("uiScale", scale)
        UIParent:SetScale(scale)
    end
end

function AkameUI:ApplyAll()
    self:ApplyGeneralSettings()
    for _, name in ipairs(self.ModuleOrder) do
        local mod = self.Modules[name]
        if mod and mod.Apply then
            local ok, err = pcall(mod.Apply, mod)
            if not ok then
                self:Print("|cffff5555Error en modulo " .. name .. ":|r " .. tostring(err))
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Boot Event Frame (Initial Load Fix: VARIABLES_LOADED + PLAYER_ENTERING_WORLD)
-------------------------------------------------------------------------------
local bootFrame = CreateFrame("Frame")
bootFrame:RegisterEvent("ADDON_LOADED")
bootFrame:RegisterEvent("VARIABLES_LOADED")
bootFrame:RegisterEvent("PLAYER_LOGIN")
bootFrame:RegisterEvent("PLAYER_ENTERING_WORLD")

local modulesInitialized = false
local welcomePrinted = false

local function EnsureDB()
    if not AkameUI.db then
        AkameUIDB = CopyDefaults(AkameUI.Defaults, AkameUIDB)
        AkameUI.db = AkameUIDB
    end
end

local function InitAllModules()
    if modulesInitialized then return end
    modulesInitialized = true
    EnsureDB()
    AkameUI:ApplyGeneralSettings()

    for _, name in ipairs(AkameUI.ModuleOrder) do
        local mod = AkameUI.Modules[name]
        if mod and mod.Init then
            local ok, err = pcall(mod.Init, mod)
            if not ok then
                AkameUI:Print("|cffff5555Error al iniciar " .. name .. ":|r " .. tostring(err))
            end
        end
    end
end

bootFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        AkameUIDB = CopyDefaults(AkameUI.Defaults, AkameUIDB)
        AkameUI.db = AkameUIDB
    elseif event == "VARIABLES_LOADED" then
        EnsureDB()
        AkameUI:ApplyGeneralSettings()
    elseif event == "PLAYER_LOGIN" then
        InitAllModules()
        if not welcomePrinted and AkameUI.db and AkameUI.db.general.welcomeMessage then
            welcomePrinted = true
            AkameUI:Print("v" .. AkameUI.Version .. " (" .. AkameUI.Build .. ") cargado. Escribe |cffdc2626/akameui|r, |cffdc2626/akameui move|r o |cffdc2626/eui|r.")
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        InitAllModules()
        -- Apply 100% immediately on world entry so UI matches ReloadUI from second 0
        AkameUI:ApplyAll()
        -- Re-apply shortly after in case Blizzard's UIParent_ManageFramePositions runs post-load
        AkameUI:Delay(0.25, function()
            if not InCombatLockdown() then
                AkameUI:ApplyAll()
            end
        end)
    end
end)
