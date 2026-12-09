-------------------------------------------------------------------------------
-- AkameUI_Options.lua
-- Professional 2-column EllesmereUI-style options panel for WoW 3.3.5a.
-- Slash commands: /akameui, /aui, /eui
-- Features official Akame logo header (akame_logo.tga), left category sidebar,
-- right content area with custom toggles, sliders, texture selector, and
-- Apply / Reload UI footer.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local OPT = {}
local mainFrame = nil
local tabButtons = {}
local tabPages = {}
local activeTab = "General"
local widgets = {}

-------------------------------------------------------------------------------
-- Custom EllesmereUI Widget Builders (100% WoW 3.3.5a native)
-------------------------------------------------------------------------------
local function CreateSectionHeader(parent, title, subtitle, yOffset)
    local hdr = parent:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(hdr, 14, "", true)
    hdr:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
    hdr:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, yOffset)
    hdr:SetText(title)

    local line = AkameUI:CreateSolidTexture(parent, "ARTWORK",
        AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.85)
    line:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -4)
    line:SetWidth(42)
    line:SetHeight(2)

    local sub = nil
    if subtitle then
        sub = parent:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(sub, 10, "", false)
        sub:SetTextColor(AkameUI.Colors.textMuted[1], AkameUI.Colors.textMuted[2], AkameUI.Colors.textMuted[3], 1)
        sub:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -6)
        sub:SetPoint("RIGHT", parent, "RIGHT", -18, 0)
        sub:SetJustifyH("LEFT")
        sub:SetText(subtitle)
    end

    return sub and (yOffset - 46) or (yOffset - 28)
end

local function CreateToggle(parent, label, desc, getter, setter, yOffset)
    local row = CreateFrame("Button", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, yOffset)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, yOffset)
    row:SetHeight(desc and 40 or 28)
    AkameUI:CreateBackdrop(row, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

    -- Pill switch track on the right
    local track = CreateFrame("Frame", nil, row)
    track:SetWidth(36)
    track:SetHeight(18)
    track:SetPoint("RIGHT", row, "RIGHT", -12, 0)
    AkameUI:CreateBackdrop(track, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local knob = AkameUI:CreateSolidTexture(track, "OVERLAY", 0.95, 0.95, 0.97, 1)
    knob:SetWidth(12)
    knob:SetHeight(12)

    local titleFS = row:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(titleFS, 11, "", true)
    titleFS:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
    titleFS:SetJustifyH("LEFT")
    if desc then
        titleFS:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -6)
    else
        titleFS:SetPoint("LEFT", row, "LEFT", 12, 0)
    end
    titleFS:SetText(label)

    if desc then
        local descFS = row:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(descFS, 9.5, "", false)
        descFS:SetTextColor(AkameUI.Colors.textMuted[1], AkameUI.Colors.textMuted[2], AkameUI.Colors.textMuted[3], 1)
        descFS:SetPoint("TOPLEFT", titleFS, "BOTTOMLEFT", 0, -2)
        descFS:SetPoint("RIGHT", track, "LEFT", -12, 0)
        descFS:SetJustifyH("LEFT")
        descFS:SetText(desc)
    end

    local function Refresh()
        local val = getter()
        knob:ClearAllPoints()
        if val then
            track:SetBackdropColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
            track:SetBackdropBorderColor(AkameUI.Colors.accentHover[1], AkameUI.Colors.accentHover[2], AkameUI.Colors.accentHover[3], 1)
            knob:SetPoint("RIGHT", track, "RIGHT", -3, 0)
        else
            track:SetBackdropColor(0.05, 0.05, 0.08, 1)
            track:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            knob:SetPoint("LEFT", track, "LEFT", 3, 0)
        end
    end

    row:SetScript("OnClick", function()
        setter(not getter())
        Refresh()
    end)

    row:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.75)
    end)
    row:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    end)

    Refresh()
    table.insert(widgets, Refresh)
    return yOffset - (desc and 46 or 34)
end

local sliderCounter = 0
local function CreateSlider(parent, label, minVal, maxVal, step, fmt, getter, setter, yOffset)
    sliderCounter = sliderCounter + 1
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, yOffset)
    box:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, yOffset)
    box:SetHeight(48)
    AkameUI:CreateBackdrop(box, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

    local lbl = box:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(lbl, 11, "", true)
    lbl:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
    lbl:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -7)
    lbl:SetText(label)

    local valFS = box:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(valFS, 11, "", true)
    valFS:SetTextColor(AkameUI.Colors.accentHover[1], AkameUI.Colors.accentHover[2], AkameUI.Colors.accentHover[3], 1)
    valFS:SetPoint("TOPRIGHT", box, "TOPRIGHT", -12, -7)

    local slider = CreateFrame("Slider", "AkameUISlider" .. sliderCounter, box)
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 12, 10)
    slider:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -12, 10)
    slider:SetHeight(12)
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    AkameUI:CreateBackdrop(slider, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local thumb = AkameUI:CreateSolidTexture(slider, "OVERLAY",
        AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    thumb:SetWidth(12)
    thumb:SetHeight(14)
    slider:SetThumbTexture(thumb)

    local function FormatVal(v)
        if fmt then return string.format(fmt, v) end
        return tostring(v)
    end

    local function Refresh()
        local v = getter() or minVal
        slider:SetValue(v)
        valFS:SetText(FormatVal(v))
    end

    slider:SetScript("OnValueChanged", function(_, value)
        local rounded = math.floor((value / step) + 0.5) * step
        valFS:SetText(FormatVal(rounded))
        setter(rounded)
    end)

    Refresh()
    table.insert(widgets, Refresh)
    return yOffset - 54
end

local function CreateActionButton(parent, text, width, height, isPrimary)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetWidth(width or 120)
    btn:SetHeight(height or 26)

    local bgCol = isPrimary and AkameUI.Colors.accent or AkameUI.Colors.panel
    local bdCol = isPrimary and AkameUI.Colors.accentHover or AkameUI.Colors.border
    AkameUI:CreateBackdrop(btn, bgCol, bdCol, 1)

    local fs = btn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(fs, 11, "", true)
    fs:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetText(text)
    btn._label = fs

    btn:SetScript("OnEnter", function(self)
        if isPrimary then
            self:SetBackdropColor(AkameUI.Colors.accentHover[1], AkameUI.Colors.accentHover[2], AkameUI.Colors.accentHover[3], 1)
        else
            self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        end
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetBackdropColor(bgCol[1], bgCol[2], bgCol[3], bgCol[4] or 0.95)
        self:SetBackdropBorderColor(bdCol[1], bdCol[2], bdCol[3], bdCol[4] or 1)
    end)

    return btn
end

-------------------------------------------------------------------------------
-- Tab Switching
-------------------------------------------------------------------------------
local function SelectTab(tabKey)
    activeTab = tabKey
    for key, btn in pairs(tabButtons) do
        local isSelected = (key == tabKey)
        if isSelected then
            btn:SetBackdropColor(AkameUI.Colors.accentDim[1], AkameUI.Colors.accentDim[2], AkameUI.Colors.accentDim[3], 0.24)
            btn._indicator:Show()
            btn._label:SetTextColor(1, 1, 1, 1)
        else
            btn:SetBackdropColor(0, 0, 0, 0)
            btn._indicator:Hide()
            btn._label:SetTextColor(AkameUI.Colors.textMuted[1], AkameUI.Colors.textMuted[2], AkameUI.Colors.textMuted[3], 1)
        end
    end
    for key, page in pairs(tabPages) do
        if key == tabKey then
            page:Show()
        else
            page:Hide()
        end
    end
end

local function RefreshAllWidgets()
    for _, fn in ipairs(widgets) do
        fn()
    end
end

-------------------------------------------------------------------------------
-- Build the 5 Tab Pages
-------------------------------------------------------------------------------
local function BuildPages(contentArea)
    -- 1. GENERAL
    local pGen = CreateFrame("Frame", nil, contentArea)
    pGen:SetAllPoints(contentArea)
    tabPages["General"] = pGen

    local y = CreateSectionHeader(pGen, "General",
        "Ajustes globales de escala, texturas del fork y mensajes de inicio.", -16)

    y = CreateToggle(pGen,
        "Aplicar escala de UI personalizada",
        "Sobrescribe la escala global de WoW usando el slider inferior.",
        function() return AkameUI.db.general.applyUIScale end,
        function(v) AkameUI.db.general.applyUIScale = v end, y)

    y = CreateSlider(pGen, "Escala de Interfaz (UI Scale)", 0.64, 1.15, 0.01, "%.2f",
        function() return AkameUI.db.general.uiScale end,
        function(v) AkameUI.db.general.uiScale = v end, y)

    y = CreateToggle(pGen,
        "Textura de barras: Gradiente suave (fork)",
        "Desactivado = Flat Solido (blank.tga) | Activado = Gradiente (gradient-light.tga).",
        function() return AkameUI.db.general.statusbarStyle == "gradient" end,
        function(v) AkameUI.db.general.statusbarStyle = v and "gradient" or "flat" end, y)

    y = CreateToggle(pGen,
        "Mostrar mensaje de bienvenida en el chat",
        "Muestra version y comandos rapidos al iniciar sesion.",
        function() return AkameUI.db.general.welcomeMessage end,
        function(v) AkameUI.db.general.welcomeMessage = v end, y)

    -- 2. UNITFRAMES
    local pUF = CreateFrame("Frame", nil, contentArea)
    pUF:SetAllPoints(contentArea)
    pUF:Hide()
    tabPages["UnitFrames"] = pUF

    y = CreateSectionHeader(pUF, "UnitFrames",
        "Estilo moderno plano para Player, Target, Focus, Pet y Target-of-Target.", -16)

    y = CreateToggle(pUF,
        "Activar estilo AkameUI en UnitFrames",
        "Aplica texturas planas, bordes 1px y barra de poder delgada.",
        function() return AkameUI.db.unitframes.enabled end,
        function(v) AkameUI.db.unitframes.enabled = v end, y)

    y = CreateToggle(pUF,
        "Ocultar arte y retratos clasicos de Blizzard",
        "Convierte los marcos en tarjetas rectangulares limpias estilo EllesmereUI.",
        function() return AkameUI.db.unitframes.hideBlizzardArt end,
        function(v) AkameUI.db.unitframes.hideBlizzardArt = v end, y)

    y = CreateToggle(pUF,
        "Colorear barra de vida por clase / reaccion",
        "Usa colores de clase para jugadores y reaccion para NPCs.",
        function() return AkameUI.db.unitframes.classColorHealth end,
        function(v) AkameUI.db.unitframes.classColorHealth = v end, y)

    y = CreateToggle(pUF,
        "Mostrar porcentaje junto a la vida",
        "Formato limpio: 18.5k | 100% con fuente EUI Highway.",
        function() return AkameUI.db.unitframes.showPercent end,
        function(v) AkameUI.db.unitframes.showPercent = v end, y)

    -- 3. ACTIONBARS
    local pAB = CreateFrame("Frame", nil, contentArea)
    pAB:SetAllPoints(contentArea)
    pAB:Hide()
    tabPages["ActionBars"] = pAB

    y = CreateSectionHeader(pAB, "ActionBars",
        "Botones planos con recorte limpio de iconos, bordes 1px y highlight carmesi.", -16)

    y = CreateToggle(pAB,
        "Activar estilo AkameUI en ActionBars",
        "Estiliza barras principales, laterales, mascota y posturas.",
        function() return AkameUI.db.actionbars.enabled end,
        function(v) AkameUI.db.actionbars.enabled = v end, y)

    y = CreateToggle(pAB,
        "Ocultar grifos de la barra principal",
        "Remueve los grifos laterales de MainMenuBar.",
        function() return AkameUI.db.actionbars.hideGryphons end,
        function(v) AkameUI.db.actionbars.hideGryphons = v end, y)

    y = CreateToggle(pAB,
        "Ocultar arte de fondo de MainMenuBar",
        "Limpia el fondo clasico y paginacion de barras.",
        function() return AkameUI.db.actionbars.hideBarArt end,
        function(v) AkameUI.db.actionbars.hideBarArt = v end, y)

    y = CreateToggle(pAB,
        "Highlight y borde carmesi Akame al pasar el raton",
        "Resalta los botones activos en #DC2626.",
        function() return AkameUI.db.actionbars.crimsonHover end,
        function(v) AkameUI.db.actionbars.crimsonHover = v end, y)

    y = CreateToggle(pAB,
        "Estilizar barras de Experiencia y Reputacion",
        "Barras finas de 7px con borde 1px obsidiana.",
        function() return AkameUI.db.actionbars.skinXPBar end,
        function(v) AkameUI.db.actionbars.skinXPBar = v end, y)

    y = CreateToggle(pAB,
        "Mostrar texto de atajos (Hotkeys)",
        "Muestra las teclas asignadas en la esquina superior derecha.",
        function() return AkameUI.db.actionbars.showHotkeys end,
        function(v) AkameUI.db.actionbars.showHotkeys = v end, y)

    -- 4. CASTBAR
    local pCB = CreateFrame("Frame", nil, contentArea)
    pCB:SetAllPoints(contentArea)
    pCB:Hide()
    tabPages["Castbar"] = pCB

    y = CreateSectionHeader(pCB, "Castbar",
        "Barra de casteo plana centrada con chispa del fork, icono y temporizador.", -16)

    y = CreateToggle(pCB,
        "Activar Castbar AkameUI",
        "Estiliza la barra de casteo del jugador y del objetivo.",
        function() return AkameUI.db.castbar.enabled end,
        function(v) AkameUI.db.castbar.enabled = v end, y)

    y = CreateToggle(pCB,
        "Mostrar icono del hechizo a la izquierda",
        "Icono recortado con borde 1px oscuro.",
        function() return AkameUI.db.castbar.showIcon end,
        function(v) AkameUI.db.castbar.showIcon = v end, y)

    y = CreateToggle(pCB,
        "Mostrar temporizador de casteo (restante / total)",
        "Ejemplo: 1.4 / 2.0s en el extremo derecho.",
        function() return AkameUI.db.castbar.showTime end,
        function(v) AkameUI.db.castbar.showTime = v end, y)

    y = CreateSlider(pCB, "Escala de Castbar", 0.70, 1.50, 0.05, "%.2fx",
        function() return AkameUI.db.castbar.scale end,
        function(v) AkameUI.db.castbar.scale = v end, y)

    y = CreateSlider(pCB, "Ancho de Castbar (px)", 180, 420, 10, "%d px",
        function() return AkameUI.db.castbar.width end,
        function(v) AkameUI.db.castbar.width = v end, y)

    y = CreateSlider(pCB, "Posicion Vertical Y (px)", -350, 100, 5, "%d px",
        function() return AkameUI.db.castbar.posY end,
        function(v) AkameUI.db.castbar.posY = v end, y)

    -- 5. MINIMAP
    local pMM = CreateFrame("Frame", nil, contentArea)
    pMM:SetAllPoints(contentArea)
    pMM:Hide()
    tabPages["Minimap"] = pMM

    y = CreateSectionHeader(pMM, "Minimap",
        "Minimapa cuadrado limpio con zoom por rueda, zona, reloj y coordenadas.", -16)

    y = CreateToggle(pMM,
        "Activar Minimapa AkameUI",
        "Remueve el borde circular clasico y botones redundantes.",
        function() return AkameUI.db.minimap.enabled end,
        function(v) AkameUI.db.minimap.enabled = v end, y)

    y = CreateToggle(pMM,
        "Mascara cuadrada estilo EllesmereUI",
        "Aplica WHITE8x8 y borde obsidiana 1px.",
        function() return AkameUI.db.minimap.squareMask end,
        function(v) AkameUI.db.minimap.squareMask = v end, y)

    y = CreateToggle(pMM,
        "Zoom con la rueda del raton",
        "Permite acercar y alejar sin botones de lupa.",
        function() return AkameUI.db.minimap.wheelZoom end,
        function(v) AkameUI.db.minimap.wheelZoom = v end, y)

    y = CreateToggle(pMM,
        "Mostrar barra superior de zona",
        "Nombre de zona coloreado segun estado PvP.",
        function() return AkameUI.db.minimap.showZone end,
        function(v) AkameUI.db.minimap.showZone = v end, y)

    y = CreateToggle(pMM,
        "Mostrar reloj y coordenadas inferiores",
        "Muestra hora local y coordenadas XX.X, YY.Y.",
        function() return AkameUI.db.minimap.showClock and AkameUI.db.minimap.showCoords end,
        function(v)
            AkameUI.db.minimap.showClock = v
            AkameUI.db.minimap.showCoords = v
        end, y)

    y = CreateToggle(pMM,
        "Mostrar boton emblema Akame en el minimapa",
        "Acceso rapido con akame_icon.tga para abrir /akameui.",
        function() return AkameUI.db.minimap.showAkameButton end,
        function(v) AkameUI.db.minimap.showAkameButton = v end, y)
end

-------------------------------------------------------------------------------
-- Main 2-Column Options Frame (EllesmereUI Architecture)
-------------------------------------------------------------------------------
local function CreateOptionsFrame()
    if mainFrame then return mainFrame end

    local f = CreateFrame("Frame", "AkameUI_OptionsFrame", UIParent)
    f:SetWidth(660)
    f:SetHeight(490)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()

    AkameUI:CreateBackdrop(f, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    table.insert(UISpecialFrames, "AkameUI_OptionsFrame")

    -- Top 2px Akame Crimson signature accent bar
    local topStrip = AkameUI:CreateSolidTexture(f, "OVERLAY",
        AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    topStrip:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    topStrip:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    topStrip:SetHeight(2)

    -- Header Bar
    local header = CreateFrame("Frame", nil, f)
    header:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -3)
    header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -3)
    header:SetHeight(58)
    AkameUI:CreateBackdrop(header, AkameUI.Colors.sidebar, AkameUI.Colors.borderDark, 0)

    local headerDivider = AkameUI:CreateSolidTexture(header, "OVERLAY",
        AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    headerDivider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerDivider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerDivider:SetHeight(1)

    -- Official Akame Studio Logo (akame_logo.tga, 512x256 -> 2:1 aspect ratio)
    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(AkameUI.Media.LOGO_FULL)
    logo:SetWidth(104)
    logo:SetHeight(52)
    logo:SetPoint("LEFT", header, "LEFT", 14, 0)

    -- Title & Edition Badge next to logo
    local titleFS = header:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(titleFS, 15, "", true)
    titleFS:SetPoint("LEFT", logo, "RIGHT", 10, 6)
    titleFS:SetText("|cffdc2626AKAME|r|cffffffffUI|r")

    local subFS = header:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(subFS, 10, "", false)
    subFS:SetTextColor(AkameUI.Colors.textMuted[1], AkameUI.Colors.textMuted[2], AkameUI.Colors.textMuted[3], 1)
    subFS:SetPoint("TOPLEFT", titleFS, "BOTTOMLEFT", 0, -2)
    subFS:SetText("EllesmereUI Fork  •  v" .. AkameUI.Version .. "  •  " .. AkameUI.Build)

    -- Close Button ("X")
    local closeBtn = CreateActionButton(header, "X", 26, 26, false)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -14, 0)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    -- Footer Bar
    local footer = CreateFrame("Frame", nil, f)
    footer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    footer:SetHeight(46)
    AkameUI:CreateBackdrop(footer, AkameUI.Colors.sidebar, AkameUI.Colors.borderDark, 0)

    local footerDivider = AkameUI:CreateSolidTexture(footer, "OVERLAY",
        AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    footerDivider:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footerDivider:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
    footerDivider:SetHeight(1)

    local resetBtn = CreateActionButton(footer, "Restaurar Defaults", 136, 26, false)
    resetBtn:SetPoint("LEFT", footer, "LEFT", 14, 0)
    resetBtn:SetScript("OnClick", function()
        AkameUI:ResetDB()
        RefreshAllWidgets()
        AkameUI:ApplyAll()
        AkameUI:Print("Valores por defecto restaurados.")
    end)

    local reloadBtn = CreateActionButton(footer, "Aplicar y Recargar UI", 156, 26, true)
    reloadBtn:SetPoint("RIGHT", footer, "RIGHT", -14, 0)
    reloadBtn:SetScript("OnClick", function()
        AkameUI:ApplyAll()
        ReloadUI()
    end)

    local applyBtn = CreateActionButton(footer, "Aplicar", 92, 26, false)
    applyBtn:SetPoint("RIGHT", reloadBtn, "LEFT", -8, 0)
    applyBtn:SetScript("OnClick", function()
        AkameUI:ApplyAll()
        AkameUI:Print("Cambios aplicados.")
    end)

    -- Left Sidebar (Column 1)
    local sidebar = CreateFrame("Frame", nil, f)
    sidebar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
    sidebar:SetPoint("BOTTOMLEFT", footer, "TOPLEFT", 0, 0)
    sidebar:SetWidth(168)
    AkameUI:CreateBackdrop(sidebar, AkameUI.Colors.sidebar, AkameUI.Colors.borderDark, 0)

    local sidebarBorder = AkameUI:CreateSolidTexture(sidebar, "OVERLAY",
        AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    sidebarBorder:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", 0, 0)
    sidebarBorder:SetPoint("BOTTOMRIGHT", sidebar, "BOTTOMRIGHT", 0, 0)
    sidebarBorder:SetWidth(1)

    local categories = {
        { key = "General",    label = "General" },
        { key = "UnitFrames", label = "UnitFrames" },
        { key = "ActionBars", label = "ActionBars" },
        { key = "Castbar",    label = "Castbar" },
        { key = "Minimap",    label = "Minimap" },
    }

    for i, cat in ipairs(categories) do
        local btn = CreateFrame("Button", nil, sidebar)
        btn:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 8, -14 - ((i - 1) * 36))
        btn:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", -9, -14 - ((i - 1) * 36))
        btn:SetHeight(30)
        AkameUI:CreateBackdrop(btn, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, 0)

        local ind = AkameUI:CreateSolidTexture(btn, "OVERLAY",
            AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        ind:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, -4)
        ind:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 4)
        ind:SetWidth(3)
        ind:Hide()
        btn._indicator = ind

        local lbl = btn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 11.5, "", true)
        lbl:SetPoint("LEFT", btn, "LEFT", 12, 0)
        lbl:SetText(cat.label)
        btn._label = lbl

        btn:SetScript("OnClick", function()
            SelectTab(cat.key)
        end)
        btn:SetScript("OnEnter", function(self)
            if activeTab ~= cat.key then
                self:SetBackdropColor(1, 1, 1, 0.05)
                self._label:SetTextColor(0.95, 0.95, 0.97, 1)
            end
        end)
        btn:SetScript("OnLeave", function(self)
            if activeTab ~= cat.key then
                self:SetBackdropColor(0, 0, 0, 0)
                self._label:SetTextColor(AkameUI.Colors.textMuted[1], AkameUI.Colors.textMuted[2], AkameUI.Colors.textMuted[3], 1)
            end
        end)

        tabButtons[cat.key] = btn
    end

    -- Sidebar Studio credit
    local credit = sidebar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(credit, 9, "", false)
    credit:SetTextColor(AkameUI.Colors.textDark[1], AkameUI.Colors.textDark[2], AkameUI.Colors.textDark[3], 1)
    credit:SetPoint("BOTTOMLEFT", sidebar, "BOTTOMLEFT", 12, 10)
    credit:SetText("Akame Studio\ngithub.com/faqperez")

    -- Right Content Area (Column 2)
    local content = CreateFrame("Frame", nil, f)
    content:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    content:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, 0)

    BuildPages(content)
    SelectTab("General")

    mainFrame = f
    return f
end

-------------------------------------------------------------------------------
-- Public toggle & Slash Commands (/akameui, /aui, /eui)
-------------------------------------------------------------------------------
function AkameUI:ToggleOptions()
    local f = CreateOptionsFrame()
    if f:IsShown() then
        f:Hide()
    else
        RefreshAllWidgets()
        f:Show()
    end
end

function OPT:Init()
    SLASH_AKAMEUI1 = "/akameui"
    SLASH_AKAMEUI2 = "/aui"
    SLASH_AKAMEUI3 = "/eui"
    SlashCmdList["AKAMEUI"] = function(msg)
        local cmd = string.lower(string.gsub(msg or "", "^%s*(.-)%s*$", "%1"))
        if cmd == "reset" then
            AkameUI:ResetDB()
            AkameUI:ApplyAll()
            AkameUI:Print("Configuracion restaurada. Usa /reload si notas elementos desalineados.")
        elseif cmd == "reload" or cmd == "rl" then
            ReloadUI()
        else
            AkameUI:ToggleOptions()
        end
    end
end

AkameUI:RegisterModule("Options", OPT)
