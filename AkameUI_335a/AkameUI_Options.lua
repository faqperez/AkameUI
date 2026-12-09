-------------------------------------------------------------------------------
-- AkameUI_Options.lua
-- Professional 2-column EllesmereUI-style options panel for WoW 3.3.5a.
-- Slash commands: /akameui, /akameui move, /aui, /eui
-- Features real EllesmereUI panel background (eui_panel_bg.tga) with soft dark
-- overlay, crimson #DC2626 border, official Akame logo (akame_logo.tga),
-- 9-tab sidebar, Edit Mode unlock button, and Apply / Reload UI footer.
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
        AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.90)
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
    return yOffset - (desc and 45 or 33)
end

local sliderCounter = 0
local function CreateSlider(parent, label, minVal, maxVal, step, fmt, getter, setter, yOffset)
    sliderCounter = sliderCounter + 1
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, yOffset)
    box:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, yOffset)
    box:SetHeight(46)
    AkameUI:CreateBackdrop(box, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

    local lbl = box:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(lbl, 11, "", true)
    lbl:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
    lbl:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -6)
    lbl:SetText(label)

    local valFS = box:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(valFS, 11, "", true)
    valFS:SetTextColor(AkameUI.Colors.accentHover[1], AkameUI.Colors.accentHover[2], AkameUI.Colors.accentHover[3], 1)
    valFS:SetPoint("TOPRIGHT", box, "TOPRIGHT", -12, -6)

    local slider = CreateFrame("Slider", "AkameUISlider" .. sliderCounter, box)
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 12, 9)
    slider:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -12, 9)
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
    return yOffset - 52
end

local function CreateActionButton(parent, text, width, height, isPrimary)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetWidth(width or 120)
    btn:SetHeight(height or 26)

    local bgCol = isPrimary and AkameUI.Colors.accent or AkameUI.Colors.panel
    local bdCol = isPrimary and AkameUI.Colors.accentHover or AkameUI.Colors.border
    AkameUI:CreateBackdrop(btn, bgCol, bdCol, 1)

    local fs = btn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(fs, 10.5, "", true)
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
        self:SetBackdropColor(bgCol[1], bgCol[2], bgCol[3], bgCol[4] or 0.90)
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
            btn:SetBackdropColor(AkameUI.Colors.accentDim[1], AkameUI.Colors.accentDim[2], AkameUI.Colors.accentDim[3], 0.28)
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
-- Build all 9 Tab Pages
-------------------------------------------------------------------------------
local function BuildPages(contentArea)
    local function NewPage(key, visible)
        local p = CreateFrame("Frame", nil, contentArea)
        p:SetAllPoints(contentArea)
        if not visible then p:Hide() end
        tabPages[key] = p
        return p
    end

    -- 1. GENERAL
    local pGen = NewPage("General", true)
    local y = CreateSectionHeader(pGen, "General",
        "Escala global, texturas reales de EllesmereUI y Modo Edicion de marcos.", -14)

    y = CreateToggle(pGen,
        "Aplicar escala de UI personalizada",
        "Aplica inmediatamente al entrar al mundo (sin diferencias tras Reload).",
        function() return AkameUI.db.general.applyUIScale end,
        function(v) AkameUI.db.general.applyUIScale = v end, y)

    y = CreateSlider(pGen, "Escala de Interfaz (UI Scale)", 0.64, 1.15, 0.01, "%.2f",
        function() return AkameUI.db.general.uiScale end,
        function(v) AkameUI.db.general.uiScale = v end, y)

    y = CreateToggle(pGen,
        "Textura de barras: Gradiente suave (fork)",
        "Desactivado = Flat Solido | Activado = Gradiente (statusbar_gradient.tga).",
        function() return AkameUI.db.general.statusbarStyle == "gradient" end,
        function(v) AkameUI.db.general.statusbarStyle = v and "gradient" or "flat" end, y)

    y = CreateToggle(pGen,
        "Mostrar mensaje de bienvenida en el chat",
        "Muestra version y comandos rapidos al iniciar sesion.",
        function() return AkameUI.db.general.welcomeMessage end,
        function(v) AkameUI.db.general.welcomeMessage = v end, y)

    -- Prominent Edit Mode button inside General tab
    local editBtn = CreateActionButton(pGen, "Desbloquear / Mover Marcos (/akameui move)", 300, 30, true)
    editBtn:SetPoint("TOPLEFT", pGen, "TOPLEFT", 18, y - 6)
    editBtn:SetScript("OnClick", function()
        if AkameUI.ToggleEditMode then
            AkameUI:ToggleEditMode()
        end
    end)

    -- 2. UNITFRAMES
    local pUF = NewPage("UnitFrames", false)
    y = CreateSectionHeader(pUF, "UnitFrames",
        "Estilo moderno plano para Player, Target, Focus, Pet y Target-of-Target.", -14)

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

    -- 3. GROUPFRAMES (Party & Raid)
    local pGF = NewPage("GroupFrames", false)
    y = CreateSectionHeader(pGF, "Grupo y Banda (Party / Raid)",
        "Estiliza PartyMemberFrame1..4 y Raid Pullouts con gradiente y colores de clase.", -14)

    y = CreateToggle(pGF,
        "Activar estilo EllesmereUI en Party y Raid",
        "Barras con statusbar_gradient.tga, borde 1px oscuro y barra de mana fina.",
        function() return AkameUI.db.groupframes.enabled end,
        function(v) AkameUI.db.groupframes.enabled = v end, y)

    y = CreateToggle(pGF,
        "Ocultar arte y retratos clasicos de Grupo",
        "Tarjetas planas compactas para los 4 miembros del grupo.",
        function() return AkameUI.db.groupframes.hideBlizzardArt end,
        function(v) AkameUI.db.groupframes.hideBlizzardArt = v end, y)

    y = CreateToggle(pGF,
        "Colorear vida por clase en Grupo / Raid",
        "Aplica el color de clase oficial de WoW en cada barra de salud.",
        function() return AkameUI.db.groupframes.classColorHealth end,
        function(v) AkameUI.db.groupframes.classColorHealth = v end, y)

    y = CreateToggle(pGF,
        "Mostrar porcentaje de vida en Grupo",
        "Muestra % a la derecha de cada tarjeta de grupo.",
        function() return AkameUI.db.groupframes.showPercent end,
        function(v) AkameUI.db.groupframes.showPercent = v end, y)

    -- 4. ACTIONBARS
    local pAB = NewPage("ActionBars", false)
    y = CreateSectionHeader(pAB, "ActionBars",
        "Botones planos con recorte limpio de iconos, bordes 1px y highlight carmesi.", -14)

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

    -- 5. CASTBAR
    local pCB = NewPage("Castbar", false)
    y = CreateSectionHeader(pCB, "Castbar",
        "Barra de casteo plana centrada con chispa del fork, icono y temporizador.", -14)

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

    -- 6. COOLDOWNS
    local pCD = NewPage("Cooldowns", false)
    y = CreateSectionHeader(pCD, "Cooldown Tracker (CDM)",
        "Barra integrada sobre la Castbar con hechizos activos en cooldown (>1.5s y <300s).", -14)

    y = CreateToggle(pCD,
        "Activar Cooldown Tracker integrado",
        "Escanea el libro de hechizos cada 0.2s sin depender de WeakAuras.",
        function() return AkameUI.db.cooldowns.enabled end,
        function(v) AkameUI.db.cooldowns.enabled = v end, y)

    y = CreateSlider(pCD, "Tamano de Iconos (px)", 24, 48, 2, "%d px",
        function() return AkameUI.db.cooldowns.iconSize end,
        function(v) AkameUI.db.cooldowns.iconSize = v end, y)

    y = CreateSlider(pCD, "Maximo de Iconos Visibles", 3, 8, 1, "%d iconos",
        function() return AkameUI.db.cooldowns.maxIcons end,
        function(v) AkameUI.db.cooldowns.maxIcons = v end, y)

    y = CreateSlider(pCD, "Espaciado entre Iconos (px)", 2, 14, 1, "%d px",
        function() return AkameUI.db.cooldowns.spacing end,
        function(v) AkameUI.db.cooldowns.spacing = v end, y)

    -- 7. NAMEPLATES
    local pNP = NewPage("Nameplates", false)
    y = CreateSectionHeader(pNP, "Nameplates",
        "Placas de nombre limpias con textura plana del fork, borde 1px y EUI Highway.", -14)

    y = CreateToggle(pNP,
        "Activar Nameplates estilo EllesmereUI",
        "Hook liviano cada 0.15s en WorldFrame para estilizar placas nuevas.",
        function() return AkameUI.db.nameplates.enabled end,
        function(v) AkameUI.db.nameplates.enabled = v end, y)

    y = CreateSlider(pNP, "Ancho de Nameplate (px)", 85, 160, 2, "%d px",
        function() return AkameUI.db.nameplates.width end,
        function(v) AkameUI.db.nameplates.width = v end, y)

    y = CreateSlider(pNP, "Alto de Barra de Vida (px)", 6, 18, 1, "%d px",
        function() return AkameUI.db.nameplates.height end,
        function(v) AkameUI.db.nameplates.height = v end, y)

    -- 8. MINIMAP
    local pMM = NewPage("Minimap", false)
    y = CreateSectionHeader(pMM, "Minimap",
        "Minimapa cuadrado con zoom por rueda, zona, reloj, coords y boton redondo oficial.", -14)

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
        "Mostrar boton redondo Akame en el minimapa",
        "Boton 31x31 oficial con MiniMap-TrackingBorder y akame_icon.tga.",
        function() return AkameUI.db.minimap.showAkameButton end,
        function(v) AkameUI.db.minimap.showAkameButton = v end, y)

    -- 9. QoL
    local pQoL = NewPage("QoL", false)
    y = CreateSectionHeader(pQoL, "Calidad de Vida (QoL)",
        "Automatizacion de mercaderes y limpieza visual del marco de chat.", -14)

    y = CreateToggle(pQoL,
        "Activar modulo QoL",
        "Interruptor maestro para auto-venta, auto-reparacion y chat limpio.",
        function() return AkameUI.db.qol.enabled end,
        function(v) AkameUI.db.qol.enabled = v end, y)

    y = CreateToggle(pQoL,
        "Auto-vender objetos grises al abrir mercader",
        "Vende automaticamente todos los objetos de calidad gris (quality == 0).",
        function() return AkameUI.db.qol.autoSellGrey end,
        function(v) AkameUI.db.qol.autoSellGrey = v end, y)

    y = CreateToggle(pQoL,
        "Auto-reparar armadura en mercaderes",
        "Repara automaticamente tu equipo al hablar con un vendedor reparador.",
        function() return AkameUI.db.qol.autoRepair end,
        function(v) AkameUI.db.qol.autoRepair = v end, y)

    y = CreateToggle(pQoL,
        "Priorizar fondos del Banco de Hermandad al reparar",
        "Usa fondos de hermandad si tienes permiso; si no, usa tu oro.",
        function() return AkameUI.db.qol.useGuildRepair end,
        function(v) AkameUI.db.qol.useGuildRepair = v end, y)

    y = CreateToggle(pQoL,
        "Limpieza visual del Chat + Scroll con rueda",
        "Oculta botones laterales molestos del chat y habilita scroll con rueda.",
        function() return AkameUI.db.qol.cleanChat end,
        function(v) AkameUI.db.qol.cleanChat = v end, y)
end

-------------------------------------------------------------------------------
-- Main 2-Column Options Frame (Real EllesmereUI eui_panel_bg.tga + #DC2626)
-------------------------------------------------------------------------------
local function CreateOptionsFrame()
    if mainFrame then return mainFrame end

    local f = CreateFrame("Frame", "AkameUI_OptionsFrame", UIParent)
    f:SetWidth(690)
    f:SetHeight(510)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 15)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()

    -- Crimson #DC2626 outer border frame
    AkameUI:CreateBackdrop(f, { 0.03, 0.03, 0.05, 0.96 }, AkameUI.Colors.accent, 1)
    table.insert(UISpecialFrames, "AkameUI_OptionsFrame")

    -- Real EllesmereUI dark artwork background texture (media/eui_panel_bg.tga)
    local artBg = f:CreateTexture(nil, "BACKGROUND")
    artBg:SetTexture(AkameUI.Media.PANEL_BG)
    artBg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    artBg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    artBg:SetAlpha(0.92)

    -- Soft obsidian dark overlay over the artwork for crisp legibility
    local darkOverlay = AkameUI:CreateSolidTexture(f, "BORDER", 0.03, 0.03, 0.05, 0.68)
    darkOverlay:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    darkOverlay:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)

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
    header:SetHeight(56)
    AkameUI:CreateBackdrop(header, { 0.04, 0.04, 0.06, 0.85 }, AkameUI.Colors.borderDark, 0)

    local headerDivider = AkameUI:CreateSolidTexture(header, "OVERLAY",
        AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.55)
    headerDivider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerDivider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerDivider:SetHeight(1)

    -- Official Akame Studio Logo (akame_logo.tga, 512x256 -> 2:1 aspect ratio)
    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(AkameUI.Media.LOGO_FULL)
    logo:SetWidth(100)
    logo:SetHeight(50)
    logo:SetPoint("LEFT", header, "LEFT", 14, 0)

    -- Title & Edition Badge next to logo
    local titleFS = header:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(titleFS, 15, "", true)
    titleFS:SetPoint("LEFT", logo, "RIGHT", 10, 6)
    titleFS:SetText("|cffdc2626AKAME|r|cffffffffUI|r  |cff9ca3afQoL Suite|r")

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
    footer:SetHeight(44)
    AkameUI:CreateBackdrop(footer, { 0.04, 0.04, 0.06, 0.88 }, AkameUI.Colors.borderDark, 0)

    local footerDivider = AkameUI:CreateSolidTexture(footer, "OVERLAY",
        AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 0.90)
    footerDivider:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footerDivider:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
    footerDivider:SetHeight(1)

    local resetBtn = CreateActionButton(footer, "Restaurar Defaults", 128, 26, false)
    resetBtn:SetPoint("LEFT", footer, "LEFT", 12, 0)
    resetBtn:SetScript("OnClick", function()
        AkameUI:ResetDB()
        RefreshAllWidgets()
        AkameUI:ApplyAll()
        AkameUI:Print("Valores por defecto restaurados.")
    end)

    local moveBtn = CreateActionButton(footer, "Desbloquear / Mover Marcos", 174, 26, false)
    moveBtn:SetPoint("LEFT", resetBtn, "RIGHT", 8, 0)
    moveBtn:SetScript("OnClick", function()
        if AkameUI.ToggleEditMode then
            AkameUI:ToggleEditMode()
        end
    end)

    local reloadBtn = CreateActionButton(footer, "Aplicar y Recargar", 136, 26, true)
    reloadBtn:SetPoint("RIGHT", footer, "RIGHT", -12, 0)
    reloadBtn:SetScript("OnClick", function()
        AkameUI:ApplyAll()
        ReloadUI()
    end)

    local applyBtn = CreateActionButton(footer, "Aplicar", 80, 26, false)
    applyBtn:SetPoint("RIGHT", reloadBtn, "LEFT", -8, 0)
    applyBtn:SetScript("OnClick", function()
        AkameUI:ApplyAll()
        AkameUI:Print("Cambios aplicados.")
    end)

    -- Left Sidebar (Column 1)
    local sidebar = CreateFrame("Frame", nil, f)
    sidebar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
    sidebar:SetPoint("BOTTOMLEFT", footer, "TOPLEFT", 0, 0)
    sidebar:SetWidth(164)
    AkameUI:CreateBackdrop(sidebar, { 0.04, 0.04, 0.06, 0.80 }, AkameUI.Colors.borderDark, 0)

    local sidebarBorder = AkameUI:CreateSolidTexture(sidebar, "OVERLAY",
        AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 0.85)
    sidebarBorder:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", 0, 0)
    sidebarBorder:SetPoint("BOTTOMRIGHT", sidebar, "BOTTOMRIGHT", 0, 0)
    sidebarBorder:SetWidth(1)

    local categories = {
        { key = "General",     label = "General" },
        { key = "UnitFrames",  label = "UnitFrames" },
        { key = "GroupFrames", label = "Grupo / Raid" },
        { key = "ActionBars",  label = "ActionBars" },
        { key = "Castbar",     label = "Castbar" },
        { key = "Cooldowns",   label = "Cooldowns" },
        { key = "Nameplates",  label = "Nameplates" },
        { key = "Minimap",     label = "Minimap" },
        { key = "QoL",         label = "Calidad de Vida" },
    }

    for i, cat in ipairs(categories) do
        local btn = CreateFrame("Button", nil, sidebar)
        btn:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 8, -12 - ((i - 1) * 34))
        btn:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", -9, -12 - ((i - 1) * 34))
        btn:SetHeight(28)
        AkameUI:CreateBackdrop(btn, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, 0)

        local ind = AkameUI:CreateSolidTexture(btn, "OVERLAY",
            AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        ind:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, -4)
        ind:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 4)
        ind:SetWidth(3)
        ind:Hide()
        btn._indicator = ind

        local lbl = btn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 11, "", true)
        lbl:SetPoint("LEFT", btn, "LEFT", 12, 0)
        lbl:SetText(cat.label)
        btn._label = lbl

        btn:SetScript("OnClick", function()
            SelectTab(cat.key)
        end)
        btn:SetScript("OnEnter", function(self)
            if activeTab ~= cat.key then
                self:SetBackdropColor(1, 1, 1, 0.06)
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
-- Public toggle & Slash Commands (/akameui, /akameui move, /aui, /eui)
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
        if cmd == "move" or cmd == "unlock" or cmd == "edit" then
            if AkameUI.ToggleEditMode then
                AkameUI:ToggleEditMode()
            end
        elseif cmd == "reset" then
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
