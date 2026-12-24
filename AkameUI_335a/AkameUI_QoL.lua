-------------------------------------------------------------------------------
-- AkameUI_QoL.lua (v3.0.0 - Ellesmere Forever Essentials, Tooltips & Wizard)
-- Tooltips Obsidiana (IDs, iLvl, Hermandad, Objetivo), Quest Tracker movible,
-- Anillo de Cursor + GCD, Auto-Reparar, Auto-Vender Grises, Auto-Loot Rapido,
-- Coordenadas/Fade de Mapa Mundial y Asistente de Configuracion Inicial.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local QOL = {}
local tooltipAnchor, questHolder, cursorFrame, wizardFrame, mapCoordFS

-------------------------------------------------------------------------------
-- 1. Enhanced Obsidian Tooltips
-------------------------------------------------------------------------------
local function HookTooltips()
    if GameTooltip._akameHooked then return end
    GameTooltip._akameHooked = true

    hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tooltip, parent)
        local db = AkameUI.db and AkameUI.db.qol
        if not db or not db.enabled or not db.skinTooltips then return end
        if db.tooltipCursor then
            tooltip:SetOwner(parent, "ANCHOR_CURSOR")
        elseif tooltipAnchor then
            tooltip:SetOwner(parent, "ANCHOR_NONE")
            tooltip:ClearAllPoints()
            tooltip:SetPoint("BOTTOMRIGHT", tooltipAnchor, "BOTTOMRIGHT", 0, 0)
        end
    end)

    local function StyleTip(tip)
        if not (AkameUI.db and AkameUI.db.qol and AkameUI.db.qol.skinTooltips) then return end
        AkameUI:CreateBackdrop(tip, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    end

    for _, t in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
        if t then t:HookScript("OnShow", StyleTip) end
    end

    if GameTooltipStatusBar then
        GameTooltipStatusBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
        GameTooltipStatusBar:SetHeight(6)
        GameTooltipStatusBar:ClearAllPoints()
        GameTooltipStatusBar:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", 1, -1)
        GameTooltipStatusBar:SetPoint("TOPRIGHT", GameTooltip, "BOTTOMRIGHT", -1, -1)
        local bg = AkameUI:CreateSolidTexture(GameTooltipStatusBar, "BACKGROUND", 0.04, 0.04, 0.06, 0.95)
        bg:SetAllPoints(GameTooltipStatusBar)
    end

    GameTooltip:HookScript("OnTooltipSetUnit", function(self)
        local db = AkameUI.db and AkameUI.db.qol
        if not db or not db.enabled or not db.skinTooltips then return end
        local _, unit = self:GetUnit()
        if not unit or not UnitExists(unit) then return end

        local r, g, b = AkameUI:GetUnitColor(unit)
        self:SetBackdropBorderColor(r, g, b, 1)
        if GameTooltipStatusBar then GameTooltipStatusBar:SetStatusBarColor(r, g, b) end

        if UnitIsPlayer(unit) then
            local gName, gRank = GetGuildInfo(unit)
            if gName then
                self:AddLine(string.format("<%s> (%s)", gName, gRank or ""), 0.22, 0.74, 0.97)
            end
        end

        if db.tooltipShowToT and UnitExists(unit .. "target") then
            local tr, tg, tb = AkameUI:GetUnitColor(unit .. "target")
            self:AddDoubleLine("Objetivo:", UnitName(unit .. "target") or "", 0.65, 0.68, 0.75, tr, tg, tb)
        end
    end)

    GameTooltip:HookScript("OnTooltipSetItem", function(self)
        local db = AkameUI.db and AkameUI.db.qol
        if not db or not db.enabled then return end
        local _, link = self:GetItem()
        if not link then return end
        local _, _, rarity, ilvl = GetItemInfo(link)
        if db.skinTooltips and rarity and ITEM_QUALITY_COLORS[rarity] then
            local qc = ITEM_QUALITY_COLORS[rarity]
            self:SetBackdropBorderColor(qc.r, qc.g, qc.b, 1)
        end
        if db.tooltipShowIDs then
            local id = link:match("item:(%d+)")
            if id then
                self:AddDoubleLine("Item ID: #" .. id, (ilvl and ilvl > 1) and ("iLvl " .. ilvl) or "", 0.55, 0.58, 0.65, 0.96, 0.76, 0.18)
            end
        end
    end)

    GameTooltip:HookScript("OnTooltipSetSpell", function(self)
        local db = AkameUI.db and AkameUI.db.qol
        if not db or not db.enabled or not db.tooltipShowIDs then return end
        local _, _, id = self:GetSpell()
        if id then
            self:AddLine("Spell ID: #" .. tostring(id), 0.55, 0.58, 0.65)
        end
    end)
end

-------------------------------------------------------------------------------
-- 2. Movable Skinned Quest Tracker (WatchFrame - Obsidian/Crimson Completo)
-------------------------------------------------------------------------------
local function SetupQuestTracker()
    if questHolder or not WatchFrame then return end
    questHolder = CreateFrame("Frame", "AkameUI_QuestTrackerHolder", UIParent)
    questHolder:SetFrameStrata("LOW")
    questHolder:SetFrameLevel(1)
    questHolder:SetSize(242, 26)

    local hdr = CreateFrame("Frame", nil, questHolder)
    hdr:SetFrameStrata("LOW")
    hdr:SetFrameLevel(4)
    hdr:SetSize(242, 22)
    hdr:SetPoint("TOPLEFT", questHolder, "TOPLEFT", 0, 0)
    hdr:SetPoint("TOPRIGHT", questHolder, "TOPRIGHT", 0, 0)
    AkameUI:CreateBackdrop(hdr, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local acc = AkameUI:CreateSolidTexture(hdr, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
    acc:SetPoint("TOPLEFT", 1, -1)
    acc:SetPoint("TOPRIGHT", -1, -1)
    acc:SetHeight(2)

    local title = hdr:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(title, 10.5, "OUTLINE", true)
    title:SetPoint("LEFT", 8, 0)
    title:SetText("MISIONES Y OBJETIVOS")
    questHolder.titleFS = title

    local collapsed = false
    local colBtn = CreateFrame("Button", nil, hdr)
    colBtn:SetSize(16, 16)
    colBtn:SetPoint("RIGHT", hdr, "RIGHT", -4, 0)
    AkameUI:CreateBackdrop(colBtn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local colFS = colBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(colFS, 10, "OUTLINE", true)
    colFS:SetPoint("CENTER", 0, 0)
    colFS:SetText("-")

    -- Panel Obsidiana en strata BACKGROUND / nivel 0 para que SIEMPRE quede DETRÁS de WatchFrame
    local bodyBg = CreateFrame("Frame", nil, questHolder)
    bodyBg:SetFrameStrata("BACKGROUND")
    bodyBg:SetFrameLevel(0)
    bodyBg:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -2)
    bodyBg:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT", 0, -2)
    bodyBg:SetHeight(120)
    AkameUI:CreateBackdrop(bodyBg, { 0.04, 0.04, 0.06, 0.62 }, AkameUI.Colors.border, 1)
    questHolder.bodyBg = bodyBg

    local isReanchoring = false
    local function ReanchorWatchFrame()
        local db = AkameUI.db and AkameUI.db.qol
        if not (db and db.skinQuestTracker) then return end
        if InCombatLockdown() or isReanchoring then return end
        isReanchoring = true

        local w = db.questTrackerWidth or 242
        questHolder:SetWidth(w)
        hdr:SetWidth(w)

        WatchFrame:SetFrameStrata("LOW")
        WatchFrame:SetFrameLevel(5)
        WatchFrame:SetClampedToScreen(false)
        WatchFrame:SetMovable(true)
        if WatchFrame.SetUserPlaced then pcall(WatchFrame.SetUserPlaced, WatchFrame, true) end
        WatchFrame:ClearAllPoints()
        -- Dejar 30px a la izquierda dentro de bodyBg para que los iconos POI (?, 1, 2...) e ítems de misión queden DENTRO del recuadro
        WatchFrame:SetPoint("TOPLEFT", bodyBg, "TOPLEFT", 30, -4)
        WatchFrame:SetPoint("TOPRIGHT", bodyBg, "TOPRIGHT", -6, -4)
        WatchFrame:SetWidth(math.max(160, w - 36))
        WatchFrame:SetHeight(420)

        -- Ocultar el encabezado original duplicado de Blizzard ("Objetivos (3)" y botón viejo)
        if WatchFrameTitle then WatchFrameTitle:SetAlpha(0); WatchFrameTitle:Hide() end
        if WatchFrameHeader then WatchFrameHeader:SetAlpha(0); WatchFrameHeader:SetHeight(1) end
        if WatchFrameCollapseExpandButton then WatchFrameCollapseExpandButton:SetAlpha(0); WatchFrameCollapseExpandButton:Hide() end
        if WatchFrameLines then
            WatchFrameLines:SetFrameStrata("LOW")
            WatchFrameLines:SetFrameLevel(6)
            WatchFrameLines:ClearAllPoints()
            WatchFrameLines:SetPoint("TOPLEFT", WatchFrame, "TOPLEFT", 0, 0)
            WatchFrameLines:SetPoint("BOTTOMRIGHT", WatchFrame, "BOTTOMRIGHT", 0, 0)
        end

        isReanchoring = false
    end

    local function RefreshQuestTrackerStyle()
        local db = AkameUI.db and AkameUI.db.qol
        if not (db and db.skinQuestTracker) then
            questHolder:Hide()
            return
        end
        questHolder:Show()
        ReanchorWatchFrame()

        local numWatched = GetNumQuestWatches and GetNumQuestWatches() or 0
        title:SetText(numWatched > 0 and ("MISIONES Y OBJETIVOS (" .. numWatched .. ")") or "MISIONES Y OBJETIVOS")

        if collapsed then
            bodyBg:Hide()
            if WatchFrameLines then WatchFrameLines:Hide() end
            return
        end

        if WatchFrameLines then WatchFrameLines:Show() end
        local fSize = db.questTrackerFontSize or 10.5
        local maxBottom = 0
        if WATCHFRAME_QUESTLINES then
            for _, line in ipairs(WATCHFRAME_QUESTLINES) do
                if line and line:IsShown() and line.text then
                    local isHeader = (line.dash and (line.dash:GetText() == nil or line.dash:GetText() == ""))
                    AkameUI:SetFont(line.text, isHeader and fSize or math.max(8.5, fSize - 1), "OUTLINE", isHeader)
                    if isHeader then
                        line.text:SetTextColor(1.0, 0.84, 0.28)
                    else
                        line.text:SetTextColor(0.92, 0.93, 0.96)
                    end
                    local topY = WatchFrameLines and WatchFrameLines:GetTop()
                    local botY = line:GetBottom()
                    if topY and botY and (topY - botY) > maxBottom then
                        maxBottom = topY - botY
                    end
                end
            end
        end

        -- Estilizar iconos de objetos de misión interactivos en el tracker
        for i = 1, 12 do
            local ib = _G["WatchFrameItem" .. i]
            if ib and not ib._akameSkinned then
                ib._akameSkinned = true
                local ic = _G["WatchFrameItem" .. i .. "IconTexture"]
                if ic then AkameUI:SkinIcon(ic) end
                local nt = _G["WatchFrameItem" .. i .. "NormalTexture"]
                if nt then nt:SetTexture(nil); nt:SetAlpha(0) end
                AkameUI:CreateBackdrop(ib, AkameUI.Colors.panel, AkameUI.Colors.accent, 1)
            end
        end

        local showBg = (db.questTrackerBg ~= false)
        local bgAlpha = db.questTrackerAlpha or 0.62
        if showBg and numWatched > 0 and maxBottom > 10 then
            bodyBg:SetBackdropColor(0.04, 0.04, 0.06, bgAlpha)
            bodyBg:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], bgAlpha > 0.05 and 1 or 0)
            bodyBg:SetHeight(math.min(420, maxBottom + 14))
            bodyBg:Show()
        else
            bodyBg:SetBackdropColor(0, 0, 0, 0)
            bodyBg:SetBackdropBorderColor(0, 0, 0, 0)
            bodyBg:Show()
        end
    end
    questHolder._refresh = RefreshQuestTrackerStyle

    colBtn:SetScript("OnClick", function()
        collapsed = not collapsed
        colFS:SetText(collapsed and "+" or "-")
        RefreshQuestTrackerStyle()
    end)

    -- Interceptar cualquier intento de Blizzard de devolver WatchFrame al borde derecho
    hooksecurefunc(WatchFrame, "SetPoint", function()
        if not isReanchoring then
            ReanchorWatchFrame()
        end
    end)
    if WatchFrame_Update then
        hooksecurefunc("WatchFrame_Update", RefreshQuestTrackerStyle)
    end
    if UIParent_ManageFramePositions then
        hooksecurefunc("UIParent_ManageFramePositions", RefreshQuestTrackerStyle)
    end

    AkameUI:RegisterMover({
        key = "QuestTracker",
        label = "Misiones y Objetivos",
        frame = questHolder,
        width = 242,
        height = 140,
        defaultPoint = "TOPRIGHT",
        defaultX = -20,
        defaultY = -245,
        tab = "qol",
        onMove = RefreshQuestTrackerStyle,
    })

    RefreshQuestTrackerStyle()
end

-------------------------------------------------------------------------------
-- 3. Ellesmere Cursor Ring + GCD
-------------------------------------------------------------------------------
local function SetupCursorRing()
    if cursorFrame then return end
    cursorFrame = CreateFrame("Frame", "AkameUI_CursorRing", UIParent)
    cursorFrame:SetFrameStrata("TOOLTIP")
    cursorFrame:SetSize(36, 36)

    local tex = cursorFrame:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints(cursorFrame)
    tex:SetTexture(AkameUI.Media.CURSOR_RING)
    cursorFrame.tex = tex

    cursorFrame:SetScript("OnUpdate", function(self)
        local db = AkameUI.db and AkameUI.db.qol
        if not db or not db.enabled or not db.cursorRingEnabled then
            self:Hide()
            return
        end
        local x, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)

        local sz = db.cursorRingSize or 36
        if db.cursorRingGCD then
            local gs, gd = GetSpellCooldown(61304)
            if gs and gs > 0 and gd and gd > 0 and gd <= 1.6 and (gs + gd) > GetTime() then
                self.tex:SetVertexColor(1, 0.85, 0.20, 0.95)
                self:SetSize(sz * 1.18, sz * 1.18)
                return
            end
        end
        self.tex:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.78)
        self:SetSize(sz, sz)
    end)
end

-------------------------------------------------------------------------------
-- 4. Ellesmere First-Run Setup Wizard (Asistente Rápido)
-------------------------------------------------------------------------------
function AkameUI:ShowSetupWizard()
    if wizardFrame then
        wizardFrame:Show()
        return
    end

    local w = CreateFrame("Frame", "AkameUI_SetupWizard", UIParent)
    w:SetSize(500, 310)
    w:SetPoint("CENTER")
    w:SetFrameStrata("FULLSCREEN_DIALOG")
    self:CreateBackdrop(w, self.Colors.bg, self.Colors.accent, 1)
    table.insert(UISpecialFrames, "AkameUI_SetupWizard")

    local logo = w:CreateTexture(nil, "ARTWORK")
    logo:SetSize(160, 40)
    logo:SetPoint("TOP", 0, -14)
    logo:SetTexture(self.Media.LOGO_FULL)

    local sub = w:CreateFontString(nil, "OVERLAY")
    self:SetFont(sub, 11, "OUTLINE", true)
    sub:SetPoint("TOP", logo, "BOTTOM", 0, -6)
    sub:SetText("Asistente Rapido AkameUI Suite v" .. self.Version .. " (WotLK 3.3.5a)")

    -- 1. Selección de Tema
    local tLbl = w:CreateFontString(nil, "OVERLAY")
    self:SetFont(tLbl, 10.5, "", true)
    tLbl:SetPoint("TOPLEFT", 24, -92)
    tLbl:SetText("1. Elige tu paleta de color:")

    local themeKeys = {
        { k = "crimson", l = "Akame Carmesi" },
        { k = "emerald", l = "Esmeralda" },
        { k = "cyan",    l = "Escarcha" },
        { k = "gold",    l = "Luz Sagrada" },
    }
    for i, item in ipairs(themeKeys) do
        local btn = CreateFrame("Button", nil, w)
        btn:SetSize(106, 26)
        btn:SetPoint("TOPLEFT", 24 + (i - 1) * 114, -112)
        local th = self.Themes[item.k]
        self:CreateBackdrop(btn, self.Colors.panel, th.accent, 1)
        local fs = btn:CreateFontString(nil, "OVERLAY")
        self:SetFont(fs, 10, "", true)
        fs:SetPoint("CENTER", 0, 0)
        fs:SetText(item.l)
        btn:SetScript("OnClick", function()
            self.db.general.theme = item.k
            self:ApplyAll()
        end)
    end

    -- 2. Selección de Diseño por Rol
    local lLbl = w:CreateFontString(nil, "OVERLAY")
    self:SetFont(lLbl, 10.5, "", true)
    lLbl:SetPoint("TOPLEFT", 24, -156)
    lLbl:SetText("2. Elige disposicion de marcos por rol:")

    local layouts = {
        { k = "dps",     l = "DPS / Tanque (Estandar)" },
        { k = "healer",  l = "Sanador (Grupo Centrado)" },
        { k = "compact", l = "Compacto Minimalista" },
    }
    for i, item in ipairs(layouts) do
        local btn = CreateFrame("Button", nil, w)
        btn:SetSize(145, 26)
        btn:SetPoint("TOPLEFT", 24 + (i - 1) * 153, -176)
        self:CreateBackdrop(btn, self.Colors.panelLight, self.Colors.border, 1)
        local fs = btn:CreateFontString(nil, "OVERLAY")
        self:SetFont(fs, 9.5, "", true)
        fs:SetPoint("CENTER", 0, 0)
        fs:SetText(item.l)
        btn:SetScript("OnClick", function()
            self:ApplyLayoutPreset(item.k)
        end)
    end

    local finishBtn = CreateFrame("Button", nil, w)
    finishBtn:SetSize(210, 30)
    finishBtn:SetPoint("BOTTOM", 0, 18)
    self:CreateBackdrop(finishBtn, self.Colors.accent, self.Colors.accentHover, 1)
    local ffs = finishBtn:CreateFontString(nil, "OVERLAY")
    self:SetFont(ffs, 11, "OUTLINE", true)
    ffs:SetPoint("CENTER", 0, 0)
    ffs:SetText("Finalizar y Jugar")
    finishBtn:SetScript("OnClick", function()
        self.db.general.setupDone = true
        w:Hide()
    end)

    wizardFrame = w
end

-------------------------------------------------------------------------------
-- 5. Apply & Init (Automation: Repair, Sell Grays, Fast Loot & WorldMap)
-------------------------------------------------------------------------------
function QOL:Apply()
    local db = AkameUI.db.qol
    if questHolder then
        if db.enabled and db.skinQuestTracker then
            questHolder:Show()
            if questHolder._refresh then questHolder._refresh() end
        else
            questHolder:Hide()
        end
    end
    if cursorFrame then
        if db.enabled and db.cursorRingEnabled then cursorFrame:Show() else cursorFrame:Hide() end
    end
end

function QOL:Init()
    tooltipAnchor = CreateFrame("Frame", "AkameUI_TooltipAnchor", UIParent)
    tooltipAnchor:SetSize(140, 36)
    AkameUI:RegisterMover({
        key = "Tooltip",
        label = "Ancla de Tooltips",
        frame = tooltipAnchor,
        width = 140,
        height = 36,
        defaultPoint = "BOTTOMRIGHT",
        defaultX = -16,
        defaultY = 230,
        tab = "qol",
    })

    HookTooltips()
    SetupQuestTracker()
    SetupCursorRing()

    -- Coordenadas y Fade al caminar en el Mapa Mundial
    if WorldMapFrame then
        mapCoordFS = WorldMapFrame:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(mapCoordFS, 10, "OUTLINE", true)
        mapCoordFS:SetTextColor(0.92, 0.78, 0.45)
        local anchor = WorldMapFrame._akamePanelBg or WorldMapFrame
        mapCoordFS:SetPoint("TOPLEFT", anchor, "TOPLEFT", 10, -7)
        WorldMapFrame:HookScript("OnShow", function()
            local a = WorldMapFrame._akamePanelBg or WorldMapFrame
            mapCoordFS:ClearAllPoints()
            mapCoordFS:SetPoint("TOPLEFT", a, "TOPLEFT", 10, -7)
        end)
        WorldMapFrame:HookScript("OnUpdate", function(self)
            local db = AkameUI.db and AkameUI.db.qol
            if not db or not db.enabled then return end
            if db.mapFadeMoving then
                local moving = (GetUnitSpeed("player") or 0) > 0
                self:SetAlpha(moving and 0.55 or 1.0)
            end
            if db.mapCoords and mapCoordFS then
                local px, py = GetPlayerMapPosition("player")
                if px and py and (px > 0 or py > 0) then
                    mapCoordFS:SetText(string.format("%.1f, %.1f", px * 100, py * 100))
                else
                    mapCoordFS:SetText("")
                end
            end
        end)
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("MERCHANT_SHOW")
    ev:RegisterEvent("LOOT_OPENED")
    ev:SetScript("OnEvent", function(_, event)
        local db = AkameUI.db and AkameUI.db.qol
        if not db or not db.enabled then return end

        if event == "MERCHANT_SHOW" then
            if db.autoSellGrays then
                local gained = 0
                for b = 0, 4 do
                    for s = 1, (GetContainerNumSlots(b) or 0) do
                        local link = GetContainerItemLink(b, s)
                        if link then
                            local _, _, rarity, _, _, _, _, _, _, _, vendorPrice = GetItemInfo(link)
                            if rarity == 0 and vendorPrice and vendorPrice > 0 then
                                local _, count = GetContainerItemInfo(b, s)
                                gained = gained + vendorPrice * (count or 1)
                                UseContainerItem(b, s)
                            end
                        end
                    end
                end
                if gained > 0 then
                    AkameUI:Print(string.format("Chatarra vendida por |cffffd700%dg %ds|r.", math.floor(gained / 10000), math.floor((gained % 10000) / 100)))
                end
            end
            if db.autoRepair and CanMerchantRepair() then
                local cost, canRepair = GetRepairAllCost()
                if canRepair and cost and cost > 0 then
                    if db.guildRepair and CanGuildBankRepair and CanGuildBankRepair() then
                        RepairAllItems(1)
                        AkameUI:Print("Equipo reparado con fondos de Hermandad.")
                    elseif (GetMoney() or 0) >= cost then
                        RepairAllItems()
                        AkameUI:Print(string.format("Equipo reparado por |cffffd700%dg %ds|r.", math.floor(cost / 10000), math.floor((cost % 10000) / 100)))
                    end
                end
            end
        elseif event == "LOOT_OPENED" and db.fastLoot then
            if GetCVarBool("autoLootDefault") ~= IsModifiedClick("AUTOLOOTTOGGLE") then
                for i = GetNumLootItems(), 1, -1 do
                    LootSlot(i)
                end
            end
        end
    end)

    self:Apply()
end

AkameUI:RegisterModule("QoL", QOL)
