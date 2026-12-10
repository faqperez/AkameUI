-------------------------------------------------------------------------------
-- AkameUI_Bags.lua (v3.0.0 - Ellesmere All-in-One Bags & Bank for WoW 3.3.5a)
-- Inventario y Banco unificados con Buscador en Vivo, Bordes por Calidad,
-- Nivel de Objeto (iLvl), Compactar/Ordenar, Vender Grises y Gold Ledger.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local BG = {}
local bagFrame, bankFrame
local bagContainers = {}
local slotPool = {}
local searchQuery = ""
local hooksInstalled = false

local BAG_IDS  = { 0, 1, 2, 3, 4 }
local BANK_IDS = { -1, 5, 6, 7, 8, 9, 10, 11 }

local function FormatMoneyString(copper)
    copper = tonumber(copper) or 0
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    return string.format("|cffffd700%dg|r |cffc7c7cf%ds|r |cffeda55f%dc|r", g, s, c)
end

local function EnsureBagContainer(parent, bagId)
    local key = (bagId < 0) and "bankmain" or ("bag" .. bagId)
    if not bagContainers[key] then
        local c = CreateFrame("Frame", "AkameUI_BagCont_" .. key, parent)
        c:SetID(bagId)
        bagContainers[key] = c
    end
    bagContainers[key]:SetParent(parent)
    return bagContainers[key]
end

local function EnsureSlotButton(parent, bagId, slotId)
    local key = bagId .. "_" .. slotId
    local btn = slotPool[key]
    if not btn then
        local cont = EnsureBagContainer(parent, bagId)
        local tmpl = (bagId == -1) and "BankItemButtonGenericTemplate" or "ContainerFrameItemButtonTemplate"
        btn = CreateFrame("Button", "AkameUI_ItemSlot_" .. (bagId < 0 and "M" or bagId) .. "_" .. slotId, cont, tmpl)
        btn:SetID(slotId)

        local name = btn:GetName()
        local nt = _G[name .. "NormalTexture"]
        if nt then nt:SetTexture(nil); nt:SetAlpha(0) end
        if btn.SetNormalTexture then btn:SetNormalTexture("") end

        local ic = _G[name .. "IconTexture"] or btn.icon
        if ic then
            AkameUI:SkinIcon(ic)
            ic:ClearAllPoints()
            ic:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
            ic:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
            btn._icon = ic
        end

        local bd = CreateFrame("Frame", nil, btn)
        bd:SetAllPoints(btn)
        bd:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
        AkameUI:CreateBackdrop(bd, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        btn._bd = bd

        local ilvlFS = btn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(ilvlFS, 9, "OUTLINE", true)
        ilvlFS:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
        btn._ilvl = ilvlFS

        slotPool[key] = btn
    end
    return btn
end

local function UpdateSingleSlot(btn, bagId, slotId)
    local db = AkameUI.db.bags
    local texture, itemCount, locked, quality = GetContainerItemInfo(bagId, slotId)
    local link = GetContainerItemLink(bagId, slotId)

    SetItemButtonTexture(btn, texture)
    SetItemButtonCount(btn, itemCount)
    SetItemButtonDesaturated(btn, locked)

    local cd = _G[btn:GetName() .. "Cooldown"]
    if cd then
        if texture then
            local start, duration, enable = GetContainerItemCooldown(bagId, slotId)
            CooldownFrame_SetTimer(cd, start, duration, enable)
        else
            cd:Hide()
        end
    end

    local iName, _, iRarity, iLevel, _, _, _, _, equipLoc = nil, nil, quality, nil, nil, nil, nil, nil, nil
    if link then
        iName, _, iRarity, iLevel, _, _, _, _, equipLoc = GetItemInfo(link)
    end

    -- Borde de calidad e iLvl
    local q = iRarity or quality
    if texture and db.showQualityBorder and q and q > 1 and ITEM_QUALITY_COLORS[q] then
        local qc = ITEM_QUALITY_COLORS[q]
        btn._bd:SetBackdropBorderColor(qc.r, qc.g, qc.b, 1)
    else
        btn._bd:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    end

    if texture and db.showItemLevel and iLevel and iLevel > 1 and equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_BAG" then
        btn._ilvl:SetText(tostring(iLevel))
        if q and ITEM_QUALITY_COLORS[q] then
            btn._ilvl:SetTextColor(ITEM_QUALITY_COLORS[q].r, ITEM_QUALITY_COLORS[q].g, ITEM_QUALITY_COLORS[q].b)
        else
            btn._ilvl:SetTextColor(1, 1, 1)
        end
    else
        btn._ilvl:SetText("")
    end

    -- Filtro del buscador en vivo
    if searchQuery ~= "" and texture then
        local match = iName and iName:lower():find(searchQuery, 1, true)
        btn:SetAlpha(match and 1.0 or 0.18)
    else
        btn:SetAlpha(1.0)
    end
end

local function RefreshContainerWindow(win, bagList, cols)
    if not win or not win:IsShown() then return end
    local db = AkameUI.db.bags
    local sz = db.slotSize or 36
    local gap = 4
    local pad = 12

    -- Ocultar botones previos de este set
    for _, bagId in ipairs(bagList) do
        for s = 1, 36 do
            local existing = slotPool[bagId .. "_" .. s]
            if existing then existing:Hide() end
        end
    end

    local idx = 0
    local freeSlots, totalSlots = 0, 0
    for _, bagId in ipairs(bagList) do
        local num = GetContainerNumSlots(bagId) or 0
        totalSlots = totalSlots + num
        for slotId = 1, num do
            idx = idx + 1
            if not GetContainerItemInfo(bagId, slotId) then
                freeSlots = freeSlots + 1
            end
            local btn = EnsureSlotButton(win, bagId, slotId)
            btn:SetSize(sz, sz)
            local col = (idx - 1) % cols
            local row = math.floor((idx - 1) / cols)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", win, "TOPLEFT", pad + col * (sz + gap), -64 - row * (sz + gap))
            UpdateSingleSlot(btn, bagId, slotId)
            btn:Show()
        end
    end

    local rows = math.max(1, math.ceil(idx / cols))
    win:SetSize(pad * 2 + cols * sz + (cols - 1) * gap, 64 + rows * sz + (rows - 1) * gap + 36)
    win.slotsFS:SetText(string.format("%d / %d libres", freeSlots, totalSlots))
    if win.goldFS then
        win.goldFS:SetText(FormatMoneyString(GetMoney()))
    end
end

local function CompactAndStackBags()
    if InCombatLockdown() then
        AkameUI:PrintError("No puedes ordenar las bolsas en combate.")
        return
    end
    ClearCursor()
    -- 1) Apilar stacks parciales del mismo objeto
    local partial = {}
    for _, b in ipairs(BAG_IDS) do
        for s = 1, (GetContainerNumSlots(b) or 0) do
            local link = GetContainerItemLink(b, s)
            local _, cnt, locked = GetContainerItemInfo(b, s)
            if link and not locked then
                local _, _, _, _, _, _, _, maxStack = GetItemInfo(link)
                if maxStack and maxStack > 1 and cnt and cnt < maxStack then
                    local prev = partial[link]
                    if prev then
                        PickupContainerItem(b, s)
                        PickupContainerItem(prev.b, prev.s)
                        ClearCursor()
                        partial[link] = nil
                    else
                        partial[link] = { b = b, s = s }
                    end
                end
            end
        end
    end
    -- 2) Compactar huecos vacíos hacia adelante
    local empties = {}
    for _, b in ipairs(BAG_IDS) do
        local _, bagFamily = GetContainerNumFreeSlots(b)
        if bagFamily == 0 then
            for s = 1, (GetContainerNumSlots(b) or 0) do
                if not GetContainerItemInfo(b, s) then
                    table.insert(empties, { b = b, s = s })
                end
            end
        end
    end
    local eIdx = 1
    for bi = #BAG_IDS, 1, -1 do
        local b = BAG_IDS[bi]
        local _, bagFamily = GetContainerNumFreeSlots(b)
        if bagFamily == 0 then
            for s = (GetContainerNumSlots(b) or 0), 1, -1 do
                if eIdx > #empties then break end
                local target = empties[eIdx]
                if (b > target.b) or (b == target.b and s > target.s) then
                    local tex, _, locked = GetContainerItemInfo(b, s)
                    if tex and not locked then
                        PickupContainerItem(b, s)
                        PickupContainerItem(target.b, target.s)
                        ClearCursor()
                        eIdx = eIdx + 1
                    end
                end
            end
        end
    end
    AkameUI:Print("Bolsas apiladas y compactadas.")
end

local function CreateContainerWindow(globalName, titleText, isBank)
    local w = CreateFrame("Frame", globalName, UIParent)
    w:SetSize(410, 320)
    w:SetFrameStrata("HIGH")
    w:SetMovable(true)
    w:EnableMouse(true)
    w:SetClampedToScreen(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", w.StopMovingOrSizing)
    AkameUI:CreateBackdrop(w, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    table.insert(UISpecialFrames, globalName)

    if isBank then
        w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 28, -90)
    else
        w:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -24, 68)
    end

    local accent = AkameUI:CreateSolidTexture(w, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
    accent:SetPoint("TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", -1, -1)
    accent:SetHeight(1)

    local title = w:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(title, 12, "OUTLINE", true)
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText(titleText)

    local slotsFS = w:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(slotsFS, 10, "", false)
    slotsFS:SetPoint("LEFT", title, "RIGHT", 10, 0)
    slotsFS:SetTextColor(0.65, 0.68, 0.75)
    w.slotsFS = slotsFS

    local close = CreateFrame("Button", nil, w)
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -8, -8)
    AkameUI:CreateBackdrop(close, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local xfs = close:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(xfs, 10, "", true)
    xfs:SetPoint("CENTER", 0, 0)
    xfs:SetText("X")
    close:SetScript("OnClick", function()
        w:Hide()
        if isBank then CloseBankFrame() end
    end)

    if not isBank then
        local sb = CreateFrame("EditBox", "AkameUI_BagSearchBox", w)
        sb:SetSize(195, 20)
        sb:SetPoint("TOPLEFT", 12, -34)
        sb:SetAutoFocus(false)
        sb:SetTextInsets(6, 6, 2, 2)
        AkameUI:SetFont(sb, 10.5, "", false)
        AkameUI:CreateBackdrop(sb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local ph = sb:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(ph, 10, "", false)
        ph:SetPoint("LEFT", 6, 0)
        ph:SetTextColor(0.50, 0.52, 0.58)
        ph:SetText("Buscar en inventario...")

        sb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        sb:SetScript("OnTextChanged", function(self)
            searchQuery = (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
            if searchQuery == "" then ph:Show() else ph:Hide() end
            RefreshContainerWindow(bagFrame, BAG_IDS, AkameUI.db.bags.cols or 10)
            if bankFrame and bankFrame:IsShown() then
                RefreshContainerWindow(bankFrame, BANK_IDS, AkameUI.db.bags.bankCols or 14)
            end
        end)

        local sortBtn = CreateFrame("Button", nil, w)
        sortBtn:SetSize(74, 20)
        sortBtn:SetPoint("TOPRIGHT", -12, -34)
        AkameUI:CreateBackdrop(sortBtn, AkameUI.Colors.panelLight, AkameUI.Colors.border, 1)
        local sfs = sortBtn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(sfs, 9.5, "", true)
        sfs:SetPoint("CENTER", 0, 0)
        sfs:SetText("Ordenar")
        sortBtn:SetScript("OnClick", CompactAndStackBags)

        local goldBtn = CreateFrame("Frame", nil, w)
        goldBtn:SetSize(200, 20)
        goldBtn:SetPoint("BOTTOMRIGHT", -12, 8)
        goldBtn:EnableMouse(true)
        local goldFS = goldBtn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(goldFS, 11, "OUTLINE", true)
        goldFS:SetPoint("RIGHT", 0, 0)
        w.goldFS = goldFS

        goldBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("|cff" .. AkameUI.Colors.accentHex .. "Registro de Oro (Gold Ledger)|r")
            local realm = GetRealmName() or "Akame"
            local ledger = AkameUI.db.goldLedger and AkameUI.db.goldLedger[realm] or {}
            local total = 0
            for cname, info in pairs(ledger) do
                local m = type(info) == "table" and info.money or tonumber(info) or 0
                total = total + m
                GameTooltip:AddDoubleLine(cname, FormatMoneyString(m), 0.9, 0.9, 0.95, 1, 1, 1)
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine("Total Reino:", FormatMoneyString(total), 1, 0.82, 0.2, 1, 1, 1)
            GameTooltip:Show()
        end)
        goldBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    else
        local buyBtn = CreateFrame("Button", nil, w)
        buyBtn:SetSize(115, 20)
        buyBtn:SetPoint("TOPLEFT", 12, -34)
        AkameUI:CreateBackdrop(buyBtn, AkameUI.Colors.panelLight, AkameUI.Colors.border, 1)
        local bfs = buyBtn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(bfs, 9.5, "", true)
        bfs:SetPoint("CENTER", 0, 0)
        bfs:SetText("Comprar Ranura")
        buyBtn:SetScript("OnClick", function()
            local _, full = GetNumBankSlots()
            if not full then StaticPopup_Show("CONFIRM_BUY_BANK_SLOT") end
        end)
    end

    w:Hide()
    return w
end

function BG:ToggleBags()
    if not (AkameUI.db and AkameUI.db.bags and AkameUI.db.bags.enabled) then return end
    if bagFrame:IsShown() then
        bagFrame:Hide()
    else
        for i = 1, NUM_CONTAINER_FRAMES or 13 do
            local cf = _G["ContainerFrame" .. i]
            if cf then cf:Hide() end
        end
        bagFrame:Show()
        RefreshContainerWindow(bagFrame, BAG_IDS, AkameUI.db.bags.cols or 10)
    end
end

function BG:Apply()
    if bagFrame and bagFrame:IsShown() then
        RefreshContainerWindow(bagFrame, BAG_IDS, AkameUI.db.bags.cols or 10)
    end
    if bankFrame and bankFrame:IsShown() then
        RefreshContainerWindow(bankFrame, BANK_IDS, AkameUI.db.bags.bankCols or 14)
    end
end

local function InstallBagHooks()
    if hooksInstalled then return end
    hooksInstalled = true
    local origToggleAll = ToggleAllBags
    _G.ToggleAllBags = function()
        if AkameUI.db and AkameUI.db.bags and AkameUI.db.bags.enabled then
            BG:ToggleBags()
        elseif origToggleAll then
            origToggleAll()
        end
    end
    local origOpenAll = OpenAllBags
    _G.OpenAllBags = function(force)
        if AkameUI.db and AkameUI.db.bags and AkameUI.db.bags.enabled then
            if not bagFrame:IsShown() then BG:ToggleBags() end
        elseif origOpenAll then
            origOpenAll(force)
        end
    end
    local origCloseAll = CloseAllBags
    _G.CloseAllBags = function()
        if bagFrame and bagFrame:IsShown() then bagFrame:Hide() end
        if origCloseAll then origCloseAll() end
    end
    local origBackpack = ToggleBackpack
    _G.ToggleBackpack = function()
        if AkameUI.db and AkameUI.db.bags and AkameUI.db.bags.enabled then
            BG:ToggleBags()
        elseif origBackpack then
            origBackpack()
        end
    end
    local origToggleBag = ToggleBag
    _G.ToggleBag = function(id)
        if AkameUI.db and AkameUI.db.bags and AkameUI.db.bags.enabled then
            BG:ToggleBags()
        elseif origToggleBag then
            origToggleBag(id)
        end
    end
end

function BG:Init()
    bagFrame  = CreateContainerWindow("AkameUI_BagFrame", "|cff" .. AkameUI.Colors.accentHex .. "AKAME|r INVENTARIO", false)
    bankFrame = CreateContainerWindow("AkameUI_BankFrame", "|cff" .. AkameUI.Colors.accentHex .. "AKAME|r BANCO", true)

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("BAG_UPDATE")
    ev:RegisterEvent("BAG_UPDATE_COOLDOWN")
    ev:RegisterEvent("ITEM_LOCK_CHANGED")
    ev:RegisterEvent("PLAYER_MONEY")
    ev:RegisterEvent("BANKFRAME_OPENED")
    ev:RegisterEvent("BANKFRAME_CLOSED")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            InstallBagHooks()
            if AkameUI.db and AkameUI.db.bags and AkameUI.db.bags.enabled and IsAddOnLoaded and IsAddOnLoaded("Bagnon") then
                pcall(DisableAddOn, "Bagnon")
            end
            return
        elseif event == "PLAYER_MONEY" then
            local realm = GetRealmName() or "Akame"
            local pname = UnitName("player")
            if pname and AkameUI.db then
                AkameUI.db.goldLedger[realm] = AkameUI.db.goldLedger[realm] or {}
                AkameUI.db.goldLedger[realm][pname] = { money = GetMoney() or 0 }
            end
        elseif event == "BANKFRAME_OPENED" and AkameUI.db.bags.enabled then
            if BankFrame then BankFrame:SetAlpha(0); BankFrame:EnableMouse(false) end
            if not bagFrame:IsShown() then BG:ToggleBags() end
            bankFrame:Show()
            RefreshContainerWindow(bankFrame, BANK_IDS, AkameUI.db.bags.bankCols or 14)
            return
        elseif event == "BANKFRAME_CLOSED" then
            if bankFrame then bankFrame:Hide() end
            return
        end
        BG:Apply()
    end)
end

AkameUI:RegisterModule("Bags", BG)
