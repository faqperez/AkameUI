-------------------------------------------------------------------------------
-- AkameUI_Core.lua (v3.1.0 - Full EllesmereUI Suite for WoW 3.3.5a)
-- Core engine, CombatQueue, Spellbook Scanner, Media, Themes, SavedVariables,
-- Mover API, ColorPicker, Profile Import/Export, DualSpec & Update Alert.
-------------------------------------------------------------------------------

local ADDON_NAME = "AkameUI"
local AkameUI = {}
_G[ADDON_NAME] = AkameUI

AkameUI.Version = "3.2.9"
do
    local maj, min, pat = AkameUI.Version:match("(%d+)%.(%d+)%.?(%d*)")
    AkameUI.VersionNum = (tonumber(maj) or 0) * 10000 + (tonumber(min) or 0) * 100 + (tonumber(pat) or 0)
end
AkameUI.Build = "WotLK 3.3.5a"
AkameUI.Modules = {}
AkameUI.ModuleOrder = {}
AkameUI.MoverSpecs = {}
AkameUI.MoverOrder = {}
AkameUI.ClickTargets = {}

-------------------------------------------------------------------------------
-- 1. Media Assets reales del fork de EllesmereUI (TGA power-of-2 + TTF)
-------------------------------------------------------------------------------
local MEDIA_PATH = "Interface\\AddOns\\AkameUI\\media\\"

AkameUI.Media = {
    FONT_REGULAR        = MEDIA_PATH .. "fonts\\EUI_Highway.ttf",
    FONT_BOLD           = MEDIA_PATH .. "fonts\\EUI_Grotesk_Bold.ttf",
    STATUSBAR_FLAT      = MEDIA_PATH .. "statusbar_flat.tga",
    STATUSBAR_GRADIENT  = MEDIA_PATH .. "statusbar_gradient.tga",
    CAST_SPARK          = MEDIA_PATH .. "cast_spark.tga",
    CAST_SHIELD         = MEDIA_PATH .. "cast_shield.tga",
    LOGO_FULL           = MEDIA_PATH .. "akame_logo.tga",
    LOGO_ICON           = MEDIA_PATH .. "akame_icon.tga",
    PANEL_BG            = MEDIA_PATH .. "eui_panel_bg.tga",
    CURSOR_RING         = MEDIA_PATH .. "ring_normal.tga",
    CURSOR_RING_THICK   = MEDIA_PATH .. "ring_thick.tga",
    ROLE_TANK           = MEDIA_PATH .. "role_tank.tga",
    ROLE_HEALER         = MEDIA_PATH .. "role_healer.tga",
    ROLE_DPS            = MEDIA_PATH .. "role_dps.tga",
    MINIMAP_SQUARE_MASK = MEDIA_PATH .. "minimap_square_mask.tga",
    GLOW_DASH_H         = MEDIA_PATH .. "glow_dash_h.tga",
    SOLID               = "Interface\\Buttons\\WHITE8x8",
}

-------------------------------------------------------------------------------
-- 2. Paletas y Temas EllesmereUI + Akame Studio
-------------------------------------------------------------------------------
AkameUI.Themes = {
    crimson = {
        label       = "Akame Carmesi",
        accent      = { 0.863, 0.149, 0.149, 1.00 }, -- #DC2626
        accentHover = { 0.945, 0.275, 0.275, 1.00 },
        accentDim   = { 0.863, 0.149, 0.149, 0.22 },
        hex         = "dc2626",
    },
    emerald = {
        label       = "Esmeralda",
        accent      = { 0.063, 0.725, 0.506, 1.00 }, -- #10B981 (Original EUI)
        accentHover = { 0.204, 0.827, 0.600, 1.00 },
        accentDim   = { 0.063, 0.725, 0.506, 0.22 },
        hex         = "10b981",
    },
    cyan = {
        label       = "Agonia de Escarcha",
        accent      = { 0.220, 0.741, 0.973, 1.00 }, -- #38BDF8
        accentHover = { 0.400, 0.820, 1.000, 1.00 },
        accentDim   = { 0.220, 0.741, 0.973, 0.22 },
        hex         = "38bdf8",
    },
    gold = {
        label       = "Luz Sagrada",
        accent      = { 0.961, 0.620, 0.043, 1.00 }, -- #F59E0B
        accentHover = { 0.984, 0.749, 0.141, 1.00 },
        accentDim   = { 0.961, 0.620, 0.043, 0.22 },
        hex         = "f59e0b",
    },
}

AkameUI.Colors = {
    bg          = { 0.039, 0.039, 0.055, 0.96 }, -- #0A0A0E Obsidian
    panel       = { 0.071, 0.075, 0.102, 0.92 },
    panelLight  = { 0.106, 0.110, 0.149, 0.94 },
    sidebar     = { 0.051, 0.051, 0.075, 0.94 },
    border      = { 0.165, 0.173, 0.220, 1.00 },
    borderDark  = { 0.015, 0.015, 0.025, 1.00 },
    accent      = { 0.863, 0.149, 0.149, 1.00 },
    accentHover = { 0.945, 0.275, 0.275, 1.00 },
    accentDim   = { 0.863, 0.149, 0.149, 0.22 },
    text        = { 0.953, 0.957, 0.973, 1.00 },
    textMuted   = { 0.580, 0.604, 0.667, 1.00 },
    textDark    = { 0.400, 0.420, 0.480, 1.00 },
    barBg       = { 0.055, 0.055, 0.082, 0.94 },
    success     = { 0.133, 0.773, 0.369, 1.00 },
    warning     = { 0.961, 0.620, 0.043, 1.00 },
    danger      = { 0.937, 0.267, 0.267, 1.00 },
    accentHex   = "dc2626",
}

function AkameUI:RefreshTheme()
    local g = self.db and self.db.general
    local key = (g and g.theme) or "crimson"
    if key == "custom" and g and g.customAccent then
        local c = g.customAccent
        local r, gr, b = c[1] or 0.86, c[2] or 0.15, c[3] or 0.15
        self.Colors.accent = { r, gr, b, 1 }
        self.Colors.accentHover = { math.min(1, r + 0.12), math.min(1, gr + 0.12), math.min(1, b + 0.12), 1 }
        self.Colors.accentDim = { r, gr, b, 0.22 }
        self.Colors.accentHex = string.format("%02x%02x%02x", math.floor(r * 255), math.floor(gr * 255), math.floor(b * 255))
        return
    end
    local preset = self.Themes[key] or self.Themes.crimson
    self.Colors.accent = { preset.accent[1], preset.accent[2], preset.accent[3], 1 }
    self.Colors.accentHover = { preset.accentHover[1], preset.accentHover[2], preset.accentHover[3], 1 }
    self.Colors.accentDim = { preset.accentDim[1], preset.accentDim[2], preset.accentDim[3], 0.22 }
    self.Colors.accentHex = preset.hex
end

-------------------------------------------------------------------------------
-- 3. CombatQueue (estilo EllesmereUI AGENTS.md: diferir operaciones seguras)
-------------------------------------------------------------------------------
local combatQueue = {}
local combatOrder = {}
local inCombat = false

AkameUI.CombatQueue = {}

function AkameUI.CombatQueue:Defer(key, fn)
    if type(fn) ~= "function" then return end
    if not InCombatLockdown() and not inCombat then
        local ok, err = pcall(fn)
        if not ok then
            AkameUI:PrintError("CombatQueue(" .. tostring(key) .. "): " .. tostring(err))
        end
        return
    end
    local k = tostring(key or fn)
    if not combatQueue[k] then
        table.insert(combatOrder, k)
    end
    combatQueue[k] = fn
end

function AkameUI.CombatQueue:Flush()
    if InCombatLockdown() then return end
    for i = 1, #combatOrder do
        local k = combatOrder[i]
        local fn = combatQueue[k]
        combatQueue[k] = nil
        if fn then
            local ok, err = pcall(fn)
            if not ok then
                AkameUI:PrintError("CombatQueue(" .. tostring(k) .. "): " .. tostring(err))
            end
        end
    end
    wipe(combatOrder)
end

local combatWatcher = CreateFrame("Frame")
combatWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
combatWatcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
    else
        inCombat = false
        AkameUI.CombatQueue:Flush()
    end
end)

-------------------------------------------------------------------------------
-- 4. Esquema Completo de SavedVariables (AkameUIDB - 14 Módulos)
-------------------------------------------------------------------------------
AkameUI.Defaults = {
    general = {
        theme          = "crimson",
        customAccent   = { 0.863, 0.149, 0.149 },
        barTexture     = "flat", -- "flat" | "gradient"
        uiScaleEnabled = true,
        uiScale        = 0.85,
        fontScale      = 1.00,
        setupDone      = false,
        welcomeMsg     = true,
    },
    unitframes = {
        enabled          = true,
        classColorHealth = true,
        showPercent      = true,
        showPortraits    = true, -- icono de clase / retrato 2D cuadrado
        showAuras        = true,
        targetBuffs      = 8,
        targetDebuffs    = 16,
        playerWidth      = 220,
        playerHeight     = 44,
        targetWidth      = 220,
        targetHeight     = 44,
        totWidth         = 126,
        totHeight        = 30,
        focusWidth       = 176,
        focusHeight      = 36,
        petWidth         = 126,
        petHeight        = 28,
        bossWidth        = 186,
        bossHeight       = 36,
        powerHeight      = 8,
        castbarPlayer    = true,
        castbarTarget    = true,
        castbarFocus     = true,
        castWidth        = 250,
        castHeight       = 24,
        targetCastWidth  = 220,
        targetCastHeight = 20,
        latencyBar       = true,
    },
    groupframes = {
        enabled         = true,
        partyEnabled    = true,
        raidEnabled     = true,
        partyWidth      = 168,
        partyHeight     = 38,
        raidWidth       = 82,
        raidHeight      = 38,
        raidCols        = 5,
        rangeAlpha      = 0.42,
        showRoleIcons   = true,
        showDispellable = true,
        showPower       = true,
        previewMode     = false,
    },
    actionbars = {
        enabled       = true,
        hideGryphons  = true,
        showHotkeys   = true,
        shortenKeys   = true,
        showMacros    = false,
        rangeTint      = true,
        cooldownText   = true,
        showEmptySlots = true,
        bars = {
            bar1      = { enabled = true, size = 36, spacing = 4, perRow = 12, fadeMode = "always", fadeAlpha = 0.25 },
            bar2      = { enabled = true, size = 36, spacing = 4, perRow = 12, fadeMode = "always", fadeAlpha = 0.25 },
            bar3      = { enabled = true, size = 34, spacing = 4, perRow = 12, fadeMode = "always", fadeAlpha = 0.25 },
            bar4      = { enabled = true, size = 32, spacing = 4, perRow = 1,  fadeMode = "mouseover", fadeAlpha = 0.15 },
            bar5      = { enabled = true, size = 32, spacing = 4, perRow = 1,  fadeMode = "mouseover", fadeAlpha = 0.15 },
            pet       = { enabled = true, size = 28, spacing = 4, perRow = 10, fadeMode = "always", fadeAlpha = 0.25 },
            stance    = { enabled = true, size = 30, spacing = 4, perRow = 10, fadeMode = "always", fadeAlpha = 0.25 },
            micromenu = { enabled = true, size = 24, spacing = 2, perRow = 10, fadeMode = "mouseover", fadeAlpha = 0.20 },
            bags      = { enabled = false, size = 28, spacing = 3, perRow = 5, fadeMode = "mouseover", fadeAlpha = 0.20 },
        },
    },
    resourcebars = {
        enabled              = true,
        primaryEnabled       = true,
        width                = 250,
        height               = 15,
        textFormat           = "both", -- "cur" | "curmax" | "pct" | "both" | "none"
        showFiveSecSpark     = true,
        showTicks            = true,
        classResourceEnabled = true,
        druidManaEnabled     = true,
        swingTimerEnabled    = false,
        gcdBarEnabled        = false,
        customPowerColors    = false,
        powerColors = {
            MANA        = { 0.18, 0.52, 0.96 },
            RAGE        = { 0.90, 0.20, 0.22 },
            ENERGY      = { 0.96, 0.82, 0.18 },
            RUNIC_POWER = { 0.00, 0.82, 1.00 },
            FOCUS       = { 1.00, 0.52, 0.22 },
        },
    },
    nameplates = {
        enabled            = true,
        width              = 136,
        height             = 13,
        castHeight         = 11,
        targetScale        = 1.15,
        nonTargetAlpha     = 0.78,
        showDebuffs        = true,
        showQuestIcon      = true,
        showLevel          = true,
        showPercent        = true,
        showTargetArrows   = true,
        classColorPlayers  = true,
        detectCasters      = true,
        threatMode         = "auto", -- "off" | "auto" | "tank" | "dps"
        executeEnabled     = true,
        executePct         = 20,
        colors = {
            hostile           = { 0.88, 0.18, 0.22 }, -- Rojo hostil
            caster            = { 0.68, 0.32, 0.96 }, -- Violeta caster/prioridad
            elite             = { 0.96, 0.52, 0.12 }, -- Naranja/Oro elite/jefe
            neutral           = { 0.95, 0.76, 0.16 }, -- Amarillo neutral
            friendly          = { 0.16, 0.78, 0.38 }, -- Verde amistoso
            tapped            = { 0.50, 0.52, 0.56 }, -- Gris reclamado
            execute           = { 1.00, 0.12, 0.45 }, -- Rosa/Carmesí execute <20%
            tankAggro         = { 0.15, 0.82, 0.42 }, -- Verde tienes agro (Tank)
            tankLosing        = { 0.96, 0.60, 0.10 }, -- Ámbar transición agro
            tankNoAggro       = { 0.92, 0.18, 0.22 }, -- Rojo sin agro
            castInterruptible = { 0.98, 0.76, 0.12 }, -- Dorado brillante ¡CORTAR!
            castUninterruptible = { 0.48, 0.50, 0.56 }, -- Acero bloqueado INMUNE
        },
    },
    cooldowns = {
        enabled            = true,
        iconSize           = 34,
        maxIcons           = 8,
        showTrinkets       = true,
        procGlow           = true,
        kickTrackerEnabled = true,
        kickWidth          = 175,
        kickShowMode       = "combat_group", -- "combat_group" | "group" | "always"
        kickIncludeStuns   = false,
    },
    minimap = {
        enabled             = true,
        size                = 156,
        showCoords          = true,
        showClock           = true,
        showZone            = true,
        wheelZoom           = true,
        buttonDrawerEnabled = true, -- Agrupar botones de addons en 1 solo botón acorde al mapa
        drawerCols          = 4,
        drawerBtnSize       = 26,
    },
    worldmap = {
        movable      = true,
        wheelZoom    = true,
        autoWindowed = true,
        scale        = 1.0,
        miniScale    = 0.90,
        pos          = nil,
    },
    bags = {
        enabled           = true,
        cols              = 10,
        bankCols          = 14,
        slotSize          = 36,
        showItemLevel     = true,
        showQualityBorder = true,
    },
    buffreminders = {
        enabled           = true,
        skinPlayerAuras   = true,
        showReminders     = true,
        reminderSize      = 36,
        hideInCombat      = true,
        onlyInCombatGroup = false,
    },
    chat = {
        enabled          = true,
        backdropAlpha    = 0.82,
        fontSize         = 12,
        classColorNames  = true,
        cleanPlayerNames = true,
        shortChannels    = true,
        clickableURLs    = true,
        copyButton       = true,
        timestamps       = false,
    },
    databars = {
        enabled        = true,
        xpRepEnabled   = true,
        xpWidth        = 456,
        xpHeight       = 10,
        infoBarEnabled = true,
        infoWidth      = 456,
        showFPS        = true,
        showMS         = true,
        showDurability = true,
        showGold       = true,
        showBags       = true,
        showFriends    = true,
        showGuild      = true,
    },
    meters = {
        enabled         = true,
        visible         = false,
        mode            = "dps", -- "dps" | "damage" | "hps" | "threat"
        width           = 230,
        height          = 175,
        autoResetCombat = true,
    },
    qol = {
        enabled           = true,
        autoRepair        = true,
        guildRepair       = true,
        autoSellGrays     = true,
        fastLoot          = true,
        skinTooltips      = true,
        tooltipShowIDs    = true,
        tooltipShowToT    = true,
        tooltipCursor     = false,
        skinQuestTracker      = true,
        questTrackerBg        = true,
        questTrackerAlpha     = 0.62,
        questTrackerWidth     = 242,
        questTrackerFontSize  = 10.5,
        cursorRingEnabled = false,
        cursorRingGCD     = true,
        cursorRingSize    = 36,
        mapCoords         = true,
        mapFadeMoving     = true,
    },
    extras = {
        skinBlizzard   = true,
        quickdraw      = true,
        instanceTimer  = true,
        socialPopup    = true,
        mailContacts   = true,
        dualSpecSwitch = false,
        spec1Preset    = "dps",
        spec2Preset    = "healer",
    },
    positions = {},
    goldLedger = {},
}

-------------------------------------------------------------------------------
-- 5. Utilidades Visuales, Fuentes, Backdrops y ColorPicker
-------------------------------------------------------------------------------
local function DeepCopy(src)
    if type(src) ~= "table" then return src end
    local out = {}
    for k, v in pairs(src) do
        out[k] = DeepCopy(v)
    end
    return out
end

local function MergeDefaults(dst, defaults)
    if type(dst) ~= "table" then dst = {} end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            dst[k] = MergeDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

AkameUI.DeepCopy = DeepCopy

function AkameUI:Print(msg)
    local hex = self.Colors.accentHex or "dc2626"
    DEFAULT_CHAT_FRAME:AddMessage("|cff" .. hex .. "Akame|r|cffffffffUI|r: " .. tostring(msg))
end

function AkameUI:PrintError(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffef4444AkameUI [Error]|r: " .. tostring(msg))
end

function AkameUI:GetStatusBarTexture()
    if self.db and self.db.general and self.db.general.barTexture == "gradient" then
        return "Interface\\TargetingFrame\\UI-StatusBar"
    end
    return "Interface\\Buttons\\WHITE8x8"
end

function AkameUI:SetFont(fontString, size, flags, bold)
    if not fontString or not fontString.SetFont then return end
    local scale = (self.db and self.db.general and self.db.general.fontScale) or 1.0
    local finalSize = math.max(7, math.floor((size or 12) * scale + 0.5))
    local fontPath = bold and self.Media.FONT_BOLD or self.Media.FONT_REGULAR
    local ok = fontString:SetFont(fontPath, finalSize, flags or "")
    if not ok then
        fontString:SetFont("Fonts\\FRIZQT__.TTF", finalSize, flags or "")
    end
end

function AkameUI:CreateSolidTexture(parent, layer, r, g, b, a)
    local tex = parent:CreateTexture(nil, layer or "BACKGROUND")
    tex:SetTexture(self.Media.SOLID)
    tex:SetVertexColor(r or 0, g or 0, b or 0, a == nil and 1 or a)
    return tex
end

function AkameUI:CreateBackdrop(frame, bgColor, borderColor, edgeSize)
    if not frame or not frame.SetBackdrop then return end
    local bg = bgColor or self.Colors.bg
    local bd = borderColor or self.Colors.border
    local es = edgeSize or 1
    frame:SetBackdrop({
        bgFile   = self.Media.SOLID,
        edgeFile = self.Media.SOLID,
        tile     = false,
        tileSize = 0,
        edgeSize = es,
        insets   = { left = es, right = es, top = es, bottom = es },
    })
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.95)
    frame:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1.0)
end

function AkameUI:SkinIcon(tex)
    if tex and tex.SetTexCoord then
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
end

function AkameUI:FormatNumber(v)
    if not v then return "0" end
    if v >= 1000000 then
        return string.format("%.1fM", v / 1000000)
    elseif v >= 10000 then
        return string.format("%.1fk", v / 1000)
    end
    return tostring(math.floor(v + 0.5))
end

function AkameUI:FormatTime(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 3600 then
        return string.format("%dh", math.ceil(sec / 3600))
    elseif sec >= 60 then
        return string.format("%dm", math.ceil(sec / 60))
    elseif sec >= 5 then
        return string.format("%d", math.floor(sec + 0.5))
    end
    return string.format("%.1f", sec)
end

function AkameUI:GetUnitColor(unit)
    if unit and UnitExists(unit) then
        if UnitIsPlayer(unit) then
            local _, classFile = UnitClass(unit)
            local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
            if c then return c.r, c.g, c.b end
        else
            if UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) then
                return 0.52, 0.52, 0.56
            end
            local reaction = UnitReaction(unit, "player")
            if reaction then
                if reaction >= 5 then return 0.16, 0.78, 0.38 end
                if reaction == 4 then return 0.95, 0.76, 0.16 end
                return 0.88, 0.18, 0.22
            end
        end
    end
    return 0.20, 0.75, 0.35
end

function AkameUI:OpenColorPicker(colorTbl, onChanged)
    if not ColorPickerFrame or type(colorTbl) ~= "table" then return end
    local prevR, prevG, prevB = colorTbl[1] or 1, colorTbl[2] or 1, colorTbl[3] or 1

    ColorPickerFrame:Hide()
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame.func = function()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        colorTbl[1], colorTbl[2], colorTbl[3] = r, g, b
        if onChanged then onChanged(r, g, b) end
    end
    ColorPickerFrame.cancelFunc = function()
        colorTbl[1], colorTbl[2], colorTbl[3] = prevR, prevG, prevB
        if onChanged then onChanged(prevR, prevG, prevB) end
    end
    ColorPickerFrame:SetColorRGB(prevR, prevG, prevB)
    ColorPickerFrame:Show()
end

-------------------------------------------------------------------------------
-- 6. Registro Unificado de Movers (Unlock Mode) y Click-to-Edit
-------------------------------------------------------------------------------
-- spec = { key, label, frame, width, height, defaultPoint, defaultX, defaultY, tab, onPreview, onMove }
function AkameUI:RegisterMover(spec)
    if not spec or not spec.key then return end
    if not self.MoverSpecs[spec.key] then
        table.insert(self.MoverOrder, spec.key)
    end
    self.MoverSpecs[spec.key] = spec
    if spec.frame and spec.tab then
        self:RegisterClickTarget(spec.frame, spec.tab, spec.label)
    end
    self:ApplyMoverPosition(spec.key)
end

function AkameUI:GetMoverPosition(key)
    local spec = self.MoverSpecs[key]
    local saved = self.db and self.db.positions and self.db.positions[key]
    if saved and saved.point then
        return saved.point, saved.x or 0, saved.y or 0, saved.scale or 1.0
    end
    if spec then
        return spec.defaultPoint or "CENTER", spec.defaultX or 0, spec.defaultY or 0, 1.0
    end
    return "CENTER", 0, 0, 1.0
end

function AkameUI:ApplyMoverPosition(key)
    local spec = self.MoverSpecs[key]
    if not spec then return end
    self.CombatQueue:Defer("mover_" .. key, function()
        local point, x, y, scale = self:GetMoverPosition(key)
        local target = spec.getFrame and spec.getFrame() or spec.frame
        if target then
            if target.SetMovable then target:SetMovable(true) end
            if scale and scale > 0.4 and scale <= 2.5 and target.SetScale then
                target:SetScale(scale)
            end
            target:ClearAllPoints()
            target:SetPoint(point, UIParent, point, x, y)
        end
        if spec.onMove then
            spec.onMove(point, x, y, scale)
        end
    end)
end

function AkameUI:ApplyAllMovers()
    for _, key in ipairs(self.MoverOrder) do
        self:ApplyMoverPosition(key)
    end
end

function AkameUI:RegisterClickTarget(frame, tabKey, label)
    if not frame or not tabKey then return end
    self.ClickTargets[frame] = { frame = frame, tab = tabKey, label = label or tabKey }
end

-------------------------------------------------------------------------------
-- 7. Presets de Layout y Perfiles Import/Export (estilo EllesmereUI / Wago)
-------------------------------------------------------------------------------
function AkameUI:ApplyLayoutPreset(preset)
    if not self.db then return end
    self.db.positions = self.db.positions or {}
    local p = self.db.positions
    if preset == "healer" then
        p.Player      = { point = "CENTER", x = -270, y = -135, scale = 1 }
        p.Target      = { point = "CENTER", x =  270, y = -135, scale = 1 }
        p.ToT         = { point = "CENTER", x =  380, y = -180, scale = 1 }
        p.Party       = { point = "CENTER", x =    0, y = -115, scale = 1 }
        p.Raid        = { point = "CENTER", x =    0, y = -110, scale = 1 }
        p.ResourceBar = { point = "CENTER", x =    0, y = -205, scale = 1 }
        p.Cooldowns   = { point = "CENTER", x =    0, y = -240, scale = 1 }
        p.PlayerCast  = { point = "CENTER", x =    0, y = -275, scale = 1 }
    elseif preset == "compact" then
        p.Player      = { point = "CENTER", x = -205, y = -155, scale = 0.95 }
        p.Target      = { point = "CENTER", x =  205, y = -155, scale = 0.95 }
        p.ToT         = { point = "CENTER", x =  315, y = -155, scale = 0.95 }
        p.ResourceBar = { point = "CENTER", x =    0, y = -155, scale = 1 }
        p.Cooldowns   = { point = "CENTER", x =    0, y = -120, scale = 1 }
        p.PlayerCast  = { point = "CENTER", x =    0, y = -190, scale = 1 }
    else -- "dps" (Ellesmere Default)
        wipe(p)
    end
    self:ApplyAll()
    self:ApplyAllMovers()
    self:Print("Preset de diseño aplicado: |cff22c55e" .. tostring(preset):upper() .. "|r.")
end

local function SerializeVal(v)
    local t = type(v)
    if t == "number" then
        return tostring(math.floor(v * 1000 + 0.5) / 1000)
    elseif t == "boolean" then
        return v and "true" or "false"
    elseif t == "string" then
        return string.format("%q", v:gsub("|", ""))
    elseif t == "table" then
        local parts = {}
        for k, sub in pairs(v) do
            if k ~= "goldLedger" then
                local ks
                if type(k) == "number" then
                    ks = "[" .. k .. "]"
                elseif type(k) == "string" and k:match("^[%a_][%w_]*$") then
                    ks = k
                else
                    ks = string.format("[%q]", tostring(k))
                end
                table.insert(parts, ks .. "=" .. SerializeVal(sub))
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "nil"
end

function AkameUI:ExportProfileString()
    if not self.db then return "" end
    local snap = {
        general      = self.db.general,
        unitframes   = self.db.unitframes,
        groupframes  = self.db.groupframes,
        actionbars   = self.db.actionbars,
        resourcebars = self.db.resourcebars,
        nameplates   = self.db.nameplates,
        minimap      = self.db.minimap,
        positions    = self.db.positions,
    }
    return "AKAMEUI3:" .. SerializeVal(snap)
end

function AkameUI:ImportProfileString(raw)
    if type(raw) ~= "string" then return false, "Texto vacio" end
    local clean = raw:gsub("^%s+", ""):gsub("%s+$", "")
    local body = clean:match("^AKAMEUI3:(.+)$")
    if not body or body:find("function", 1, true) or body:find("%(", 1, false) then
        return false, "Formato de perfil invalido o inseguro"
    end
    local fn, err = loadstring("return " .. body)
    if not fn then return false, tostring(err) end
    setfenv(fn, {})
    local ok, parsed = pcall(fn)
    if not ok or type(parsed) ~= "table" then
        return false, "No se pudo decodificar el perfil"
    end
    for k, tbl in pairs(parsed) do
        if type(tbl) == "table" and self.Defaults[k] ~= nil then
            if k == "Boolean" then -- noop
            elseif k == "positions" then
                self.db.positions = tbl
            else
                self.db[k] = MergeDefaults(tbl, self.Defaults[k])
            end
        end
    end
    self:RefreshTheme()
    self:ApplyAll()
    self:ApplyAllMovers()
    return true
end

-------------------------------------------------------------------------------
-- 8. Sistema de Alerta de Nueva Versión de AkameUI (In-Game Banner)
-------------------------------------------------------------------------------
local updateBannerShown = false

local function ParseVer(v)
    if type(v) ~= "string" then return 0 end
    local maj, min, pat = v:match("(%d+)%.(%d+)%.?(%d*)")
    if not maj then return 0 end
    return (tonumber(maj) or 0) * 10000 + (tonumber(min) or 0) * 100 + (tonumber(pat) or 0)
end

AkameUI.ParseVersion = ParseVer

function AkameUI:TriggerUpdateAlert(remoteVer)
    if updateBannerShown then return end
    local rNum = ParseVer(remoteVer)
    if rNum <= self.VersionNum then return end
    updateBannerShown = true

    self:Print("|cfff59e0b¡Actualización disponible!|r Tienes |cffff5555v" .. self.Version .. "|r y la versión actual del servidor es |cff22c55ev" .. tostring(remoteVer) .. "|r. Actualiza desde |cffffffffAkame Launcher > Addons|r.")

    local b = CreateFrame("Frame", "AkameUI_UpdateAlertBanner", UIParent)
    b:SetSize(470, 54)
    b:SetPoint("TOP", UIParent, "TOP", 0, -58)
    b:SetFrameStrata("DIALOG")
    self:CreateBackdrop(b, self.Colors.bg, self.Colors.warning, 1)

    local title = b:CreateFontString(nil, "OVERLAY")
    self:SetFont(title, 12, "OUTLINE", true)
    title:SetPoint("TOPLEFT", b, "TOPLEFT", 14, -10)
    title:SetText("|cfff59e0bACTUALIZACION DE AKAMEUI DISPONIBLE|r  |cff22c55ev" .. tostring(remoteVer) .. "|r")

    local sub = b:CreateFontString(nil, "OVERLAY")
    self:SetFont(sub, 10, "", false)
    sub:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 14, 10)
    sub:SetTextColor(0.82, 0.84, 0.90)
    sub:SetText("Tienes instalada v" .. self.Version .. ". Abre Akame Launcher > Addons para actualizar en 1 clic.")

    local close = CreateFrame("Button", nil, b)
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", b, "TOPRIGHT", -6, -6)
    self:CreateBackdrop(close, self.Colors.panel, self.Colors.border, 1)
    local xfs = close:CreateFontString(nil, "OVERLAY")
    self:SetFont(xfs, 11, "", true)
    xfs:SetPoint("CENTER", 0, 0)
    xfs:SetText("X")
    close:SetScript("OnClick", function() b:Hide() end)
end

-------------------------------------------------------------------------------
-- 9. Registro y Ciclo de Vida de Módulos
-------------------------------------------------------------------------------
function AkameUI:RegisterModule(name, mod)
    if not self.Modules[name] then
        table.insert(self.ModuleOrder, name)
    end
    self.Modules[name] = mod
end

function AkameUI:ApplyGlobalScale()
    if not self.db or not self.db.general then return end
    if self.db.general.uiScaleEnabled then
        self.CombatQueue:Defer("uiscale", function()
            local s = tonumber(self.db.general.uiScale) or 0.85
            if s < 0.64 then s = 0.64 elseif s > 1.15 then s = 1.15 end
            SetCVar("useUiScale", "1")
            SetCVar("uiScale", tostring(s))
            UIParent:SetScale(s)
        end)
    end
end

function AkameUI:ApplyAll()
    self:RefreshTheme()
    self:ApplyGlobalScale()
    for _, name in ipairs(self.ModuleOrder) do
        local mod = self.Modules[name]
        if mod and mod.Apply then
            local ok, err = pcall(mod.Apply, mod)
            if not ok then
                self:PrintError("Modulo " .. name .. ": " .. tostring(err))
            end
        end
    end
end

function AkameUI:ResetToDefaults()
    _G.AkameUIDB = DeepCopy(self.Defaults)
    self.db = _G.AkameUIDB
    self:RefreshTheme()
    self:ApplyAll()
    self:ApplyAllMovers()
    self:Print("Configuracion restaurada a los valores predeterminados de AkameUI v3.0.")
end

-------------------------------------------------------------------------------
-- 9b. Escáner Real del Libro de Hechizos (Spellbook 3.3.5a + Mascota)
-- Evita mostrar Cortes, Bendiciones o Recursos de skills NO aprendidos aún.
-------------------------------------------------------------------------------
AkameUI.KnownSpellsByID = {}
AkameUI.KnownSpellsByName = {}
local spellbookScanned = false

function AkameUI:ScanSpellbook()
    wipe(self.KnownSpellsByID)
    wipe(self.KnownSpellsByName)
    spellbookScanned = true

    local tabs = GetNumSpellTabs and GetNumSpellTabs() or 0
    for tab = 1, tabs do
        local _, _, offset, numSpells = GetSpellTabInfo(tab)
        if offset and numSpells then
            for s = offset + 1, offset + numSpells do
                local sName, sRank = GetSpellName(s, BOOKTYPE_SPELL)
                if sName and sName ~= "" then
                    local tex = GetSpellTexture and GetSpellTexture(s, BOOKTYPE_SPELL)
                    local link = GetSpellLink and GetSpellLink(s, BOOKTYPE_SPELL)
                    local spId = link and tonumber(link:match("spell:(%d+)")) or nil
                    local rec = { name = sName, rank = sRank, icon = tex, id = spId, slot = s, book = BOOKTYPE_SPELL }
                    self.KnownSpellsByName[sName:lower()] = rec
                    if spId then self.KnownSpellsByID[spId] = rec end
                end
            end
        end
    end

    local petBook = _G.BOOKTYPE_PET or "pet"
    local numPet = HasPetSpells and HasPetSpells() or 0
    if type(numPet) == "number" and numPet > 0 then
        for s = 1, numPet do
            local sName, sRank = GetSpellName(s, petBook)
            if sName and sName ~= "" then
                local tex = GetSpellTexture and GetSpellTexture(s, petBook)
                local link = GetSpellLink and GetSpellLink(s, petBook)
                local spId = link and tonumber(link:match("spell:(%d+)")) or nil
                local rec = { name = sName, rank = sRank, icon = tex, id = spId, slot = s, book = petBook, isPet = true }
                self.KnownSpellsByName[sName:lower()] = rec
                if spId then self.KnownSpellsByID[spId] = rec end
            end
        end
    end
end

function AkameUI:PlayerKnowsSpell(spellId)
    if not spellId then return false, nil end
    if not spellbookScanned then self:ScanSpellbook() end

    if self.KnownSpellsByID[spellId] then
        return true, self.KnownSpellsByID[spellId]
    end
    if IsSpellKnown and IsSpellKnown(spellId) then
        local nm, _, ic = GetSpellInfo and GetSpellInfo(spellId)
        return true, { name = nm or tostring(spellId), icon = ic, id = spellId }
    end
    if GetSpellInfo then
        local nm, _, ic = GetSpellInfo(spellId)
        if nm and nm ~= "" then
            local rec = self.KnownSpellsByName[nm:lower()]
            if rec then
                return true, { name = rec.name, icon = rec.icon or ic, id = rec.id or spellId }
            end
        end
    end
    return false, nil
end

function AkameUI:PlayerKnowsAnySpell(spellIds)
    if type(spellIds) ~= "table" then return false, nil end
    for i = 1, #spellIds do
        local ok, rec = self:PlayerKnowsSpell(spellIds[i])
        if ok then return true, rec end
    end
    return false, nil
end

-------------------------------------------------------------------------------
-- 10. Bootstrap y Slash Commands (/akameui, /aui, /eui, /unlock, /euiedit, /kb, /quickdraw)
-------------------------------------------------------------------------------
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:RegisterEvent("SPELLS_CHANGED")
loader:RegisterEvent("LEARNED_SPELL_IN_TAB")
loader:RegisterEvent("UNIT_PET")
loader:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
loader:RegisterEvent("CHAT_MSG_ADDON")

loader:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        _G.AkameUIDB = MergeDefaults(_G.AkameUIDB or {}, AkameUI.Defaults)
        AkameUI.db = _G.AkameUIDB
        if not AkameUI.db._migrated311 then
            AkameUI.db._migrated311 = true
            if AkameUI.db.actionbars then
                AkameUI.db.actionbars.showEmptySlots = true
            end
        end
        AkameUI:RefreshTheme()

        --Registrar oro del personaje en Gold Ledger
        local realm = GetRealmName() or "Akame"
        local pname = UnitName("player")
        if pname then
            AkameUI.db.goldLedger[realm] = AkameUI.db.goldLedger[realm] or {}
        end

        for _, name in ipairs(AkameUI.ModuleOrder) do
            local mod = AkameUI.Modules[name]
            if mod and mod.Init then
                local ok, err = pcall(mod.Init, mod)
                if not ok then
                    AkameUI:PrintError("Init " .. name .. ": " .. tostring(err))
                end
            end
        end
    elseif event == "PLAYER_LOGIN" then
        AkameUI:ScanSpellbook()
        -- Auto-corregir solapamiento heredado de QuestTracker con el Minimapa
        if AkameUI.db and AkameUI.db.positions and AkameUI.db.positions.QuestTracker then
            local qp = AkameUI.db.positions.QuestTracker
            if qp.point == "TOPRIGHT" and qp.y and qp.y > -240 then
                qp.y = -255
            end
        end
        AkameUI:ApplyGlobalScale()
        AkameUI:ApplyAll()
        AkameUI:ApplyAllMovers()

        -- Guardar oro actual en Gold Ledger
        local realm = GetRealmName() or "Akame"
        local pname = UnitName("player")
        local _, classFile = UnitClass("player")
        if pname and AkameUI.db then
            AkameUI.db.goldLedger[realm] = AkameUI.db.goldLedger[realm] or {}
            AkameUI.db.goldLedger[realm][pname] = {
                money = GetMoney() or 0,
                class = classFile or "WARRIOR",
            }
        end

        -- Verificar versión contra AkameCore (que siempre se auto-actualiza con el parche)
        if _G.AkameCore and _G.AkameCore.LatestAkameUIVersion then
            AkameUI:TriggerUpdateAlert(_G.AkameCore.LatestAkameUIVersion)
        end

        -- Broadcast de versión entre jugadores de hermandad / grupo
        if IsInGuild() then
            pcall(SendAddonMessage, "AKAMEUI_VER", AkameUI.Version, "GUILD")
        end

        if AkameUI.db and AkameUI.db.general and AkameUI.db.general.welcomeMsg then
            AkameUI:Print("v" .. AkameUI.Version .. " (Suite Completa 3.3.5a) activa. Usa |cff" .. AkameUI.Colors.accentHex .. "/aui|r, |cff" .. AkameUI.Colors.accentHex .. "/unlock|r, |cff" .. AkameUI.Colors.accentHex .. "/auiedit|r o |cff" .. AkameUI.Colors.accentHex .. "/kb|r.")
        end

        -- Abrir asistente rápido en la primera instalación si aún no se completó
        if AkameUI.db and not AkameUI.db.general.setupDone and AkameUI.ShowSetupWizard then
            AkameUI:ShowSetupWizard()
        end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or (event == "UNIT_PET" and arg1 == "player") then
        if event == "PLAYER_ENTERING_WORLD" and _G.AkameCore and _G.AkameCore.LatestAkameUIVersion then
            AkameUI:TriggerUpdateAlert(_G.AkameCore.LatestAkameUIVersion)
        end
        AkameUI:ScanSpellbook()
        for _, mName in ipairs({ "Cooldowns", "BuffReminders", "ResourceBars" }) do
            local m = AkameUI.Modules[mName]
            if m and m.Apply then pcall(m.Apply, m) end
        end
    elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
        AkameUI:ScanSpellbook()
        if AkameUI.db and AkameUI.db.extras and AkameUI.db.extras.dualSpecSwitch and GetActiveTalentGroup then
            local grp = GetActiveTalentGroup() or 1
            local preset = (grp == 2) and (AkameUI.db.extras.spec2Preset or "healer") or (AkameUI.db.extras.spec1Preset or "dps")
            AkameUI:ApplyLayoutPreset(preset)
        else
            AkameUI:ApplyAll()
        end
    elseif event == "CHAT_MSG_ADDON" then
        if arg1 == "AKAMEUI_VER" and arg2 then
            AkameUI:TriggerUpdateAlert(arg2)
        elseif arg1 == "AKAME_API" and type(arg2) == "string" then
            local ver = arg2:match("^AKAMEUI_LATEST|([%d%.]+)")
            if ver then
                AkameUI:TriggerUpdateAlert(ver)
            end
        end
    end
end)

SLASH_AKAMEUI1 = "/akameui"
SLASH_AKAMEUI2 = "/aui"
SlashCmdList["AKAMEUI"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "reset" then
        AkameUI:ResetToDefaults()
    elseif msg == "move" or msg == "unlock" or msg == "edit" then
        if AkameUI.ToggleEditMode then AkameUI:ToggleEditMode() end
    elseif msg == "click" or msg == "inspect" then
        if AkameUI.ToggleClickToEdit then AkameUI:ToggleClickToEdit() end
    elseif msg == "kb" or msg == "keybind" then
        if AkameUI.ToggleQuickKeybind then AkameUI:ToggleQuickKeybind() end
    elseif msg == "dps" or msg == "meter" then
        if AkameUI.ToggleMeter then AkameUI:ToggleMeter() end
    elseif msg == "wizard" or msg == "setup" then
        if AkameUI.ShowSetupWizard then AkameUI:ShowSetupWizard() end
    elseif msg == "qd" or msg == "quickdraw" then
        if AkameUI.ToggleQuickdraw then AkameUI:ToggleQuickdraw() end
    elseif msg == "testupdate" then
        updateBannerShown = false
        AkameUI:TriggerUpdateAlert("9.9.9")
    else
        if AkameUI.ToggleOptions then AkameUI:ToggleOptions() end
    end
end

SLASH_AKAMEUNLOCK1 = "/unlock"
SlashCmdList["AKAMEUNLOCK"] = function()
    if AkameUI.ToggleEditMode then AkameUI:ToggleEditMode() end
end

SLASH_AKAMECLICKEDIT1 = "/auiedit"
SlashCmdList["AKAMECLICKEDIT"] = function()
    if AkameUI.ToggleClickToEdit then AkameUI:ToggleClickToEdit() end
end

SLASH_AKAMEKB1 = "/kb"
SlashCmdList["AKAMEKB"] = function()
    if AkameUI.ToggleQuickKeybind then AkameUI:ToggleQuickKeybind() end
end
