-------------------------------------------------------------------------------
-- AkameUI_UnlockMode.lua (v3.0.0 - Ellesmere Unlock Mode & Click-to-Edit)
-- Modo Desbloqueo Visual con movimiento EN VIVO de todos los marcos (Player,
-- Target, Minimap, Barras 1-5, Recursos, Grupo, Raid, Castbars, Cooldowns),
-- Vista Previa completa, Inspector de Precision 1px y Click-to-Edit (/euiedit).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local UM = {}
local isUnlocked = false
local isClickEdit = false
local gridFrame, bannerFrame, clickBanner
local movers = {}
local clickOverlays = {}
local selectedKey = nil

local function UpdateInspectorUI()
    if not bannerFrame then return end
    if not selectedKey or not AkameUI.MoverSpecs[selectedKey] then
        bannerFrame.selText:SetText("Haz clic o arrastra cualquier marco para ajuste fino (1px)")
        return
    end
    local spec = AkameUI.MoverSpecs[selectedKey]
    local _, x, y, sc = AkameUI:GetMoverPosition(selectedKey)
    bannerFrame.selText:SetText(string.format("|cff%s%s|r   X: %d   Y: %d   Escala: %.2fx", AkameUI.Colors.accentHex, spec.label, x, y, sc or 1))
end

local function SaveAndMoveLive(key, point, rx, ry, newScale)
    AkameUI.db.positions = AkameUI.db.positions or {}
    local cur = AkameUI.db.positions[key]
    local sc = newScale or (cur and cur.scale) or 1.0
    AkameUI.db.positions[key] = { point = point, x = rx, y = ry, scale = sc }

    AkameUI:ApplyMoverPosition(key)

    local m = movers[key]
    if m then
        m:ClearAllPoints()
        m:SetPoint(point, UIParent, point, rx, ry)
        m._coords:SetText(string.format("(%d, %d)", rx, ry))
    end
    UpdateInspectorUI()
end

local function NudgeSelected(dx, dy, dScale)
    if not selectedKey or InCombatLockdown() then return end
    local pt, x, y, sc = AkameUI:GetMoverPosition(selectedKey)
    local mult = IsShiftKeyDown() and 10 or 1
    local ns = math.max(0.55, math.min(1.65, (sc or 1.0) + (dScale or 0)))
    SaveAndMoveLive(selectedKey, pt, x + (dx * mult), y + (dy * mult), ns)
end

local function EnsureGrid()
    if gridFrame then return gridFrame end
    local f = CreateFrame("Frame", "AkameUI_UnlockGrid", UIParent)
    f:SetAllPoints(UIParent)
    f:SetFrameStrata("BACKGROUND")
    f:Hide()

    local sw, sh = UIParent:GetWidth() or 1280, UIParent:GetHeight() or 720
    local cols, rows = 16, 10
    for i = 1, cols - 1 do
        local c = (i == cols / 2)
        local l = AkameUI:CreateSolidTexture(f, "BACKGROUND", c and AkameUI.Colors.accent[1] or 1, c and AkameUI.Colors.accent[2] or 1, c and AkameUI.Colors.accent[3] or 1, c and 0.48 or 0.08)
        l:SetWidth(1)
        l:SetPoint("TOP", f, "TOPLEFT", (sw / cols) * i, 0)
        l:SetPoint("BOTTOM", f, "BOTTOMLEFT", (sw / cols) * i, 0)
    end
    for j = 1, rows - 1 do
        local c = (j == rows / 2)
        local l = AkameUI:CreateSolidTexture(f, "BACKGROUND", c and AkameUI.Colors.accent[1] or 1, c and AkameUI.Colors.accent[2] or 1, c and AkameUI.Colors.accent[3] or 1, c and 0.48 or 0.08)
        l:SetHeight(1)
        l:SetPoint("LEFT", f, "BOTTOMLEFT", 0, (sh / rows) * j)
        l:SetPoint("RIGHT", f, "BOTTOMRIGHT", 0, (sh / rows) * j)
    end
    gridFrame = f
    return f
end

local function CreateSmallBtn(parent, txt, w, h, x, y, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", x, y)
    AkameUI:CreateBackdrop(b, AkameUI.Colors.panelLight, AkameUI.Colors.border, 1)
    local fs = b:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(fs, 9.5, "", true)
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText(txt)
    b:SetScript("OnClick", onClick)
    return b
end

local function EnsureBanner()
    if bannerFrame then return bannerFrame end
    local b = CreateFrame("Frame", "AkameUI_UnlockBanner", UIParent)
    b:SetSize(560, 82)
    b:SetPoint("TOP", UIParent, "TOP", 0, -18)
    b:SetFrameStrata("FULLSCREEN_DIALOG")
    AkameUI:CreateBackdrop(b, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
    b:Hide()

    local title = b:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(title, 12, "OUTLINE", true)
    title:SetPoint("TOP", 0, -7)
    title:SetText("|cff" .. AkameUI.Colors.accentHex .. "AKAMEUI UNLOCK MODE|r  —  Arrastra cualquier marco en tiempo real")

    local sel = b:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(sel, 10, "", false)
    sel:SetPoint("TOP", 0, -26)
    sel:SetTextColor(0.85, 0.87, 0.92)
    b.selText = sel

    -- Botones de ajuste fino 1px (Shift = 10px) + Escala + Ir a Opciones
    CreateSmallBtn(b, "<",   24, 22,  14, 8, function() NudgeSelected(-1,  0, 0) end)
    CreateSmallBtn(b, "^",   24, 22,  40, 8, function() NudgeSelected( 0,  1, 0) end)
    CreateSmallBtn(b, "v",   24, 22,  66, 8, function() NudgeSelected( 0, -1, 0) end)
    CreateSmallBtn(b, ">",   24, 22,  92, 8, function() NudgeSelected( 1,  0, 0) end)
    CreateSmallBtn(b, "Esc-",38, 22, 122, 8, function() NudgeSelected( 0,  0, -0.05) end)
    CreateSmallBtn(b, "Esc+",38, 22, 162, 8, function() NudgeSelected( 0,  0,  0.05) end)
    CreateSmallBtn(b, "Configurar", 82, 22, 206, 8, function()
        local spec = selectedKey and AkameUI.MoverSpecs[selectedKey]
        AkameUI:SetEditMode(false)
        if spec and spec.tab and AkameUI.OpenOptions then
            AkameUI:OpenOptions(spec.tab)
        end
    end)

    local lockBtn = CreateFrame("Button", nil, b)
    lockBtn:SetSize(134, 22)
    lockBtn:SetPoint("BOTTOMRIGHT", -132, 8)
    AkameUI:CreateBackdrop(lockBtn, AkameUI.Colors.accent, AkameUI.Colors.accentHover, 1)
    local lfs = lockBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(lfs, 10, "", true)
    lfs:SetPoint("CENTER", 0, 0)
    lfs:SetText("Guardar y Bloquear")
    lockBtn:SetScript("OnClick", function() AkameUI:SetEditMode(false) end)

    local rstBtn = CreateFrame("Button", nil, b)
    rstBtn:SetSize(116, 22)
    rstBtn:SetPoint("BOTTOMRIGHT", -10, 8)
    AkameUI:CreateBackdrop(rstBtn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local rfs = rstBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(rfs, 10, "", true)
    rfs:SetPoint("CENTER", 0, 0)
    rfs:SetText("Restaurar Todo")
    rstBtn:SetScript("OnClick", function()
        AkameUI.db.positions = {}
        AkameUI:ApplyAllMovers()
        for key, m in pairs(movers) do
            local pt, x, y = AkameUI:GetMoverPosition(key)
            m:ClearAllPoints()
            m:SetPoint(pt, UIParent, pt, x, y)
            m._coords:SetText(string.format("(%d, %d)", x, y))
        end
        UpdateInspectorUI()
    end)

    bannerFrame = b
    return b
end

local function EnsureMoverBox(spec)
    local m = movers[spec.key]
    if not m then
        m = CreateFrame("Button", "AkameUI_Mover_" .. spec.key, UIParent)
        m:SetFrameStrata("DIALOG")
        m:SetClampedToScreen(true)
        m:EnableMouse(true)
        m:SetMovable(true)
        m:RegisterForDrag("LeftButton")
        m:RegisterForClicks("AnyUp")
        AkameUI:CreateBackdrop(m, { AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.30 }, AkameUI.Colors.accent, 1)

        local lbl = m:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10, "OUTLINE", true)
        lbl:SetPoint("CENTER", 0, 5)
        m._label = lbl

        local coords = m:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(coords, 9, "OUTLINE", false)
        coords:SetPoint("TOP", lbl, "BOTTOM", 0, -1)
        coords:SetTextColor(0.92, 0.86, 0.86)
        m._coords = coords

        m:SetScript("OnClick", function(_, button)
            selectedKey = spec.key
            UpdateInspectorUI()
            if button == "RightButton" and spec.tab and AkameUI.OpenOptions then
                AkameUI:SetEditMode(false)
                AkameUI:OpenOptions(spec.tab)
            end
        end)

        m:SetScript("OnDragStart", function(self)
            if InCombatLockdown() then return end
            selectedKey = spec.key
            self._dragging = true
            self:StartMoving()
        end)

        -- Movimiento EN VIVO del marco real mientras se arrastra la caja
        m:SetScript("OnUpdate", function(self)
            if not self._dragging then return end
            local cx, cy = self:GetCenter()
            local ux, uy = UIParent:GetCenter()
            if cx and cy and ux and uy then
                local rx = math.floor((cx - ux) + 0.5)
                local ry = math.floor((cy - uy) + 0.5)
                self._coords:SetText(string.format("(%d, %d)", rx, ry))
                local target = spec.getFrame and spec.getFrame() or spec.frame
                if target and not InCombatLockdown() then
                    target:ClearAllPoints()
                    target:SetPoint("CENTER", UIParent, "CENTER", rx, ry)
                end
            end
        end)

        m:SetScript("OnDragStop", function(self)
            self._dragging = false
            self:StopMovingOrSizing()
            if InCombatLockdown() then return end
            local cx, cy = self:GetCenter()
            local ux, uy = UIParent:GetCenter()
            if cx and cy and ux and uy then
                local rx = math.floor((cx - ux) + 0.5)
                local ry = math.floor((cy - uy) + 0.5)
                SaveAndMoveLive(spec.key, "CENTER", rx, ry)
            end
        end)

        movers[spec.key] = m
    end

    local target = spec.getFrame and spec.getFrame() or spec.frame
    local tw = (target and target:GetWidth() and target:GetWidth() > 20) and target:GetWidth() or spec.width or 160
    local th = (target and target:GetHeight() and target:GetHeight() > 12) and target:GetHeight() or spec.height or 36
    m:SetSize(tw, th)
    m._label:SetText(spec.label)

    local pt, x, y = AkameUI:GetMoverPosition(spec.key)
    m:ClearAllPoints()
    m:SetPoint(pt, UIParent, pt, x, y)
    m._coords:SetText(string.format("(%d, %d)", x, y))
    return m
end

function AkameUI:SetEditMode(state)
    if state and InCombatLockdown() then
        self:PrintError("No puedes desbloquear marcos en combate.")
        return
    end
    if isClickEdit and state then
        self:ToggleClickToEdit()
    end

    isUnlocked = state and true or false
    local grid = EnsureGrid()
    local banner = EnsureBanner()

    if isUnlocked then
        if AkameUI_OptionsFrame and AkameUI_OptionsFrame:IsShown() then
            AkameUI_OptionsFrame:Hide()
        end
        for _, key in ipairs(self.MoverOrder) do
            local spec = self.MoverSpecs[key]
            if spec and spec.onPreview then
                pcall(spec.onPreview, true)
            end
        end
        for _, key in ipairs(self.MoverOrder) do
            local spec = self.MoverSpecs[key]
            if spec then
                if spec.isEnabled and not spec.isEnabled() then
                    if movers[key] then movers[key]:Hide() end
                else
                    local m = EnsureMoverBox(spec)
                    m:Show()
                end
            end
        end
        grid:Show()
        banner:Show()
        UpdateInspectorUI()
    else
        grid:Hide()
        banner:Hide()
        for _, m in pairs(movers) do m:Hide() end
        for _, key in ipairs(self.MoverOrder) do
            local spec = self.MoverSpecs[key]
            if spec and spec.onPreview then
                pcall(spec.onPreview, false)
            end
        end
        self:ApplyAllMovers()
    end
end

function AkameUI:ToggleEditMode()
    self:SetEditMode(not isUnlocked)
end

-------------------------------------------------------------------------------
-- Click-to-Edit Anything (/auiedit)
-------------------------------------------------------------------------------
function AkameUI:ToggleClickToEdit()
    if InCombatLockdown() then
        self:PrintError("No puedes entrar a Editar al Clic en combate.")
        return
    end
    if isUnlocked then self:SetEditMode(false) end

    isClickEdit = not isClickEdit
    if not clickBanner then
        clickBanner = CreateFrame("Button", "AkameUI_ClickEditBanner", UIParent)
        clickBanner:SetSize(490, 44)
        clickBanner:SetPoint("TOP", UIParent, "TOP", 0, -22)
        clickBanner:SetFrameStrata("FULLSCREEN_DIALOG")
        self:CreateBackdrop(clickBanner, self.Colors.bg, self.Colors.success, 1)
        local fs = clickBanner:CreateFontString(nil, "OVERLAY")
        self:SetFont(fs, 11, "OUTLINE", true)
        fs:SetPoint("CENTER", 0, 0)
        fs:SetText("|cff22c55eEDITAR AL CLIC (/auiedit)|r — Haz clic en cualquier elemento verde (Clic aqui para salir)")
        clickBanner:SetScript("OnClick", function() AkameUI:ToggleClickToEdit() end)
    end

    if isClickEdit then
        if AkameUI_OptionsFrame and AkameUI_OptionsFrame:IsShown() then
            AkameUI_OptionsFrame:Hide()
        end
        clickBanner:Show()
        for frame, info in pairs(self.ClickTargets) do
            if frame and frame:IsShown() then
                local ov = clickOverlays[frame]
                if not ov then
                    ov = CreateFrame("Button", nil, UIParent)
                    ov:SetFrameStrata("DIALOG")
                    self:CreateBackdrop(ov, { 0.06, 0.72, 0.50, 0.28 }, self.Colors.success, 1)
                    local lbl = ov:CreateFontString(nil, "OVERLAY")
                    self:SetFont(lbl, 9.5, "OUTLINE", true)
                    lbl:SetPoint("CENTER", 0, 0)
                    ov.lbl = lbl
                    clickOverlays[frame] = ov
                end
                ov:SetAllPoints(frame)
                ov.lbl:SetText(info.label)
                ov:SetScript("OnClick", function()
                    AkameUI:ToggleClickToEdit()
                    if AkameUI.OpenOptions then AkameUI:OpenOptions(info.tab) end
                end)
                ov:Show()
            end
        end
    else
        clickBanner:Hide()
        for _, ov in pairs(clickOverlays) do ov:Hide() end
    end
end

function UM:Apply()
    AkameUI:ApplyAllMovers()
end

function UM:Init()
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:SetScript("OnEvent", function()
        if isUnlocked then AkameUI:SetEditMode(false) end
        if isClickEdit then AkameUI:ToggleClickToEdit() end
    end)
end

AkameUI:RegisterModule("UnlockMode", UM)
