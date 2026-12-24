-------------------------------------------------------------------------------
-- AkameUI_Options.lua (v3.0.0 - EllesmereUI Full Control Center for WoW 3.3.5a)
-- Panel completo de 2 columnas (860x570) con Buscador Global en Vivo, Selector
-- RGB de Colores, Sliders, 14 Pestanas de Modulos y Exportar/Importar Perfil.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local OPT = {}
local mainWin, scrollChild
local activeTab = "general"
local activeBarKey = "bar1"
local searchQuery = ""
local tabButtons = {}
local activeWidgets = {}

local TABS = {
    { key = "general",       label = "Inicio y Modulos" },
    { key = "unitframes",    label = "Marcos (UnitFrames)" },
    { key = "groupframes",   label = "Grupo y Banda" },
    { key = "actionbars",    label = "Barras de Accion" },
    { key = "resourcebars",  label = "Recursos y Poder" },
    { key = "nameplates",    label = "Placas (Nameplates)" },
    { key = "cooldowns",     label = "Cooldowns y Cortes" },
    { key = "minimap",       label = "Minimapa y Cajon" },
    { key = "bags",          label = "Bolsas y Banco" },
    { key = "buffreminders", label = "Avisos de Buffs" },
    { key = "chat",          label = "Chat y Barras Info" },
    { key = "meters",        label = "Medidor DPS / Agro" },
    { key = "qol",           label = "QoL, Cursor y Tips" },
    { key = "profiles",      label = "Perfiles (Import/Exp)" },
}

-------------------------------------------------------------------------------
-- Constructores declarativos de filas (soportan Buscador Global en Vivo)
-------------------------------------------------------------------------------
local function ClearContent()
    for i = 1, #activeWidgets do
        activeWidgets[i]:Hide()
        activeWidgets[i]:SetParent(nil)
    end
    wipe(activeWidgets)
end

local RenderPage

local function BuildCatalogSchemas()
    local db = AkameUI.db
    if not db then return {} end

    return {
        general = {
            { type = "header", text = "APARIENCIA GLOBAL Y ESCALA" },
            { type = "choices", label = "Tema de Color AkameUI", get = function() return db.general.theme end, set = function(v) db.general.theme = v; AkameUI:ApplyAll(); RenderPage() end,
              options = {
                  { k = "crimson", l = "Akame Carmesi" },
                  { k = "emerald", l = "Esmeralda" },
                  { k = "cyan",    l = "Escarcha" },
                  { k = "gold",    l = "Luz Sagrada" },
                  { k = "custom",  l = "Color Propio" },
              }
            },
            { type = "color", label = "Color de Acento Personalizado (cuando eliges Color Propio)", color = db.general.customAccent, onChange = function() db.general.theme = "custom"; AkameUI:ApplyAll() end },
            { type = "choices", label = "Textura de Barras de Estado", get = function() return db.general.barTexture end, set = function(v) db.general.barTexture = v; AkameUI:ApplyAll() end,
              options = { { k = "flat", l = "Plana (Akame Flat)" }, { k = "gradient", l = "Degradado Suave" } }
            },
            { type = "toggle", label = "Controlar Escala Global de Interfaz (Pixel Perfect)", get = function() return db.general.uiScaleEnabled end, set = function(v) db.general.uiScaleEnabled = v; AkameUI:ApplyGlobalScale() end },
            { type = "slider", label = "Escala Global UI", min = 0.65, max = 1.10, step = 0.01, get = function() return db.general.uiScale end, set = function(v) db.general.uiScale = v; AkameUI:ApplyGlobalScale() end },
            { type = "slider", label = "Escala de Fuentes", min = 0.80, max = 1.30, step = 0.05, get = function() return db.general.fontScale end, set = function(v) db.general.fontScale = v; AkameUI:ApplyAll() end },
            { type = "header", text = "CAMARA Y ZOOM" },
            { type = "slider", label = "Distancia Maxima de Camara", min = 1.0, max = 3.4, step = 0.1, get = function() return tonumber(GetCVar("cameraDistanceMaxFactor")) or 1.9 end, set = function(v) SetCVar("cameraDistanceMaxFactor", string.format("%.1f", v)) end },
            { type = "slider", label = "Velocidad de Zoom de Camara", min = 5, max = 50, step = 1, get = function() return tonumber(GetCVar("cameraZoomSpeed")) or 20 end, set = function(v) SetCVar("cameraZoomSpeed", tostring(math.floor(v))) end },
            { type = "toggle", label = "Zoom en Minimapa con Rueda del Mouse", get = function() return db.minimap.wheelZoom ~= false end, set = function(v) db.minimap.wheelZoom = v; AkameUI:ApplyAll() end },
            { type = "header", text = "MAPA DEL MUNDO (MODO VENTANA — MOVER Y ZOOM)" },
            { type = "toggle", label = "Abrir siempre en modo ventana (movible y con zoom al pulsar M)", get = function() db.worldmap = db.worldmap or { autoWindowed = true }; return db.worldmap.autoWindowed ~= false end, set = function(v) db.worldmap = db.worldmap or {}; db.worldmap.autoWindowed = v; SetCVar("miniWorldMap", v and "1" or "0") end },
            { type = "toggle", label = "Permitir mover el Mapa en modo ventana (arrastrar titulo/mapa)", get = function() db.worldmap = db.worldmap or { movable = true, wheelZoom = true, scale = 1.0, miniScale = 0.85 }; return db.worldmap.movable ~= false end, set = function(v) db.worldmap = db.worldmap or {}; db.worldmap.movable = v; if AkameUI.ApplyWorldMapTransform then AkameUI.ApplyWorldMapTransform() end end },
            { type = "toggle", label = "Zoom con Rueda en modo ventana (Shift+Rueda abajo: subir a continente)", get = function() db.worldmap = db.worldmap or { movable = true, wheelZoom = true, scale = 1.0, miniScale = 0.85 }; return db.worldmap.wheelZoom ~= false end, set = function(v) db.worldmap = db.worldmap or {}; db.worldmap.wheelZoom = v end },
            { type = "slider", label = "Escala Mapa del Mundo (Modo Ventana)", min = 0.55, max = 1.45, step = 0.05, get = function() db.worldmap = db.worldmap or {}; return tonumber(db.worldmap.miniScale) or 0.85 end, set = function(v) db.worldmap = db.worldmap or {}; db.worldmap.miniScale = v; if AkameUI.ApplyWorldMapTransform then AkameUI.ApplyWorldMapTransform() end end },
            { type = "button", label = "Restablecer Posicion y Zoom del Mapa", btnText = "Restablecer", onClick = function() if AkameUI.ResetWorldMap then AkameUI:ResetWorldMap() end end },
            { type = "toggle", label = "Escala Automatica de Nombres / Placas (Pixel Perfect)", get = function() return (GetCVar("nameplateShowEnemies") == "1") end, set = function(v) SetCVar("nameplateShowEnemies", v and "1" or "0") end },
            { type = "header", text = "GESTOR DE MODULOS (ACTIVAR / DESACTIVAR)" },
            { type = "toggle", label = "Modulo Marcos de Unidad Propios (sin circulos de Blizzard)", get = function() return db.unitframes.enabled end, set = function(v) db.unitframes.enabled = v; AkameUI:Print("Usa /reload tras cambiar modulos base.") end },
            { type = "toggle", label = "Modulo Marcos de Grupo y Banda", get = function() return db.groupframes.enabled end, set = function(v) db.groupframes.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Barras de Accion (1-5, Mascota, Estancias, MicroMenu)", get = function() return db.actionbars.enabled end, set = function(v) db.actionbars.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Barras de Recursos y Poder Central", get = function() return db.resourcebars.enabled end, set = function(v) db.resourcebars.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Placas de Nombre (Nameplates + Corte de Cast)", get = function() return db.nameplates.enabled end, set = function(v) db.nameplates.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Gestor de Cooldowns y Monitor de Cortes", get = function() return db.cooldowns.enabled end, set = function(v) db.cooldowns.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Minimapa Cuadrado y Cajon de Botones", get = function() return db.minimap.enabled end, set = function(v) db.minimap.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Inventario y Banco Todo-en-Uno", get = function() return db.bags.enabled end, set = function(v) db.bags.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Avisos de Buffs Faltantes", get = function() return db.buffreminders.enabled end, set = function(v) db.buffreminders.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Chat Obsidiana y Barras de Datos (XP / Info)", get = function() return db.chat.enabled end, set = function(v) db.chat.enabled = v; db.databars.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Modulo Medidor Integrado DPS / Sanacion / Amenaza", get = function() return db.meters.enabled end, set = function(v) db.meters.enabled = v; AkameUI:ApplyAll() end },
        },

        unitframes = {
            { type = "header", text = "MARCOS DE UNIDAD INDEPENDIENTES (JUGADOR, OBJETIVO, FOCO, JEFES)" },
            { type = "toggle", label = "Colorear vida por Clase / Reaccion", get = function() return db.unitframes.classColorHealth end, set = function(v) db.unitframes.classColorHealth = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar porcentaje de vida junto al valor", get = function() return db.unitframes.showPercent end, set = function(v) db.unitframes.showPercent = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Retrato Cuadrado / Icono de Clase", get = function() return db.unitframes.showPortraits end, set = function(v) db.unitframes.showPortraits = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Buffs y Debuffs sobre Objetivo y Foco", get = function() return db.unitframes.showAuras end, set = function(v) db.unitframes.showAuras = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho Jugador", min = 150, max = 320, step = 2, get = function() return db.unitframes.playerWidth end, set = function(v) db.unitframes.playerWidth = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto Jugador",  min = 28,  max = 68,  step = 2, get = function() return db.unitframes.playerHeight end, set = function(v) db.unitframes.playerHeight = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho Objetivo",min = 150, max = 320, step = 2, get = function() return db.unitframes.targetWidth end, set = function(v) db.unitframes.targetWidth = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto Objetivo", min = 28,  max = 68,  step = 2, get = function() return db.unitframes.targetHeight end, set = function(v) db.unitframes.targetHeight = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto Barra de Poder en Marco", min = 4, max = 16, step = 1, get = function() return db.unitframes.powerHeight end, set = function(v) db.unitframes.powerHeight = v; AkameUI:ApplyAll() end },
            { type = "header", text = "BARRAS DE CASTEO (JUGADOR, OBJETIVO Y FOCO CON DETECCION DE CORTE)" },
            { type = "toggle", label = "Barra de Casteo Propia del Jugador (con indicador de Latencia)", get = function() return db.unitframes.castbarPlayer end, set = function(v) db.unitframes.castbarPlayer = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Barra de Casteo del Objetivo (resalta CORTAR vs INMUNE)", get = function() return db.unitframes.castbarTarget end, set = function(v) db.unitframes.castbarTarget = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Barra de Casteo del Foco", get = function() return db.unitframes.castbarFocus end, set = function(v) db.unitframes.castbarFocus = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho Castbar Jugador", min = 160, max = 380, step = 4, get = function() return db.unitframes.castWidth end, set = function(v) db.unitframes.castWidth = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto Castbar Jugador",  min = 16,  max = 38,  step = 1, get = function() return db.unitframes.castHeight end, set = function(v) db.unitframes.castHeight = v; AkameUI:ApplyAll() end },
        },

        groupframes = {
            { type = "header", text = "MARCOS DE GRUPO (PARTY 1-4) Y BANDA (RAID 10-40)" },
            { type = "toggle", label = "VISTA PREVIA EN VIVO (ver y ajustar Grupo y Banda estando solo)", get = function() return db.groupframes.previewMode end, set = function(v) db.groupframes.previewMode = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Habilitar Marcos de Grupo (5 jugadores)", get = function() return db.groupframes.partyEnabled end, set = function(v) db.groupframes.partyEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Habilitar Grilla de Banda (Raid 10/25/40)", get = function() return db.groupframes.raidEnabled end, set = function(v) db.groupframes.raidEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Iconos de Rol (Tanque / Sanador / DPS)", get = function() return db.groupframes.showRoleIcons end, set = function(v) db.groupframes.showRoleIcons = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Resaltar Debuffs Disipables (Magia / Maldicion / Veneno / Enfermedad)", get = function() return db.groupframes.showDispellable end, set = function(v) db.groupframes.showDispellable = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Barra de Mana/Poder en Grupo y Banda", get = function() return db.groupframes.showPower end, set = function(v) db.groupframes.showPower = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho Marco Grupo", min = 110, max = 240, step = 4, get = function() return db.groupframes.partyWidth end, set = function(v) db.groupframes.partyWidth = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto Marco Grupo",  min = 26,  max = 56,  step = 2, get = function() return db.groupframes.partyHeight end, set = function(v) db.groupframes.partyHeight = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho Celda Raid",  min = 60,  max = 120, step = 2, get = function() return db.groupframes.raidWidth end, set = function(v) db.groupframes.raidWidth = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto Celda Raid",   min = 26,  max = 56,  step = 2, get = function() return db.groupframes.raidHeight end, set = function(v) db.groupframes.raidHeight = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Columnas de Raid",  min = 2,   max = 8,   step = 1, get = function() return db.groupframes.raidCols end, set = function(v) db.groupframes.raidCols = v; AkameUI:ApplyAll() end },
        },

        actionbars = (function()
            local bCfg = db.actionbars.bars[activeBarKey] or db.actionbars.bars.bar1
            return {
                { type = "header", text = "OPCIONES GENERALES DE BARRAS DE ACCION / PODERES" },
                { type = "button", label = "Abrir Modo Atajos Rapidos (/kb) — Asigna teclas pasando el mouse", btnText = "Activar /kb", onClick = function() mainWin:Hide(); AkameUI:ToggleQuickKeybind() end },
                { type = "toggle", label = "Mostrar Texto de Atajos de Teclado (Hotkeys)", get = function() return db.actionbars.showHotkeys end, set = function(v) db.actionbars.showHotkeys = v; AkameUI:ApplyAll() end },
                { type = "toggle", label = "Abreviar Atajos (Shift->S-, Ctrl->C-, MouseWheel->MWU)", get = function() return db.actionbars.shortenKeys end, set = function(v) db.actionbars.shortenKeys = v; AkameUI:ApplyAll() end },
                { type = "toggle", label = "Mostrar Nombres de Macros en Botones", get = function() return db.actionbars.showMacros end, set = function(v) db.actionbars.showMacros = v; AkameUI:ApplyAll() end },
                { type = "toggle", label = "Tinte Rojo fuera de Rango y Azul sin Mana", get = function() return db.actionbars.rangeTint end, set = function(v) db.actionbars.rangeTint = v; AkameUI:ApplyAll() end },
                { type = "toggle", label = "Mostrar Numeros de Cooldown en Botones", get = function() return db.actionbars.cooldownText end, set = function(v) db.actionbars.cooldownText = v; AkameUI:ApplyAll() end },
                { type = "toggle", label = "Mostrar Casillas Vacias en Barras (desactivalo para ocultar cuadros vacios)", get = function() return db.actionbars.showEmptySlots end, set = function(v) db.actionbars.showEmptySlots = v; AkameUI:ApplyAll() end },
                { type = "header", text = "CONFIGURAR BARRA INDIVIDUAL (TAMANO, COLUMNAS Y VISIBILIDAD)" },
                { type = "choices", label = "Selecciona Barra a Editar", get = function() return activeBarKey end, set = function(v) activeBarKey = v; RenderPage() end,
                  options = {
                      { k = "bar1", l = "Barra 1" }, { k = "bar2", l = "Barra 2" }, { k = "bar3", l = "Barra 3" },
                      { k = "bar4", l = "Barra 4" }, { k = "bar5", l = "Barra 5" }, { k = "pet",  l = "Mascota" },
                      { k = "stance", l = "Estancias" }, { k = "micromenu", l = "MicroMenu" }, { k = "bags", l = "Bolsas" },
                  }
                },
                { type = "toggle", label = "Habilitar esta barra (" .. activeBarKey .. ")", get = function() return bCfg.enabled end, set = function(v) bCfg.enabled = v; AkameUI:ApplyAll() end },
                { type = "slider", label = "Tamano de Boton (" .. activeBarKey .. ")", min = 20, max = 50, step = 1, get = function() return bCfg.size end, set = function(v) bCfg.size = v; AkameUI:ApplyAll() end },
                { type = "slider", label = "Espaciado entre Botones", min = 0, max = 12, step = 1, get = function() return bCfg.spacing end, set = function(v) bCfg.spacing = v; AkameUI:ApplyAll() end },
                { type = "slider", label = "Botones por Fila (1=Vertical, 6=6x2, 12=Horizontal)", min = 1, max = 12, step = 1, get = function() return bCfg.perRow end, set = function(v) bCfg.perRow = v; AkameUI:ApplyAll() end },
                { type = "choices", label = "Modo de Visibilidad", get = function() return bCfg.fadeMode end, set = function(v) bCfg.fadeMode = v; AkameUI:ApplyAll() end,
                  options = { { k = "always", l = "Siempre Visible" }, { k = "mouseover", l = "Atenuar / Mouseover" }, { k = "combat", l = "Solo en Combate" } }
                },
            }
        end)(),

        resourcebars = {
            { type = "header", text = "BARRA DE PODER CENTRAL Y RECURSOS DE CLASE" },
            { type = "toggle", label = "Mostrar Barra Principal de Poder (Mana / Ira / Energia / Poder Runico)", get = function() return db.resourcebars.primaryEnabled end, set = function(v) db.resourcebars.primaryEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Recursos de Clase (Combos / Runas DK / Paladin / Totems)", get = function() return db.resourcebars.classResourceEnabled end, set = function(v) db.resourcebars.classResourceEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Chispa de Regla de 5 Segundos de Regeneracion de Mana", get = function() return db.resourcebars.showFiveSecSpark end, set = function(v) db.resourcebars.showFiveSecSpark = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Lineas de Umbral 25% / 50% / 75% (Marcas de Poder)", get = function() return db.resourcebars.showTicks ~= false end, set = function(v) db.resourcebars.showTicks = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Sub-barra de Mana de Druida en Forma de Oso / Felino", get = function() return db.resourcebars.druidManaEnabled end, set = function(v) db.resourcebars.druidManaEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Barra de Golpe Blanco (Weapon Swing Timer)", get = function() return db.resourcebars.swingTimerEnabled end, set = function(v) db.resourcebars.swingTimerEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mini-barra de Tiempo de Reutilizacion Global (GCD)", get = function() return db.resourcebars.gcdBarEnabled end, set = function(v) db.resourcebars.gcdBarEnabled = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho de Barra de Recursos", min = 150, max = 380, step = 4, get = function() return db.resourcebars.width end, set = function(v) db.resourcebars.width = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto de Barra de Poder",     min = 8,   max = 28,  step = 1, get = function() return db.resourcebars.height end, set = function(v) db.resourcebars.height = v; AkameUI:ApplyAll() end },
            { type = "choices", label = "Formato de Texto de Poder", get = function() return db.resourcebars.textFormat end, set = function(v) db.resourcebars.textFormat = v; AkameUI:ApplyAll() end,
              options = { { k = "both", l = "Valor + %" }, { k = "cur", l = "Solo Valor" }, { k = "curmax", l = "Actual / Max" }, { k = "pct", l = "Solo %" }, { k = "none", l = "Oculto" } }
            },
            { type = "header", text = "COLORES PERSONALIZADOS POR TIPO DE PODER" },
            { type = "color", label = "Color de Mana",         color = db.resourcebars.powerColors.MANA,        onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Color de Ira (Rage)",   color = db.resourcebars.powerColors.RAGE,        onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Color de Energia",      color = db.resourcebars.powerColors.ENERGY,      onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Color de Poder Runico", color = db.resourcebars.powerColors.RUNIC_POWER, onChange = function() AkameUI:ApplyAll() end },
        },

        nameplates = {
            { type = "header", text = "DIMENSIONES E INDICADORES DE PLACAS (NAMEPLATES)" },
            { type = "slider", label = "Ancho de Placa",         min = 90,  max = 210, step = 2,    get = function() return db.nameplates.width end,        set = function(v) db.nameplates.width = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto de Barra de Vida",  min = 8,   max = 24,  step = 1,    get = function() return db.nameplates.height end,       set = function(v) db.nameplates.height = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto de Castbar",        min = 8,   max = 20,  step = 1,    get = function() return db.nameplates.castHeight end,   set = function(v) db.nameplates.castHeight = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Escala del Objetivo",    min = 1.0, max = 1.4, step = 0.05, get = function() return db.nameplates.targetScale end,  set = function(v) db.nameplates.targetScale = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar tus Debuffs encima de la placa del Objetivo", get = function() return db.nameplates.showDebuffs end, set = function(v) db.nameplates.showDebuffs = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Icono y Contador de Mision (Matar / Drop) en Placas", get = function() return db.nameplates.showQuestIcon ~= false end, set = function(v) db.nameplates.showQuestIcon = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Flechas laterales (> <) en el Objetivo actual", get = function() return db.nameplates.showTargetArrows end, set = function(v) db.nameplates.showTargetArrows = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Diferenciar Mobs Casters / Con Mana con color especial", get = function() return db.nameplates.detectCasters end, set = function(v) db.nameplates.detectCasters = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Color de Fase Execute (<20% de vida)", get = function() return db.nameplates.executeEnabled end, set = function(v) db.nameplates.executeEnabled = v; AkameUI:ApplyAll() end },
            { type = "choices", label = "Coloreado por Amenaza (Agro)", get = function() return db.nameplates.threatMode end, set = function(v) db.nameplates.threatMode = v; AkameUI:ApplyAll() end,
              options = { { k = "auto", l = "Automatico (Tank/DPS)" }, { k = "tank", l = "Forzar Tanque" }, { k = "dps", l = "Forzar DPS" }, { k = "off", l = "Desactivado" } }
            },
            { type = "header", text = "COLORES POR TIPO DE BICHOS / NPC Y CORTE DE CAST" },
            { type = "color", label = "Enemigo Hostil Estandar",               color = db.nameplates.colors.hostile,             onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Enemigo Caster / Prioridad de Corte",   color = db.nameplates.colors.caster,              onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Enemigo Elite (+) o Jefe (??)",         color = db.nameplates.colors.elite,               onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Criatura Neutral (Amarillo)",           color = db.nameplates.colors.neutral,             onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "NPC / Unidad Amistosa",                 color = db.nameplates.colors.friendly,            onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Fase Execute (<20% HP)",                color = db.nameplates.colors.execute,             onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Agro Seguro (Tanqueando)",              color = db.nameplates.colors.tankAggro,           onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Agro en Transicion (Ganando/Perdiendo)",color = db.nameplates.colors.tankLosing,          onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "Sin Agro (Tank) / Tienes Agro (DPS)",   color = db.nameplates.colors.tankNoAggro,         onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "CAST INTERRUMPIBLE (LLEVA CORTE)",      color = db.nameplates.colors.castInterruptible,   onChange = function() AkameUI:ApplyAll() end },
            { type = "color", label = "CAST NO INTERRUMPIBLE (ESCUDO INMUNE)", color = db.nameplates.colors.castUninterruptible, onChange = function() AkameUI:ApplyAll() end },
        },

        cooldowns = {
            { type = "header", text = "GESTOR CENTRAL DE COOLDOWNS Y MONITOR DE CORTES" },
            { type = "slider", label = "Tamano de Iconos de Cooldown", min = 24, max = 52, step = 2, get = function() return db.cooldowns.iconSize end, set = function(v) db.cooldowns.iconSize = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Maximo de Iconos Visibles",    min = 4,  max = 14, step = 1, get = function() return db.cooldowns.maxIcons end, set = function(v) db.cooldowns.maxIcons = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Incluir Abalorios (Trinkets equipados)", get = function() return db.cooldowns.showTrinkets end, set = function(v) db.cooldowns.showTrinkets = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Resaltar borde cuando falten < 3s", get = function() return db.cooldowns.procGlow end, set = function(v) db.cooldowns.procGlow = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Ventana Monitor de Cortes (solo muestra skills aprendidos)", get = function() return db.cooldowns.kickTrackerEnabled end, set = function(v) db.cooldowns.kickTrackerEnabled = v; AkameUI:ApplyAll() end },
            { type = "choices", label = "Cuando mostrar Monitor de Cortes", get = function() return db.cooldowns.kickShowMode or "combat_group" end, set = function(v) db.cooldowns.kickShowMode = v; AkameUI:ApplyAll() end,
              options = { { k = "combat_group", l = "Combate o Grupo" }, { k = "group", l = "Solo en Grupo" }, { k = "always", l = "Siempre (si aprendido)" } }
            },
            { type = "toggle", label = "Incluir Aturdimientos (ej. Martillo de Justicia si aprendido)", get = function() return db.cooldowns.kickIncludeStuns end, set = function(v) db.cooldowns.kickIncludeStuns = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho Monitor de Cortes", min = 130, max = 260, step = 5, get = function() return db.cooldowns.kickWidth end, set = function(v) db.cooldowns.kickWidth = v; AkameUI:ApplyAll() end },
        },

        minimap = {
            { type = "header", text = "MINIMAPA CUADRADO MOVIBLE Y CAJON AGRUPADOR DE BOTONES" },
            { type = "toggle", label = "AGRUPAR BOTONES DEL MAPA EN UN SOLO BOTON DESPLEGABLE", get = function() return db.minimap.buttonDrawerEnabled end, set = function(v) db.minimap.buttonDrawerEnabled = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Columnas del Cajon de Botones", min = 2, max = 6, step = 1, get = function() return db.minimap.drawerCols end, set = function(v) db.minimap.drawerCols = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Tamano de Botones en el Cajon", min = 20, max = 36, step = 2, get = function() return db.minimap.drawerBtnSize end, set = function(v) db.minimap.drawerBtnSize = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Tamano del Minimapa", min = 120, max = 220, step = 4, get = function() return db.minimap.size end, set = function(v) db.minimap.size = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Nombre de Zona arriba", get = function() return db.minimap.showZone end, set = function(v) db.minimap.showZone = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Reloj Digital", get = function() return db.minimap.showClock end, set = function(v) db.minimap.showClock = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Coordenadas (X, Y)", get = function() return db.minimap.showCoords end, set = function(v) db.minimap.showCoords = v; AkameUI:ApplyAll() end },
        },

        bags = {
            { type = "header", text = "INVENTARIO Y BANCO UNIFICADOS (ALL-IN-ONE)" },
            { type = "toggle", label = "Usar Bolsas y Banco Unificados de AkameUI", get = function() return db.bags.enabled end, set = function(v) db.bags.enabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Colorear Bordes por Calidad (Verde / Azul / Epico / Legendario)", get = function() return db.bags.showQualityBorder end, set = function(v) db.bags.showQualityBorder = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Nivel de Objeto (iLvl) en Equipo", get = function() return db.bags.showItemLevel end, set = function(v) db.bags.showItemLevel = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Columnas de Inventario", min = 6, max = 14, step = 1, get = function() return db.bags.cols end, set = function(v) db.bags.cols = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Columnas de Banco",      min = 8, max = 18, step = 1, get = function() return db.bags.bankCols end, set = function(v) db.bags.bankCols = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Tamano de Ranuras",      min = 28, max = 46, step = 2, get = function() return db.bags.slotSize end, set = function(v) db.bags.slotSize = v; AkameUI:ApplyAll() end },
        },

        buffreminders = {
            { type = "header", text = "RECORDATORIOS DE BUFFS DE CLASE Y AURAS" },
            { type = "toggle", label = "Estilizar Buffs y Debuffs superiores del Jugador", get = function() return db.buffreminders.skinPlayerAuras end, set = function(v) db.buffreminders.skinPlayerAuras = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Alertar cuando falte Buff de Clase (solo skills aprendidos)", get = function() return db.buffreminders.showReminders end, set = function(v) db.buffreminders.showReminders = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Ocultar Avisos de Buffs automaticamente al entrar en Combate", get = function() return db.buffreminders.hideInCombat ~= false end, set = function(v) db.buffreminders.hideInCombat = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar avisos solo cuando estes en Grupo o Banda", get = function() return db.buffreminders.onlyInCombatGroup end, set = function(v) db.buffreminders.onlyInCombatGroup = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Tamano de Iconos de Aviso", min = 26, max = 56, step = 2, get = function() return db.buffreminders.reminderSize end, set = function(v) db.buffreminders.reminderSize = v; AkameUI:ApplyAll() end },
        },

        chat = {
            { type = "header", text = "CHAT OBSIDIANA, PESTANAS Y BARRAS DE DATOS (XP / INFO)" },
            { type = "slider", label = "Tamano de Fuente del Chat", min = 10, max = 18, step = 1, get = function() return db.chat.fontSize or 12 end, set = function(v) db.chat.fontSize = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Colorear Nombres de Jugadores por Clase en el Chat", get = function() return db.chat.classColorNames end, set = function(v) db.chat.classColorNames = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Formato Limpio de Nombres (sin corchetes [Nombre] ni 'dice:')", get = function() return db.chat.cleanPlayerNames ~= false end, set = function(v) db.chat.cleanPlayerNames = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Abreviar Nombres de Canales ([1.Gen], [2.Com], [G], [H], [B])", get = function() return db.chat.shortChannels end, set = function(v) db.chat.shortChannels = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Hacer URLs, Dominios y Discord clicables para copiar", get = function() return db.chat.clickableURLs end, set = function(v) db.chat.clickableURLs = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Boton [Copiar] Historial de Chat Limpio", get = function() return db.chat.copyButton end, set = function(v) db.chat.copyButton = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Hora [HH:MM] en Mensajes", get = function() return db.chat.timestamps end, set = function(v) db.chat.timestamps = v end },
            { type = "toggle", label = "Barra Superior de XP / Reputacion", get = function() return db.databars.xpRepEnabled end, set = function(v) db.databars.xpRepEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Barra Inferior de Informacion (FPS, MS, Durabilidad, Oro, Amigos)", get = function() return db.databars.infoBarEnabled end, set = function(v) db.databars.infoBarEnabled = v; AkameUI:ApplyAll() end },
        },

        meters = {
            { type = "header", text = "MEDIDOR INTEGRADO DE DPS / SANACION / AMENAZA" },
            { type = "toggle", label = "Mostrar Ventana del Medidor (/akameui dps)", get = function() return db.meters.visible end, set = function(v) db.meters.visible = v; AkameUI:ApplyAll() end },
            { type = "choices", label = "Modo Activo del Medidor", get = function() return db.meters.mode end, set = function(v) db.meters.mode = v; AkameUI:ApplyAll() end,
              options = { { k = "dps", l = "DPS" }, { k = "damage", l = "Dano Total" }, { k = "hps", l = "HPS (Curacion)" }, { k = "threat", l = "Amenaza (%)" } }
            },
            { type = "toggle", label = "Reiniciar datos automaticamente al entrar en combate", get = function() return db.meters.autoResetCombat end, set = function(v) db.meters.autoResetCombat = v end },
            { type = "slider", label = "Ancho del Medidor", min = 170, max = 320, step = 5, get = function() return db.meters.width end, set = function(v) db.meters.width = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Alto del Medidor",  min = 110, max = 280, step = 5, get = function() return db.meters.height end, set = function(v) db.meters.height = v; AkameUI:ApplyAll() end },
        },

        qol = {
            { type = "header", text = "CALIDAD DE VIDA (QOL), CURSOR Y TOOLTIPS" },
            { type = "toggle", label = "Reparar Equipo Automaticamente al abrir Mercader", get = function() return db.qol.autoRepair end, set = function(v) db.qol.autoRepair = v end },
            { type = "toggle", label = "Usar Banco de Hermandad al Reparar si esta permitido", get = function() return db.qol.guildRepair end, set = function(v) db.qol.guildRepair = v end },
            { type = "toggle", label = "Vender Objetos Grises (Chatarra) Automaticamente", get = function() return db.qol.autoSellGrays end, set = function(v) db.qol.autoSellGrays = v end },
            { type = "toggle", label = "Despojo Instantaneo (Fast Auto-Loot)", get = function() return db.qol.fastLoot end, set = function(v) db.qol.fastLoot = v end },
            { type = "toggle", label = "Estilizar Tooltips Obsidiana (Borde de calidad/clase + Barra HP)", get = function() return db.qol.skinTooltips end, set = function(v) db.qol.skinTooltips = v end },
            { type = "toggle", label = "Mostrar Item ID, Spell ID e iLvl en Tooltips", get = function() return db.qol.tooltipShowIDs end, set = function(v) db.qol.tooltipShowIDs = v end },
            { type = "toggle", label = "Anclar Tooltip al Cursor del Mouse", get = function() return db.qol.tooltipCursor end, set = function(v) db.qol.tooltipCursor = v end },
            { type = "toggle", label = "Anillo Luminoso en el Cursor + Pulso de GCD", get = function() return db.qol.cursorRingEnabled end, set = function(v) db.qol.cursorRingEnabled = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Atenuar Mapa Mundial al caminar y mostrar Coordenadas", get = function() return db.qol.mapFadeMoving end, set = function(v) db.qol.mapFadeMoving = v; db.qol.mapCoords = v end },
            { type = "header", text = "BLIZZARD SKINS+, QUICKDRAW, TIMER MAZMORRA Y SOCIAL" },
            { type = "toggle", label = "Blizzard Skins+ Completo (Libro Hechizos, Personaje, Talentos, Misiones, Social, ESC)", get = function() return db.extras.skinBlizzard end, set = function(v) db.extras.skinBlizzard = v; AkameUI:ApplyAll() end },
            { type = "header", text = "SEGUIMIENTO DE MISIONES Y OBJETIVOS (QUEST TRACKER)" },
            { type = "toggle", label = "Activar Panel Movible de Misiones y Objetivos", get = function() return db.qol.skinQuestTracker end, set = function(v) db.qol.skinQuestTracker = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Mostrar Fondo Oscuro detras de la Lista de Misiones", get = function() return db.qol.questTrackerBg ~= false end, set = function(v) db.qol.questTrackerBg = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Opacidad del Fondo de Misiones", min = 0.0, max = 0.95, step = 0.05, get = function() return db.qol.questTrackerAlpha or 0.62 end, set = function(v) db.qol.questTrackerAlpha = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Ancho del Panel de Misiones", min = 190, max = 340, step = 4, get = function() return db.qol.questTrackerWidth or 242 end, set = function(v) db.qol.questTrackerWidth = v; AkameUI:ApplyAll() end },
            { type = "slider", label = "Tamano de Fuente de Misiones", min = 9, max = 14, step = 0.5, get = function() return db.qol.questTrackerFontSize or 10.5 end, set = function(v) db.qol.questTrackerFontSize = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Anillo Radial Quickdraw (/quickdraw o /qd)", get = function() return db.extras.quickdraw end, set = function(v) db.extras.quickdraw = v end },
            { type = "button", label = "Probar Menu Radial Quickdraw ahora mismo", btnText = "Abrir /qd", onClick = function() mainWin:Hide(); AkameUI:ToggleQuickdraw() end },
            { type = "toggle", label = "Timer Compacto de Mazmorra / Heroica / Raid", get = function() return db.extras.instanceTimer end, set = function(v) db.extras.instanceTimer = v; AkameUI:ApplyAll() end },
            { type = "toggle", label = "Panel Rapido de Amigos/Hermandad (Clic Der. en Barra Info) y Contactos de Correo", get = function() return db.extras.socialPopup end, set = function(v) db.extras.socialPopup = v; db.extras.mailContacts = v end },
        },

        profiles = {
            { type = "header", text = "DISENOS RAPIDOS POR ROL, DUAL-SPEC Y EXPORTACION DE PERFILES" },
            { type = "button", label = "Aplicar Diseno Estandar DPS / Tanque",   btnText = "Aplicar DPS/Tank", onClick = function() AkameUI:ApplyLayoutPreset("dps") end },
            { type = "button", label = "Aplicar Diseno Sanador (Grupo Centrado)",btnText = "Aplicar Healer",   onClick = function() AkameUI:ApplyLayoutPreset("healer") end },
            { type = "button", label = "Aplicar Diseno Compacto Minimalista",    btnText = "Aplicar Compacto", onClick = function() AkameUI:ApplyLayoutPreset("compact") end },
            { type = "toggle", label = "Cambiar Diseno automaticamente con Doble Especializacion (Spec 1 DPS / Spec 2 Healer)", get = function() return db.extras.dualSpecSwitch end, set = function(v) db.extras.dualSpecSwitch = v end },
            { type = "profilebox" },
            { type = "button", label = "Restaurar absolutamente toda AkameUI v3.1 de fabrica", btnText = "Reset Total", onClick = function() AkameUI:ResetToDefaults(); RenderPage() end },
        },
    }
end

-------------------------------------------------------------------------------
-- Renderizadores visuales de Widgets en ScrollChild
-------------------------------------------------------------------------------
local function RenderRowWidget(row, y)
    local w = 610
    if row.type == "header" then
        local f = CreateFrame("Frame", nil, scrollChild)
        f:SetSize(w, 24)
        f:SetPoint("TOPLEFT", 12, y)
        local fs = f:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(fs, 10.5, "OUTLINE", true)
        fs:SetPoint("BOTTOMLEFT", 0, 4)
        fs:SetText("|cff" .. AkameUI.Colors.accentHex .. row.text .. "|r")
        local line = AkameUI:CreateSolidTexture(f, "ARTWORK", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.35)
        line:SetPoint("BOTTOMLEFT", 0, 0)
        line:SetPoint("BOTTOMRIGHT", 0, 0)
        line:SetHeight(1)
        table.insert(activeWidgets, f)
        return y - 30
    end

    if row.type == "toggle" then
        local f = CreateFrame("Button", nil, scrollChild)
        f:SetSize(w, 28)
        f:SetPoint("TOPLEFT", 12, y)
        AkameUI:CreateBackdrop(f, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local box = CreateFrame("Frame", nil, f)
        box:SetSize(34, 16)
        box:SetPoint("RIGHT", -10, 0)

        local lbl = f:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10.5, "", false)
        lbl:SetPoint("LEFT", 10, 0)
        lbl:SetPoint("RIGHT", box, "LEFT", -10, 0)
        lbl:SetJustifyH("LEFT")
        lbl:SetText(row.label)

        local knob = AkameUI:CreateSolidTexture(box, "OVERLAY", 1, 1, 1, 1)
        knob:SetSize(12, 12)

        local function RefreshToggle()
            local val = row.get() and true or false
            if val then
                AkameUI:CreateBackdrop(box, AkameUI.Colors.accent, AkameUI.Colors.accentHover, 1)
                knob:ClearAllPoints()
                knob:SetPoint("RIGHT", box, "RIGHT", -2, 0)
            else
                AkameUI:CreateBackdrop(box, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
                knob:ClearAllPoints()
                knob:SetPoint("LEFT", box, "LEFT", 2, 0)
            end
        end
        f:SetScript("OnClick", function()
            row.set(not row.get())
            RefreshToggle()
        end)
        RefreshToggle()
        table.insert(activeWidgets, f)
        return y - 32
    end

    if row.type == "slider" then
        local f = CreateFrame("Frame", nil, scrollChild)
        f:SetSize(w, 42)
        f:SetPoint("TOPLEFT", 12, y)
        AkameUI:CreateBackdrop(f, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local lbl = f:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10, "", false)
        lbl:SetPoint("TOPLEFT", 10, -6)
        lbl:SetText(row.label)

        local valFS = f:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(valFS, 10, "OUTLINE", true)
        valFS:SetPoint("TOPRIGHT", -12, -6)
        valFS:SetTextColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3])

        local sl = CreateFrame("Slider", nil, f)
        sl:SetSize(w - 24, 10)
        sl:SetPoint("BOTTOMLEFT", 12, 7)
        sl:SetOrientation("HORIZONTAL")
        sl:SetMinMaxValues(row.min, row.max)
        sl:SetValueStep(row.step or 1)
        AkameUI:CreateBackdrop(sl, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

        local thumb = sl:CreateTexture(nil, "OVERLAY")
        thumb:SetTexture(AkameUI.Media.SOLID)
        thumb:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        thumb:SetSize(12, 14)
        sl:SetThumbTexture(thumb)

        local initVal = tonumber(row.get()) or row.min
        sl:SetValue(initVal)
        valFS:SetText((row.step and row.step < 1) and string.format("%.2f", initVal) or tostring(math.floor(initVal + 0.5)))

        sl:SetScript("OnValueChanged", function(_, v)
            local st = row.step or 1
            local snapped = math.floor((v / st) + 0.5) * st
            valFS:SetText((st < 1) and string.format("%.2f", snapped) or tostring(math.floor(snapped + 0.5)))
            row.set(snapped)
        end)

        table.insert(activeWidgets, f)
        return y - 46
    end

    if row.type == "color" then
        local f = CreateFrame("Button", nil, scrollChild)
        f:SetSize(w, 28)
        f:SetPoint("TOPLEFT", 12, y)
        AkameUI:CreateBackdrop(f, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local lbl = f:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10.5, "", false)
        lbl:SetPoint("LEFT", 10, 0)
        lbl:SetText(row.label)

        local sw = CreateFrame("Frame", nil, f)
        sw:SetSize(44, 18)
        sw:SetPoint("RIGHT", -10, 0)
        AkameUI:CreateBackdrop(sw, { row.color[1], row.color[2], row.color[3], 1 }, { 1, 1, 1, 0.85 }, 1)

        f:SetScript("OnClick", function()
            AkameUI:OpenColorPicker(row.color, function(r, g, b)
                sw:SetBackdropColor(r, g, b, 1)
                if row.onChange then row.onChange(r, g, b) end
            end)
        end)

        table.insert(activeWidgets, f)
        return y - 32
    end

    if row.type == "choices" then
        local f = CreateFrame("Frame", nil, scrollChild)
        f:SetSize(w, 48)
        f:SetPoint("TOPLEFT", 12, y)
        AkameUI:CreateBackdrop(f, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local lbl = f:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10, "", true)
        lbl:SetPoint("TOPLEFT", 10, -5)
        lbl:SetText(row.label)

        local n = #row.options
        local gap = 4
        local bw = math.floor((w - 20 - (n - 1) * gap) / n)
        local cur = row.get()
        for i, opt in ipairs(row.options) do
            local b = CreateFrame("Button", nil, f)
            b:SetSize(bw, 20)
            b:SetPoint("BOTTOMLEFT", 10 + (i - 1) * (bw + gap), 5)
            local isSel = (cur == opt.k)
            AkameUI:CreateBackdrop(b, isSel and AkameUI.Colors.accent or AkameUI.Colors.bg, isSel and AkameUI.Colors.accentHover or AkameUI.Colors.border, 1)
            local bfs = b:CreateFontString(nil, "OVERLAY")
            AkameUI:SetFont(bfs, 9, "", isSel)
            bfs:SetPoint("CENTER", 0, 0)
            bfs:SetText(opt.l)
            b:SetScript("OnClick", function()
                row.set(opt.k)
                RenderPage()
            end)
        end

        table.insert(activeWidgets, f)
        return y - 52
    end

    if row.type == "button" then
        local f = CreateFrame("Frame", nil, scrollChild)
        f:SetSize(w, 30)
        f:SetPoint("TOPLEFT", 12, y)
        AkameUI:CreateBackdrop(f, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local lbl = f:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10.5, "", false)
        lbl:SetPoint("LEFT", 10, 0)
        lbl:SetText(row.label)

        local btn = CreateFrame("Button", nil, f)
        btn:SetSize(130, 20)
        btn:SetPoint("RIGHT", -8, 0)
        AkameUI:CreateBackdrop(btn, AkameUI.Colors.accent, AkameUI.Colors.accentHover, 1)
        local bfs = btn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(bfs, 9.5, "", true)
        bfs:SetPoint("CENTER", 0, 0)
        bfs:SetText(row.btnText or "Ejecutar")
        btn:SetScript("OnClick", row.onClick)

        table.insert(activeWidgets, f)
        return y - 34
    end

    if row.type == "profilebox" then
        local f = CreateFrame("Frame", nil, scrollChild)
        f:SetSize(w, 130)
        f:SetPoint("TOPLEFT", 12, y)
        AkameUI:CreateBackdrop(f, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local eb = CreateFrame("EditBox", nil, f)
        eb:SetMultiLine(true)
        eb:SetSize(w - 24, 78)
        eb:SetPoint("TOPLEFT", 12, -10)
        eb:SetAutoFocus(false)
        AkameUI:SetFont(eb, 9.5, "", false)
        AkameUI:CreateBackdrop(eb, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

        local expBtn = CreateFrame("Button", nil, f)
        expBtn:SetSize(160, 22)
        expBtn:SetPoint("BOTTOMLEFT", 12, 8)
        AkameUI:CreateBackdrop(expBtn, AkameUI.Colors.panelLight, AkameUI.Colors.accent, 1)
        local efs = expBtn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(efs, 9.5, "", true)
        efs:SetPoint("CENTER", 0, 0)
        efs:SetText("Generar String Exportacion")
        expBtn:SetScript("OnClick", function()
            eb:SetText(AkameUI:ExportProfileString())
            eb:SetFocus()
            eb:HighlightText()
        end)

        local impBtn = CreateFrame("Button", nil, f)
        impBtn:SetSize(160, 22)
        impBtn:SetPoint("LEFT", expBtn, "RIGHT", 10, 0)
        AkameUI:CreateBackdrop(impBtn, AkameUI.Colors.accent, AkameUI.Colors.accentHover, 1)
        local ifs = impBtn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(ifs, 9.5, "", true)
        ifs:SetPoint("CENTER", 0, 0)
        ifs:SetText("Importar String Pegado")
        impBtn:SetScript("OnClick", function()
            local ok, err = AkameUI:ImportProfileString(eb:GetText())
            if ok then
                AkameUI:Print("Perfil importado exitosamente.")
                RenderPage()
            else
                AkameUI:PrintError("Error al importar: " .. tostring(err))
            end
        end)

        table.insert(activeWidgets, f)
        return y - 136
    end

    return y
end

RenderPage = function()
    if not mainWin or not scrollChild then return end
    ClearContent()

    for _, tb in ipairs(tabButtons) do
        if searchQuery == "" and tb.key == activeTab then
            tb:SetBackdropColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.28)
            tb:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
            tb.fs:SetTextColor(1, 1, 1)
        else
            tb:SetBackdropColor(AkameUI.Colors.panel[1], AkameUI.Colors.panel[2], AkameUI.Colors.panel[3], 0.85)
            tb:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            tb.fs:SetTextColor(0.75, 0.78, 0.85)
        end
    end

    local schemas = BuildCatalogSchemas()
    local y = -8

    if searchQuery ~= "" then
        y = RenderRowWidget({ type = "header", text = "RESULTADOS DE BUSQUEDA: '" .. searchQuery:upper() .. "'" }, y)
        local hits = 0
        for _, tabDef in ipairs(TABS) do
            local rows = schemas[tabDef.key] or {}
            for _, r in ipairs(rows) do
                if r.label and r.label:lower():find(searchQuery, 1, true) then
                    hits = hits + 1
                    y = RenderRowWidget(r, y)
                end
            end
        end
        if hits == 0 then
            y = RenderRowWidget({ type = "header", text = "Sin coincidencias. Prueba otra palabra clave." }, y)
        end
    else
        local rows = schemas[activeTab] or {}
        for _, r in ipairs(rows) do
            y = RenderRowWidget(r, y)
        end
    end

    scrollChild:SetHeight(math.max(480, math.abs(y) + 24))
end

-------------------------------------------------------------------------------
-- Construcción de la Ventana Principal (860x570 con fondo eui_panel_bg.tga)
-------------------------------------------------------------------------------
local function CreateOptionsDashboard()
    if mainWin then return mainWin end

    local f = CreateFrame("Frame", "AkameUI_OptionsFrame", UIParent)
    f:SetSize(860, 570)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    AkameUI:CreateBackdrop(f, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    table.insert(UISpecialFrames, "AkameUI_OptionsFrame")

    local bgTex = f:CreateTexture(nil, "BACKGROUND")
    bgTex:SetPoint("TOPLEFT", 1, -1)
    bgTex:SetPoint("BOTTOMRIGHT", -1, 1)
    bgTex:SetTexture(AkameUI.Media.PANEL_BG)
    bgTex:SetAlpha(0.32)

    local topAccent = AkameUI:CreateSolidTexture(f, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetHeight(2)
    f.topAccent = topAccent

    -- Header superior
    local logo = f:CreateTexture(nil, "ARTWORK")
    logo:SetSize(124, 30)
    logo:SetPoint("TOPLEFT", 14, -10)
    logo:SetTexture(AkameUI.Media.LOGO_FULL)

    local verFS = f:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(verFS, 10, "OUTLINE", true)
    verFS:SetPoint("LEFT", logo, "RIGHT", 8, -2)
    verFS:SetText("|cff9ca3afSuite v" .. AkameUI.Version .. "|r")

    -- Buscador Global en Vivo
    local sb = CreateFrame("EditBox", "AkameUI_GlobalSearchBox", f)
    sb:SetSize(230, 22)
    sb:SetPoint("TOPLEFT", 232, -14)
    sb:SetAutoFocus(false)
    sb:SetTextInsets(6, 6, 2, 2)
    AkameUI:SetFont(sb, 10.5, "", false)
    AkameUI:CreateBackdrop(sb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

    local ph = sb:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(ph, 10, "", false)
    ph:SetPoint("LEFT", 6, 0)
    ph:SetTextColor(0.50, 0.52, 0.60)
    ph:SetText("Buscar opcion (corte, color, mapa)...")

    sb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    sb:SetScript("OnTextChanged", function(self)
        searchQuery = (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
        if searchQuery == "" then ph:Show() else ph:Hide() end
        RenderPage()
    end)

    -- Botones rápidos superiores (Mover UI, Editar al Clic, Atajos /kb, Asistente, Cerrar)
    local function TopBtn(label, xRight, w, accentStyle, fn)
        local b = CreateFrame("Button", nil, f)
        b:SetSize(w, 22)
        b:SetPoint("TOPRIGHT", xRight, -14)
        AkameUI:CreateBackdrop(b, accentStyle and AkameUI.Colors.accent or AkameUI.Colors.panelLight, accentStyle and AkameUI.Colors.accentHover or AkameUI.Colors.border, 1)
        local fs = b:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(fs, 9.5, "", true)
        fs:SetPoint("CENTER", 0, 0)
        fs:SetText(label)
        b:SetScript("OnClick", fn)
        return b
    end

    TopBtn("X",            -10,  24, false, function() f:Hide() end)
    TopBtn("Asistente",    -40,  72, false, function() f:Hide(); AkameUI:ShowSetupWizard() end)
    TopBtn("Atajos (/kb)", -118, 84, false, function() f:Hide(); AkameUI:ToggleQuickKeybind() end)
    TopBtn("Clic-Editar",  -208, 82, false, function() f:Hide(); AkameUI:ToggleClickToEdit() end)
    TopBtn("Mover UI",     -296, 84, true,  function() f:Hide(); AkameUI:SetEditMode(true) end)

    -- Sidebar izquierdo (14 pestañas)
    local sidebar = CreateFrame("Frame", nil, f)
    sidebar:SetSize(188, 506)
    sidebar:SetPoint("TOPLEFT", 10, -52)
    AkameUI:CreateBackdrop(sidebar, AkameUI.Colors.sidebar, AkameUI.Colors.border, 1)

    for i, t in ipairs(TABS) do
        local tb = CreateFrame("Button", nil, sidebar)
        tb:SetSize(172, 31)
        tb:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 35)
        AkameUI:CreateBackdrop(tb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        local fs = tb:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(fs, 10, "", true)
        fs:SetPoint("LEFT", 10, 0)
        fs:SetText(t.label)
        tb.key, tb.fs = t.key, fs
        tb:SetScript("OnClick", function()
            activeTab = t.key
            if sb:GetText() ~= "" then sb:SetText("") end
            searchQuery = ""
            RenderPage()
        end)
        tabButtons[i] = tb
    end

    -- Área de contenido con ScrollFrame
    local contentWrap = CreateFrame("Frame", nil, f)
    contentWrap:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 8, 0)
    contentWrap:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 12)
    AkameUI:CreateBackdrop(contentWrap, { 0.04, 0.04, 0.06, 0.80 }, AkameUI.Colors.border, 1)

    local sf = CreateFrame("ScrollFrame", "AkameUI_OptionsScroll", contentWrap, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 4, -6)
    sf:SetPoint("BOTTOMRIGHT", -26, 6)

    scrollChild = CreateFrame("Frame", nil, sf)
    scrollChild:SetSize(624, 500)
    sf:SetScrollChild(scrollChild)

    f:Hide()
    mainWin = f
    return f
end

function AkameUI:OpenOptions(tabKey)
    local w = CreateOptionsDashboard()
    if tabKey then activeTab = tabKey end
    w:Show()
    RenderPage()
end

function AkameUI:ToggleOptions()
    local w = CreateOptionsDashboard()
    if w:IsShown() then
        w:Hide()
    else
        w:Show()
        RenderPage()
    end
end

function OPT:Apply()
    -- No llamar RenderPage() aqui durante ApplyAll(), o destruiria sliders/colorpickers mientras el usuario los arrastra.
    if mainWin and mainWin.topAccent then
        mainWin.topAccent:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    end
end

function OPT:Init()
end

AkameUI:RegisterModule("Options", OPT)
