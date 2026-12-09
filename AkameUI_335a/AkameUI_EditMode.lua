-------------------------------------------------------------------------------
-- AkameUI_EditMode.lua
-- EllesmereUI-style Unlock / Edit Mode for WoW 3.3.5a (Interface 30300).
-- Displays an alignment grid and crimson draggable mover boxes for:
--   PlayerFrame, TargetFrame, FocusFrame, CastingBarFrame,
--   AkameUI_CooldownBar, and MinimapCluster.
-- Saves exact (point, x, y) in AkameUIDB.positions and restores on login.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local EM = {}
local isUnlocked = false
local gridFrame = nil
local bannerFrame = nil
local movers = {}

-------------------------------------------------------------------------------
-- Movable Frame Definitions
-------------------------------------------------------------------------------
local function GetMovableSpecs()
    return {
        {
            key = "Player",
            label = "Jugador (PlayerFrame)",
            getTarget = function() return PlayerFrame end,
            width = 204,
            height = 42,
        },
        {
            key = "Target",
            label = "Objetivo (TargetFrame)",
            getTarget = function() return TargetFrame end,
            width = 204,
            height = 42,
        },
        {
            key = "Focus",
            label = "Foco (FocusFrame)",
            getTarget = function() return FocusFrame end,
            width = 170,
            height = 36,
        },
        {
            key = "Castbar",
            label = "Castbar",
            getTarget = function() return CastingBarFrame end,
            width = (AkameUI.db and AkameUI.db.castbar and AkameUI.db.castbar.width) or 260,
            height = (AkameUI.db and AkameUI.db.castbar and AkameUI.db.castbar.height) or 26,
        },
        {
            key = "Cooldowns",
            label = "Cooldowns",
            getTarget = function() return AkameUI_CooldownBar end,
            width = 260,
            height = 40,
        },
        {
            key = "Minimap",
            label = "Minimapa (Minimap)",
            getTarget = function() return MinimapCluster end,
            width = 160,
            height = 170,
        },
    }
end

-------------------------------------------------------------------------------
-- Apply a single saved position safely (outside combat)
-------------------------------------------------------------------------------
local function ApplySavedPosition(spec)
    if InCombatLockdown() then return end
    local positions = AkameUI.db and AkameUI.db.positions
    if not positions then return end

    local pos = positions[spec.key]
    if not pos or not pos.point then return end

    local target = spec.getTarget()
    if not target then return end

    if target.SetMovable then
        target:SetMovable(true)
    end
    if target.SetUserPlaced then
        pcall(target.SetUserPlaced, target, true)
    end
    target:ClearAllPoints()
    target:SetPoint(pos.point, UIParent, pos.point, pos.x or 0, pos.y or 0)
end

-------------------------------------------------------------------------------
-- Create Subtle Alignment Grid (EllesmereUI style)
-------------------------------------------------------------------------------
local function CreateGrid()
    if gridFrame then return gridFrame end

    local f = CreateFrame("Frame", "AkameUI_EditModeGrid", UIParent)
    f:SetAllPoints(UIParent)
    f:SetFrameStrata("BACKGROUND")
    f:Hide()

    local screenW = UIParent:GetWidth() or 1280
    local screenH = UIParent:GetHeight() or 720
    local cols = 16
    local rows = 10

    for i = 1, cols - 1 do
        local isCenter = (i == cols / 2)
        local line = AkameUI:CreateSolidTexture(f, "BACKGROUND",
            isCenter and AkameUI.Colors.accent[1] or 1,
            isCenter and AkameUI.Colors.accent[2] or 1,
            isCenter and AkameUI.Colors.accent[3] or 1,
            isCenter and 0.45 or 0.08)
        line:SetWidth(1)
        line:SetPoint("TOP", f, "TOPLEFT", (screenW / cols) * i, 0)
        line:SetPoint("BOTTOM", f, "BOTTOMLEFT", (screenW / cols) * i, 0)
    end

    for j = 1, rows - 1 do
        local isCenter = (j == rows / 2)
        local line = AkameUI:CreateSolidTexture(f, "BACKGROUND",
            isCenter and AkameUI.Colors.accent[1] or 1,
            isCenter and AkameUI.Colors.accent[2] or 1,
            isCenter and AkameUI.Colors.accent[3] or 1,
            isCenter and 0.45 or 0.08)
        line:SetHeight(1)
        line:SetPoint("LEFT", f, "BOTTOMLEFT", 0, (screenH / rows) * j)
        line:SetPoint("RIGHT", f, "BOTTOMRIGHT", 0, (screenH / rows) * j)
    end

    gridFrame = f
    return f
end

-------------------------------------------------------------------------------
-- Create Top Control Banner for Edit Mode
-------------------------------------------------------------------------------
local function CreateBanner()
    if bannerFrame then return bannerFrame end

    local b = CreateFrame("Frame", "AkameUI_EditModeBanner", UIParent)
    b:SetWidth(460)
    b:SetHeight(56)
    b:SetPoint("TOP", UIParent, "TOP", 0, -24)
    b:SetFrameStrata("DIALOG")
    AkameUI:CreateBackdrop(b, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
    b:Hide()

    local title = b:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(title, 12, "OUTLINE", true)
    title:SetPoint("TOP", b, "TOP", 0, -7)
    title:SetText("|cffdc2626AKAMEUI EDIT MODE|r  —  Arrastra los marcos rojos")

    local lockBtn = CreateFrame("Button", nil, b)
    lockBtn:SetWidth(155)
    lockBtn:SetHeight(22)
    lockBtn:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 68, 7)
    AkameUI:CreateBackdrop(lockBtn, AkameUI.Colors.accent, AkameUI.Colors.accentHover, 1)
    local lockFS = lockBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(lockFS, 10, "", true)
    lockFS:SetPoint("CENTER", lockBtn, "CENTER", 0, 0)
    lockFS:SetText("Guardar y Bloquear")
    lockBtn:SetScript("OnClick", function()
        AkameUI:SetEditMode(false)
    end)

    local resetBtn = CreateFrame("Button", nil, b)
    resetBtn:SetWidth(155)
    resetBtn:SetHeight(22)
    resetBtn:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -68, 7)
    AkameUI:CreateBackdrop(resetBtn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local resetFS = resetBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(resetFS, 10, "", true)
    resetFS:SetPoint("CENTER", resetBtn, "CENTER", 0, 0)
    resetFS:SetText("Restaurar Posiciones")
    resetBtn:SetScript("OnClick", function()
        if AkameUI.db then
            AkameUI.db.positions = {}
        end
        AkameUI:SetEditMode(false)
        AkameUI:Print("Posiciones restauradas. Usa |cffdc2626/reload|r para restablecer marcos de Blizzard por defecto.")
    end)

    bannerFrame = b
    return b
end

-------------------------------------------------------------------------------
-- Create or Sync a Draggable Crimson Mover Box
-------------------------------------------------------------------------------
local function SyncMoverToTarget(mover, spec)
    local target = spec.getTarget()
    local pos = AkameUI.db and AkameUI.db.positions and AkameUI.db.positions[spec.key]

    mover:SetWidth(spec.width)
    mover:SetHeight(spec.height)
    mover:ClearAllPoints()

    if pos and pos.point then
        mover:SetPoint(pos.point, UIParent, pos.point, pos.x or 0, pos.y or 0)
        mover._coords:SetText(string.format("(%d, %d)", pos.x or 0, pos.y or 0))
    elseif target and target:GetCenter() then
        local cx, cy = target:GetCenter()
        local ux, uy = UIParent:GetCenter()
        local scale = target:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local rx = math.floor((cx * scale - ux) + 0.5)
        local ry = math.floor((cy * scale - uy) + 0.5)
        mover:SetPoint("CENTER", UIParent, "CENTER", rx, ry)
        mover._coords:SetText(string.format("(%d, %d)", rx, ry))
    else
        mover:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        mover._coords:SetText("(0, 0)")
    end
end

local function CreateMover(spec)
    if movers[spec.key] then
        SyncMoverToTarget(movers[spec.key], spec)
        return movers[spec.key]
    end

    local m = CreateFrame("Frame", "AkameUI_Mover_" .. spec.key, UIParent)
    m:SetWidth(spec.width)
    m:SetHeight(spec.height)
    m:SetFrameStrata("DIALOG")
    m:SetClampedToScreen(true)
    m:EnableMouse(true)
    m:SetMovable(true)
    m:RegisterForDrag("LeftButton")
    AkameUI:CreateBackdrop(m, { 0.863, 0.149, 0.149, 0.30 }, AkameUI.Colors.accent, 1)

    local lbl = m:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(lbl, 11, "OUTLINE", true)
    lbl:SetPoint("CENTER", m, "CENTER", 0, 6)
    lbl:SetTextColor(1, 1, 1, 1)
    lbl:SetText(spec.label)
    m._label = lbl

    local coords = m:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(coords, 9.5, "OUTLINE", false)
    coords:SetPoint("TOP", lbl, "BOTTOM", 0, -2)
    coords:SetTextColor(0.95, 0.80, 0.80, 1)
    m._coords = coords

    m:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.863, 0.149, 0.149, 0.48)
        self:SetBackdropBorderColor(1, 0.35, 0.35, 1)
    end)
    m:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.863, 0.149, 0.149, 0.30)
        self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    end)

    m:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() then
            self:StartMoving()
        end
    end)

    m:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if InCombatLockdown() then return end

        local cx, cy = self:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and cy and ux and uy then
            local rx = math.floor((cx - ux) + 0.5)
            local ry = math.floor((cy - uy) + 0.5)

            if not AkameUI.db.positions then
                AkameUI.db.positions = {}
            end
            AkameUI.db.positions[spec.key] = {
                point = "CENTER",
                x = rx,
                y = ry,
            }

            self:ClearAllPoints()
            self:SetPoint("CENTER", UIParent, "CENTER", rx, ry)
            self._coords:SetText(string.format("(%d, %d)", rx, ry))

            ApplySavedPosition(spec)
        end
    end)

    m:Hide()
    movers[spec.key] = m
    SyncMoverToTarget(m, spec)
    return m
end

-------------------------------------------------------------------------------
-- Public API: SetEditMode / ToggleEditMode
-------------------------------------------------------------------------------
function AkameUI:SetEditMode(state)
    if state and InCombatLockdown() then
        self:Print("|cffff5555No puedes desbloquear marcos en combate.|r")
        return
    end

    isUnlocked = state and true or false
    local grid = CreateGrid()
    local banner = CreateBanner()

    if isUnlocked then
        -- Hide options panel while dragging so screen is clear
        if AkameUI_OptionsFrame and AkameUI_OptionsFrame:IsShown() then
            AkameUI_OptionsFrame:Hide()
        end
        if self.Modules.Cooldowns and self.Modules.Cooldowns.SetPreviewMode then
            self.Modules.Cooldowns:SetPreviewMode(true)
        end

        grid:Show()
        banner:Show()
        for _, spec in ipairs(GetMovableSpecs()) do
            local m = CreateMover(spec)
            m:Show()
        end
        self:Print("Modo Edicion |cff22c55eACTIVADO|r. Arrastra los marcos rojos y pulsa Guardar.")
    else
        grid:Hide()
        banner:Hide()
        for _, m in pairs(movers) do
            m:Hide()
        end
        if self.Modules.Cooldowns and self.Modules.Cooldowns.SetPreviewMode then
            self.Modules.Cooldowns:SetPreviewMode(false)
        end
        EM:Apply()
        self:Print("Modo Edicion |cffdc2626BLOQUEADO|r. Posiciones guardadas.")
    end
end

function AkameUI:ToggleEditMode()
    self:SetEditMode(not isUnlocked)
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function EM:Apply()
    if InCombatLockdown() then return end
    for _, spec in ipairs(GetMovableSpecs()) do
        ApplySavedPosition(spec)
    end
end

function EM:Init()
    self:Apply()

    for _, fnName in ipairs({ "UIParent_ManageFramePositions", "PlayerFrame_ToPlayerArt", "PlayerFrame_ResetPosition" }) do
        if type(_G[fnName]) == "function" then
            hooksecurefunc(fnName, function()
                if not InCombatLockdown() then
                    EM:Apply()
                end
            end)
        end
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then
            EM:Apply()
        elseif isUnlocked then
            AkameUI:SetEditMode(false)
        end
    end)
end

AkameUI:RegisterModule("EditMode", EM)
