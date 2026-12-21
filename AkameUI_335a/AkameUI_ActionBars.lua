-------------------------------------------------------------------------------
-- AkameUI_ActionBars.lua (v3.0.0 - Full Ellesmere ActionBars for WoW 3.3.5a)
-- Control total de 9 barras (Barras 1-5, Mascota, Estancias/Auras, MicroMenu y
-- Bolsas): tamano, espaciado, botones por fila (1..12), fade, texto de atajos,
-- tinte de rango/mana, numeros de CD y Modo Atajos Rapidos (/kb).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local AB = {}
local holders = {}
local skinnedButtons = {}
local kbFrame = nil
local hoveredKBButton = nil
local isDraggingSpellGrid = false

local function UpdateEmptyButtonBackdrop(btn)
    if not btn or not btn._akameBg then return end
    local db = AkameUI.db and AkameUI.db.actionbars
    local showEmpty = (db and db.showEmptySlots) or isDraggingSpellGrid or (kbFrame and kbFrame:IsShown()) or (btn._akameHolder and btn._akameHolder._preview)
    if not showEmpty and btn.action and HasAction then
        local has = HasAction(btn.action)
        local hk = _G[(btn:GetName() or "") .. "HotKey"]
        if has then
            btn._akameBg:Show()
            if hk and db and db.showHotkeys then hk:Show() end
        else
            btn._akameBg:Hide()
            if hk then hk:Hide() end
        end
    else
        btn._akameBg:Show()
    end
end

local BAR_DEFS = {
    { key = "bar1",      label = "Barra 1 (Principal)", pt = "BOTTOM",      x =    0, y =  26, count = 12, prefix = "ActionButton",              bonusPrefix = "BonusActionButton", bindPrefix = "ACTIONBUTTON" },
    { key = "bar2",      label = "Barra 2 (Inf. Izq.)", pt = "BOTTOM",      x =    0, y =  68, count = 12, prefix = "MultiBarBottomLeftButton",  parentBar = "MultiBarBottomLeft",  bindPrefix = "MULTIACTIONBAR1BUTTON" },
    { key = "bar3",      label = "Barra 3 (Inf. Der.)", pt = "BOTTOM",      x =    0, y = 110, count = 12, prefix = "MultiBarBottomRightButton", parentBar = "MultiBarBottomRight", bindPrefix = "MULTIACTIONBAR2BUTTON" },
    { key = "bar4",      label = "Barra 4 (Lat. Der.1)",pt = "RIGHT",       x =  -10, y =   0, count = 12, prefix = "MultiBarRightButton",       parentBar = "MultiBarRight",       bindPrefix = "MULTIACTIONBAR3BUTTON" },
    { key = "bar5",      label = "Barra 5 (Lat. Der.2)",pt = "RIGHT",       x =  -48, y =   0, count = 12, prefix = "MultiBarLeftButton",        parentBar = "MultiBarLeft",        bindPrefix = "MULTIACTIONBAR4BUTTON" },
    { key = "pet",       label = "Barra Mascota",       pt = "BOTTOM",      x = -140, y = 152, count = 10, prefix = "PetActionButton",           parentBar = "PetActionBarFrame",   bindPrefix = "BONUSACTIONBUTTON" },
    { key = "stance",    label = "Estancias / Auras",   pt = "BOTTOM",      x =  150, y = 152, count = 10, prefix = "ShapeshiftButton",          parentBar = "ShapeshiftBarFrame",  bindPrefix = "SHAPESHIFTBUTTON" },
    { key = "micromenu", label = "MicroMenu",           pt = "BOTTOMRIGHT", x = -180, y =   4, isMicro = true },
    { key = "bags",      label = "Barra de Bolsas",     pt = "BOTTOMRIGHT", x = -180, y =  38, isBags = true },
}

local MICRO_NAMES = {
    "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton",
    "AchievementMicroButton", "QuestLogMicroButton", "SocialsMicroButton",
    "PVPMicroButton", "LFDMicroButton", "MainMenuMicroButton", "HelpMicroButton",
}

local BAG_NAMES = {
    "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
    "CharacterBag2Slot", "CharacterBag3Slot",
}

-------------------------------------------------------------------------------
-- Helpers: Shorten Hotkeys, Cooldown Text & Strip Blizzard Chrome
-------------------------------------------------------------------------------
local function ShortenHotkey(txt)
    if not txt or txt == "" or txt == RANGE_INDICATOR then return "" end
    if not (AkameUI.db and AkameUI.db.actionbars.shortenKeys) then return txt end
    txt = txt:gsub("SHIFT%-", "S-")
    txt = txt:gsub("ALT%-", "A-")
    txt = txt:gsub("CTRL%-", "C-")
    txt = txt:gsub("Mouse Button ", "M")
    txt = txt:gsub("Botón del ratón ", "M")
    txt = txt:gsub("Middle Mouse", "M3")
    txt = txt:gsub("Mouse Wheel Up", "MWU")
    txt = txt:gsub("Mouse Wheel Down", "MWD")
    txt = txt:gsub("Num Pad ", "N")
    txt = txt:gsub("Spacebar", "Spc")
    txt = txt:gsub("Espacio", "Spc")
    return txt
end

local function AttachCooldownTimer(cd)
    if not cd or cd._akameTimerHooked then return end
    cd._akameTimerHooked = true

    local fs = cd:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(fs, 12, "OUTLINE", true)
    fs:SetPoint("CENTER", cd, "CENTER", 0, 0)
    cd._akameFS = fs

    local acc = 0
    cd:HookScript("OnUpdate", function(self, elapsed)
        acc = acc + elapsed
        if acc < 0.10 then return end
        acc = 0
        if not (AkameUI.db and AkameUI.db.actionbars and AkameUI.db.actionbars.cooldownText) or (IsAddOnLoaded and IsAddOnLoaded("OmniCC")) then
            self._akameFS:SetText("")
            return
        end
        if self._start and self._duration and self._duration > 1.6 then
            local rem = (self._start + self._duration) - GetTime()
            if rem > 0 then
                if rem < 3 then
                    self._akameFS:SetTextColor(1, 0.25, 0.25)
                elseif rem < 10 then
                    self._akameFS:SetTextColor(1, 0.82, 0.20)
                else
                    self._akameFS:SetTextColor(0.95, 0.95, 0.98)
                end
                self._akameFS:SetText(AkameUI:FormatTime(rem))
            else
                self._akameFS:SetText("")
            end
        else
            self._akameFS:SetText("")
        end
    end)
end

local function SkinButton(btn, bindCmd)
    if not btn then return end
    local name = btn:GetName() or ""
    if bindCmd then btn._akameBindCmd = bindCmd end

    if not skinnedButtons[btn] then
        skinnedButtons[btn] = true

        local nt = _G[name .. "NormalTexture"] or _G[name .. "NormalTexture2"] or (btn.GetNormalTexture and btn:GetNormalTexture())
        if nt then
            nt:SetTexture(nil)
            nt:SetAlpha(0)
            nt:Hide()
        end
        if btn.SetNormalTexture then btn:SetNormalTexture("") end

        local fl = _G[name .. "FloatingBG"]
        if fl then fl:SetAlpha(0); fl:Hide() end

        local border = _G[name .. "Border"]
        if border then border:SetAlpha(0) end

        local icon = _G[name .. "Icon"] or _G[name .. "IconTexture"]
        if icon then
            AkameUI:SkinIcon(icon)
            icon:ClearAllPoints()
            icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
            icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
        end

        local bg = CreateFrame("Frame", nil, btn)
        bg:SetAllPoints(btn)
        bg:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
        AkameUI:CreateBackdrop(bg, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        btn._akameBg = bg

        local hl = btn.GetHighlightTexture and btn:GetHighlightTexture()
        if hl then
            hl:SetTexture(AkameUI.Media.SOLID)
            hl:SetVertexColor(1, 1, 1, 0.16)
            hl:SetAllPoints(btn)
        end

        local pushed = btn.GetPushedTexture and btn:GetPushedTexture()
        if pushed then
            pushed:SetTexture(AkameUI.Media.SOLID)
            pushed:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.30)
            pushed:SetAllPoints(btn)
        end

        local checked = btn.GetCheckedTexture and btn:GetCheckedTexture()
        if checked then
            checked:SetTexture(AkameUI.Media.SOLID)
            checked:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.35)
            checked:SetAllPoints(btn)
        end

        local cd = _G[name .. "Cooldown"]
        if cd then
            cd:ClearAllPoints()
            cd:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
            cd:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
            AttachCooldownTimer(cd)
        end

        btn:HookScript("OnEnter", function(self)
            hoveredKBButton = self
            if self._akameBg then
                self._akameBg:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
            end
            if self._akameHolder and self._akameHolder._updateFade then
                self._akameHolder:_updateFade(true)
            end
        end)
        btn:HookScript("OnLeave", function(self)
            if hoveredKBButton == self then hoveredKBButton = nil end
            if self._akameBg then
                self._akameBg:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            end
            if self._akameHolder and self._akameHolder._updateFade then
                self._akameHolder:_updateFade(false)
            end
        end)
    end

    local db = AkameUI.db.actionbars
    local hk = _G[name .. "HotKey"]
    if hk then
        AkameUI:SetFont(hk, 10, "OUTLINE", true)
        hk:ClearAllPoints()
        hk:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -2)
        if db.showHotkeys then
            hk:SetText(ShortenHotkey(hk:GetText()))
            hk:Show()
        else
            hk:Hide()
        end
    end

    local macro = _G[name .. "Name"]
    if macro then
        AkameUI:SetFont(macro, 9, "OUTLINE", false)
        if db.showMacros then macro:Show() else macro:Hide() end
    end

    local count = _G[name .. "Count"]
    if count then
        AkameUI:SetFont(count, 11, "OUTLINE", true)
        count:ClearAllPoints()
        count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 2)
    end

    UpdateEmptyButtonBackdrop(btn)
end

local function StripBlizzardMainBarChrome()
    local hideRegions = {
        "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap",
        "MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3",
        "MainMenuMaxLevelBar0", "MainMenuMaxLevelBar1", "MainMenuMaxLevelBar2", "MainMenuMaxLevelBar3",
        "MainMenuXPBarTexture0", "MainMenuXPBarTexture1", "MainMenuXPBarTexture2", "MainMenuXPBarTexture3",
        "ReputationWatchBarTexture0", "ReputationWatchBarTexture1", "ReputationWatchBarTexture2", "ReputationWatchBarTexture3",
        "ReputationXPBarTexture0", "ReputationXPBarTexture1", "ReputationXPBarTexture2", "ReputationXPBarTexture3",
        "BonusActionBarTexture0", "BonusActionBarTexture1",
        "SlidingActionBarTexture0", "SlidingActionBarTexture1",
        "ShapeshiftBarLeft", "ShapeshiftBarMiddle", "ShapeshiftBarRight",
        "PossessBackground1", "PossessBackground2",
        "ActionBarUpButton", "ActionBarDownButton", "MainMenuBarPageNumber",
    }
    for _, n in ipairs(hideRegions) do
        local r = _G[n]
        if r then
            if r.SetAlpha then r:SetAlpha(0) end
            if r.Hide then r:Hide() end
        end
    end
    if MainMenuExpBar then MainMenuExpBar:SetAlpha(0); MainMenuExpBar:EnableMouse(false) end
    if ReputationWatchBar then ReputationWatchBar:SetAlpha(0); ReputationWatchBar:EnableMouse(false) end
    if MainMenuBarMaxLevelBar then MainMenuBarMaxLevelBar:SetAlpha(0) end
    if MainMenuBar then MainMenuBar:EnableMouse(false) end
    if MainMenuBarArtFrame then MainMenuBarArtFrame:EnableMouse(false) end
end

-------------------------------------------------------------------------------
-- Layout & Fade per Bar Holder
-------------------------------------------------------------------------------
local function CollectBarButtons(def)
    local list = {}
    local bonusList = {}
    if def.isMicro then
        for _, n in ipairs(MICRO_NAMES) do
            if _G[n] then table.insert(list, _G[n]) end
        end
    elseif def.isBags then
        for _, n in ipairs(BAG_NAMES) do
            if _G[n] then table.insert(list, _G[n]) end
        end
    else
        for i = 1, def.count do
            local b = _G[def.prefix .. i]
            if b then
                b._akameBindCmd = def.bindPrefix and (def.bindPrefix .. i) or nil
                table.insert(list, b)
            end
            if def.bonusPrefix then
                local bb = _G[def.bonusPrefix .. i]
                if bb then
                    bb._akameBindCmd = "ACTIONBUTTON" .. i
                    table.insert(bonusList, bb)
                end
            end
        end
    end
    return list, bonusList
end

local function ApplyBarLayout(def)
    local holder = holders[def.key]
    local cfg = AkameUI.db.actionbars.bars[def.key]
    if not holder or not cfg then return end

    local btns, bonusBtns = CollectBarButtons(def)
    local count = #btns
    if count == 0 then return end

    if not cfg.enabled then
        holder:Hide()
        if def.parentBar and _G[def.parentBar] then
            _G[def.parentBar]:SetAlpha(0)
        end
        for _, b in ipairs(btns) do b:SetAlpha(0) end
        return
    end

    holder:Show()
    if def.parentBar and _G[def.parentBar] then
        _G[def.parentBar]:SetAlpha(1)
        _G[def.parentBar]:Show()
    end

    local size = cfg.size or 34
    local gap = cfg.spacing or 4
    local perRow = math.max(1, math.min(count, cfg.perRow or count))
    local rows = math.ceil(count / perRow)
    local btnH = def.isMicro and math.floor(size * 1.35) or size

    holder:SetSize(perRow * size + (perRow - 1) * gap, rows * btnH + (rows - 1) * gap)

    for i, b in ipairs(btns) do
        b._akameHolder = holder
        if not def.isMicro then
            SkinButton(b, b._akameBindCmd)
            b:SetSize(size, btnH)
        else
            b:SetScale(size / 28)
        end
        b:SetAlpha(1)
        local col = (i - 1) % perRow
        local row = math.floor((i - 1) / perRow)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", holder, "TOPLEFT", col * (size + gap), -row * (btnH + gap))

        local bb = bonusBtns[i]
        if bb then
            bb._akameHolder = holder
            SkinButton(bb, bb._akameBindCmd)
            bb:SetSize(size, btnH)
            bb:ClearAllPoints()
            bb:SetPoint("TOPLEFT", holder, "TOPLEFT", col * (size + gap), -row * (btnH + gap))
        end
    end

    holder:_updateFade(false)
end

-------------------------------------------------------------------------------
-- Quick Keybind Mode (/kb - estilo EllesmereUI)
-------------------------------------------------------------------------------
function AkameUI:ToggleQuickKeybind()
    if InCombatLockdown() then
        self:PrintError("No puedes editar atajos de teclado en combate.")
        return
    end
    if not kbFrame then
        kbFrame = CreateFrame("Button", "AkameUI_QuickKeybindFrame", UIParent)
        kbFrame:SetFrameStrata("FULLSCREEN_DIALOG")
        kbFrame:SetSize(490, 62)
        kbFrame:SetPoint("TOP", UIParent, "TOP", 0, -24)
        self:CreateBackdrop(kbFrame, self.Colors.bg, self.Colors.accent, 1)
        kbFrame:EnableKeyboard(true)
        kbFrame:EnableMouseWheel(true)
        kbFrame:RegisterForClicks("AnyUp")

        local title = kbFrame:CreateFontString(nil, "OVERLAY")
        self:SetFont(title, 12, "OUTLINE", true)
        title:SetPoint("TOP", 0, -8)
        title:SetText("|cff" .. self.Colors.accentHex .. "MODO ATAJOS RAPIDOS (/kb)|r — Pasa el mouse sobre un boton y pulsa una tecla")

        local saveBtn = CreateFrame("Button", nil, kbFrame)
        saveBtn:SetSize(145, 22)
        saveBtn:SetPoint("BOTTOM", -80, 7)
        self:CreateBackdrop(saveBtn, self.Colors.accent, self.Colors.accentHover, 1)
        local sfs = saveBtn:CreateFontString(nil, "OVERLAY")
        self:SetFont(sfs, 10, "", true)
        sfs:SetPoint("CENTER", 0, 0)
        sfs:SetText("Guardar Atajos")
        saveBtn:SetScript("OnClick", function()
            SaveBindings(GetCurrentBindingSet())
            kbFrame:Hide()
            AB:Apply()
            AkameUI:Print("Atajos de teclado guardados.")
        end)

        local cancelBtn = CreateFrame("Button", nil, kbFrame)
        cancelBtn:SetSize(145, 22)
        cancelBtn:SetPoint("BOTTOM", 80, 7)
        self:CreateBackdrop(cancelBtn, self.Colors.panel, self.Colors.border, 1)
        local cfs = cancelBtn:CreateFontString(nil, "OVERLAY")
        self:SetFont(cfs, 10, "", true)
        cfs:SetPoint("CENTER", 0, 0)
        cfs:SetText("Cancelar (ESC)")
        cancelBtn:SetScript("OnClick", function()
            LoadBindings(GetCurrentBindingSet())
            kbFrame:Hide()
            AB:Apply()
        end)

        local function BindHovered(key)
            if key == "ESCAPE" then
                cancelBtn:Click()
                return
            end
            if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL" or key == "LALT" or key == "RALT" then
                return
            end
            if not hoveredKBButton or not hoveredKBButton._akameBindCmd then return end
            local prefix = ""
            if IsAltKeyDown() then prefix = prefix .. "ALT-" end
            if IsControlKeyDown() then prefix = prefix .. "CTRL-" end
            if IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
            local chord = prefix .. key
            SetBinding(chord, hoveredKBButton._akameBindCmd)
            AB:Apply()
            AkameUI:Print("Asignado |cff22c55e" .. chord .. "|r -> " .. hoveredKBButton._akameBindCmd)
        end

        kbFrame:SetScript("OnKeyDown", function(_, key) BindHovered(key) end)
        kbFrame:SetScript("OnMouseWheel", function(_, delta)
            BindHovered(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
        end)
        kbFrame:Hide()
    end

    if kbFrame:IsShown() then
        SaveBindings(GetCurrentBindingSet())
        kbFrame:Hide()
        AB:Apply()
    else
        kbFrame:Show()
    end
end

-------------------------------------------------------------------------------
-- Apply & Init
-------------------------------------------------------------------------------
function AB:Apply()
    local db = AkameUI.db and AkameUI.db.actionbars
    if not db or not db.enabled then return end

    AkameUI.CombatQueue:Defer("ab_apply", function()
        if db.hideGryphons then StripBlizzardMainBarChrome() end
        for _, def in ipairs(BAR_DEFS) do
            ApplyBarLayout(def)
        end
    end)
end

function AB:Init()
    -- Hook CooldownFrame_SetTimer para guardar start/duration en todos los cooldowns
    if CooldownFrame_SetTimer then
        hooksecurefunc("CooldownFrame_SetTimer", function(self, start, duration, enable)
            if enable and enable ~= 0 and start and duration then
                self._start = start
                self._duration = duration
            else
                self._start, self._duration = nil, nil
            end
        end)
    end

    -- Hook ActionButton_UpdateHotkeys & Tinte Rojo/Azul de rango y maná
    if ActionButton_UpdateHotkeys then
        hooksecurefunc("ActionButton_UpdateHotkeys", function(self)
            local hk = _G[(self:GetName() or "") .. "HotKey"]
            if hk and AkameUI.db and AkameUI.db.actionbars.enabled then
                if AkameUI.db.actionbars.showHotkeys then
                    hk:SetText(ShortenHotkey(hk:GetText()))
                    hk:Show()
                else
                    hk:Hide()
                end
            end
        end)
    end

    if ActionButton_UpdateUsable then
        hooksecurefunc("ActionButton_UpdateUsable", function(self)
            if not (AkameUI.db and AkameUI.db.actionbars and AkameUI.db.actionbars.rangeTint) then return end
            local icon = _G[(self:GetName() or "") .. "Icon"]
            if not icon or not self.action then return end
            local isUsable, notEnoughMana = IsUsableAction(self.action)
            if IsActionInRange(self.action) == 0 then
                icon:SetVertexColor(0.92, 0.18, 0.18)
            elseif notEnoughMana then
                icon:SetVertexColor(0.25, 0.45, 0.98)
            elseif isUsable then
                icon:SetVertexColor(1, 1, 1)
            else
                icon:SetVertexColor(0.42, 0.42, 0.42)
            end
        end)
    end

    if ActionButton_OnUpdate then
        hooksecurefunc("ActionButton_OnUpdate", function(self)
            if not (AkameUI.db and AkameUI.db.actionbars and AkameUI.db.actionbars.rangeTint) then return end
            if self.rangeTimer == TOOLTIP_UPDATE_TIME and self.action then
                local icon = _G[(self:GetName() or "") .. "Icon"]
                if icon and IsActionInRange(self.action) == 0 then
                    icon:SetVertexColor(0.92, 0.18, 0.18)
                end
            end
        end)
    end

    if UIParent_ManageFramePositions then
        hooksecurefunc("UIParent_ManageFramePositions", function()
            if AkameUI.db and AkameUI.db.actionbars and AkameUI.db.actionbars.enabled then
                AB:Apply()
            end
        end)
    end

    for _, def in ipairs(BAR_DEFS) do
        local h = CreateFrame("Frame", "AkameAB_" .. def.key, UIParent)
        h:SetSize(200, 36)
        h._updateFade = function(self, hovered)
            local cfg = AkameUI.db.actionbars.bars[def.key]
            if not cfg or not cfg.enabled then return end
            local alpha = 1.0
            if cfg.fadeMode == "mouseover" and not hovered and not self._preview then
                alpha = cfg.fadeAlpha or 0.20
            elseif cfg.fadeMode == "combat" and not UnitAffectingCombat("player") and not hovered and not self._preview then
                alpha = 0.05
            end
            local btns, bonusBtns = CollectBarButtons(def)
            for _, b in ipairs(btns) do b:SetAlpha(alpha) end
            for _, bb in ipairs(bonusBtns) do bb:SetAlpha(alpha) end
        end
        holders[def.key] = h

        AkameUI:RegisterMover({
            key = "AB_" .. def.key,
            label = def.label,
            frame = h,
            width = 240,
            height = 38,
            defaultPoint = def.pt,
            defaultX = def.x,
            defaultY = def.y,
            tab = "actionbars",
            onPreview = function(on)
                h._preview = on
                h:_updateFade(on)
                local bList, bbList = CollectBarButtons(def)
                for _, b in ipairs(bList) do UpdateEmptyButtonBackdrop(b) end
                for _, bb in ipairs(bbList) do UpdateEmptyButtonBackdrop(bb) end
            end,
        })
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    ev:RegisterEvent("ACTIONBAR_SHOWGRID")
    ev:RegisterEvent("ACTIONBAR_HIDEGRID")
    ev:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    ev:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
    ev:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
    ev:SetScript("OnEvent", function(_, event)
        if event == "ACTIONBAR_SHOWGRID" then
            isDraggingSpellGrid = true
            for btn in pairs(skinnedButtons) do UpdateEmptyButtonBackdrop(btn) end
            return
        elseif event == "ACTIONBAR_HIDEGRID" then
            isDraggingSpellGrid = false
            for btn in pairs(skinnedButtons) do UpdateEmptyButtonBackdrop(btn) end
            return
        elseif event == "ACTIONBAR_SLOT_CHANGED" or event == "ACTIONBAR_PAGE_CHANGED" or event == "UPDATE_BONUS_ACTIONBAR" then
            for btn in pairs(skinnedButtons) do UpdateEmptyButtonBackdrop(btn) end
            return
        end
        AB:Apply()
    end)

    self:Apply()
end

AkameUI:RegisterModule("ActionBars", AB)
