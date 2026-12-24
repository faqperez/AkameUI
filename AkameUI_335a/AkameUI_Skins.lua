-------------------------------------------------------------------------------
-- AkameUI_Skins.lua (v3.1.2 - Full Ellesmere Obsidian & Crimson Blizzard Skins)
-- Re-estilizado nativo para WotLK 3.3.5a de ventanas originales de Blizzard:
--   * Libro de Hechizos (SpellBookFrame, pestanas de ramas, botones 1-12)
--   * Informacion de Personaje (CharacterFrame, PaperDoll 19 slots con borde de
--     calidad + iLvl, Mascota, Reputacion, Habilidades, Monedas y Stats)
--   * Registro de Misiones (QuestLogFrame) + Dialogos NPC (GossipFrame/QuestFrame)
--   * Social / Amigos / Quien / Hermandad / Banda (FriendsFrame)
--   * Vendedor (MerchantFrame), Correo (MailFrame), Probador (DressUpFrame)
--   * Buscador de Mazmorras (LFGParentFrame/LFD) y PvP (PVPParentFrame)
--   * Menu ESC, Popups, Dropdowns y paneles Load-On-Demand:
--     Talentos y Glifos, Inspeccionar, Instructor de Clase, Profesiones y Macros.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local SK = {}
AkameUI.Skins = SK

local skinned = {}

local function SafeRun(tag, fn)
    local ok, err = pcall(fn)
    if not ok and AkameUI.db and AkameUI.db.general and AkameUI.db.general.debugSkins then
        AkameUI:PrintError("Skin(" .. tostring(tag) .. "): " .. tostring(err))
    end
end

-------------------------------------------------------------------------------
-- 1. Primitivas Reutilizables de Estilizado (3.3.5a)
-------------------------------------------------------------------------------
local KEEP_TEX_PATTERNS = {
    "icon", "portrait2d_keep", "spell_", "inv_", "ability_", "achievement_", "trade_",
}

local function IsIconTexturePath(texPath)
    if type(texPath) ~= "string" then return false end
    local low = texPath:lower()
    if low:find("interface\\icons\\", 1, true) then return true end
    for _, pat in ipairs(KEEP_TEX_PATTERNS) do
        if low:find(pat, 1, true) then return true end
    end
    return false
end

function SK:StripFrameTextures(frame, keepIcons)
    if not frame or not frame.GetRegions then return end
    for _, reg in ipairs({ frame:GetRegions() }) do
        if reg and reg.GetObjectType and reg:GetObjectType() == "Texture" then
            local keep = false
            if keepIcons and reg.GetTexture and IsIconTexturePath(reg:GetTexture()) then
                keep = true
            end
            if not keep then
                reg:SetTexture(nil)
                reg:SetAlpha(0)
            end
        end
    end
end

function SK:HideNamedObject(name)
    local obj = type(name) == "string" and _G[name] or name
    if not obj then return end
    if obj.SetTexture then obj:SetTexture(nil) end
    if obj.SetAlpha then obj:SetAlpha(0) end
    if obj.Hide then obj:Hide() end
end

function SK:CreatePanelBackdrop(frame, x1, y1, x2, y2)
    if not frame then return nil end
    if frame._akamePanelBg then
        frame._akamePanelBg:ClearAllPoints()
        frame._akamePanelBg:SetPoint("TOPLEFT", frame, "TOPLEFT", x1 or 0, y1 or 0)
        frame._akamePanelBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", x2 or 0, y2 or 0)
        AkameUI:CreateBackdrop(frame._akamePanelBg, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        if frame._akamePanelBg.topAccent then
            frame._akamePanelBg.topAccent:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        end
        return frame._akamePanelBg
    end

    local bg = CreateFrame("Frame", nil, frame)
    bg:SetPoint("TOPLEFT", frame, "TOPLEFT", x1 or 0, y1 or 0)
    bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", x2 or 0, y2 or 0)
    bg:SetFrameLevel(math.max(0, frame:GetFrameLevel()))
    AkameUI:CreateBackdrop(bg, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local acc = AkameUI:CreateSolidTexture(bg, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
    acc:SetPoint("TOPLEFT", bg, "TOPLEFT", 1, -1)
    acc:SetPoint("TOPRIGHT", bg, "TOPRIGHT", -1, -1)
    acc:SetHeight(2)
    bg.topAccent = acc

    frame._akamePanelBg = bg
    return bg
end

function SK:CreateInnerCard(parent, anchorFrame, x1, y1, x2, y2)
    local card = CreateFrame("Frame", nil, parent)
    card:SetPoint("TOPLEFT", anchorFrame or parent, "TOPLEFT", x1, y1)
    card:SetPoint("BOTTOMRIGHT", anchorFrame or parent, "BOTTOMRIGHT", x2, y2)
    card:SetFrameLevel(math.max(1, parent:GetFrameLevel() + 1))
    AkameUI:CreateBackdrop(card, { 0.062, 0.066, 0.094, 0.95 }, AkameUI.Colors.border, 1)
    return card
end

function SK:SkinCloseButton(btn, anchorTo, xOff, yOff)
    if not btn then return end
    if not btn._akameCloseSkinned then
        btn._akameCloseSkinned = true
        self:StripFrameTextures(btn)
        if btn.SetNormalTexture then btn:SetNormalTexture("") end
        if btn.SetPushedTexture then btn:SetPushedTexture("") end
        if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
        if btn.SetDisabledTexture then btn:SetDisabledTexture("") end

        local box = CreateFrame("Frame", nil, btn)
        box:SetSize(18, 18)
        box:SetPoint("CENTER", btn, "CENTER", 0, 0)
        box:SetFrameLevel(math.max(1, btn:GetFrameLevel()))
        AkameUI:CreateBackdrop(box, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        btn._akameBox = box

        local xfs = box:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(xfs, 10, "OUTLINE", true)
        xfs:SetPoint("CENTER", 0, 0)
        xfs:SetText("X")
        xfs:SetTextColor(0.85, 0.87, 0.92)
        btn._akameX = xfs

        btn:HookScript("OnEnter", function(self)
            if self._akameBox then
                self._akameBox:SetBackdropColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.9)
                self._akameBox:SetBackdropBorderColor(AkameUI.Colors.accentHover[1], AkameUI.Colors.accentHover[2], AkameUI.Colors.accentHover[3], 1)
            end
            if self._akameX then self._akameX:SetTextColor(1, 1, 1) end
        end)
        btn:HookScript("OnLeave", function(self)
            if self._akameBox then
                self._akameBox:SetBackdropColor(AkameUI.Colors.panel[1], AkameUI.Colors.panel[2], AkameUI.Colors.panel[3], 0.95)
                self._akameBox:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            end
            if self._akameX then self._akameX:SetTextColor(0.85, 0.87, 0.92) end
        end)
    end
    if anchorTo then
        btn:ClearAllPoints()
        btn:SetPoint("TOPRIGHT", anchorTo, "TOPRIGHT", xOff or -4, yOff or -4)
    end
end

function SK:SkinButton(btn)
    if not btn or btn._akameSkinned then return end
    btn._akameSkinned = true

    local bName = btn:GetName()
    if bName then
        for _, sfx in ipairs({ "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled", "Highlight" }) do
            self:HideNamedObject(bName .. sfx)
        end
    end
    if btn.SetNormalTexture then btn:SetNormalTexture("") end
    if btn.SetPushedTexture then btn:SetPushedTexture("") end
    if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
    if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
    self:StripFrameTextures(btn, true)

    AkameUI:CreateBackdrop(btn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local fs = btn.GetFontString and btn:GetFontString()
    if fs then
        AkameUI:SetFont(fs, 10.5, "", true)
        fs:SetTextColor(0.95, 0.96, 0.98)
    end

    btn:HookScript("OnEnter", function(self)
        if self:IsEnabled() == 1 or self:IsEnabled() == true then
            self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
            self:SetBackdropColor(AkameUI.Colors.panelLight[1], AkameUI.Colors.panelLight[2], AkameUI.Colors.panelLight[3], 0.96)
        end
    end)
    btn:HookScript("OnLeave", function(self)
        self:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        self:SetBackdropColor(AkameUI.Colors.panel[1], AkameUI.Colors.panel[2], AkameUI.Colors.panel[3], 0.92)
    end)
end

function SK:SkinArrowButton(btn, label)
    if not btn or btn._akameArrowSkinned then return end
    btn._akameArrowSkinned = true
    self:StripFrameTextures(btn)
    if btn.SetNormalTexture then btn:SetNormalTexture("") end
    if btn.SetPushedTexture then btn:SetPushedTexture("") end
    if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
    if btn.SetDisabledTexture then btn:SetDisabledTexture("") end

    btn:SetSize(20, 20)
    AkameUI:CreateBackdrop(btn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local fs = btn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(fs, 11, "OUTLINE", true)
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText(label or ">")
    btn._akameArrowFS = fs

    btn:HookScript("OnEnter", function(self)
        self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    end)
    btn:HookScript("OnLeave", function(self)
        self:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    end)
end

function SK:SkinCheckBox(cb)
    if not cb or cb._akameCheckSkinned then return end
    cb._akameCheckSkinned = true
    if cb.SetNormalTexture then cb:SetNormalTexture("") end
    if cb.SetPushedTexture then cb:SetPushedTexture("") end
    if cb.SetHighlightTexture then cb:SetHighlightTexture("") end

    local box = CreateFrame("Frame", nil, cb)
    box:SetSize(15, 15)
    box:SetPoint("CENTER", cb, "CENTER", 0, 0)
    box:SetFrameLevel(math.max(0, cb:GetFrameLevel()))
    AkameUI:CreateBackdrop(box, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

    local chk = cb.GetCheckedTexture and cb:GetCheckedTexture()
    if chk then
        chk:SetTexture(AkameUI.Media.SOLID)
        chk:ClearAllPoints()
        chk:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
        chk:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
        chk:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    end
end

function SK:SkinEditBox(eb, w, h)
    if not eb or eb._akameEditSkinned then return end
    eb._akameEditSkinned = true
    local n = eb:GetName()
    if n then
        for _, sfx in ipairs({ "Left", "Middle", "Right", "Mid" }) do
            self:HideNamedObject(n .. sfx)
        end
    end
    self:StripFrameTextures(eb)
    AkameUI:CreateBackdrop(eb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    if w and h then eb:SetSize(w, h) end
end

function SK:SkinDropDown(dd, width)
    if not dd or dd._akameDDSkinned then return end
    dd._akameDDSkinned = true
    local n = dd:GetName()
    if n then
        for _, sfx in ipairs({ "Left", "Middle", "Right" }) do
            self:HideNamedObject(n .. sfx)
        end
    end
    local bg = CreateFrame("Frame", nil, dd)
    bg:SetPoint("TOPLEFT", dd, "TOPLEFT", 16, -2)
    bg:SetPoint("BOTTOMRIGHT", dd, "BOTTOMRIGHT", -16, 6)
    if width then bg:SetWidth(width) end
    bg:SetFrameLevel(math.max(0, dd:GetFrameLevel()))
    AkameUI:CreateBackdrop(bg, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

    local btn = n and _G[n .. "Button"]
    if btn then
        self:SkinArrowButton(btn, "v")
        btn:SetSize(16, 16)
        btn:ClearAllPoints()
        btn:SetPoint("RIGHT", bg, "RIGHT", -2, 0)
    end
    local txt = n and _G[n .. "Text"]
    if txt then
        AkameUI:SetFont(txt, 10, "", false)
        txt:SetTextColor(0.93, 0.94, 0.97)
    end
end

function SK:SkinScrollBar(sb)
    if not sb or sb._akameScrollSkinned then return end
    sb._akameScrollSkinned = true
    local n = sb:GetName()
    self:StripFrameTextures(sb)
    local parent = sb:GetParent()
    if parent then
        local pn = parent:GetName()
        if pn then
            for _, sfx in ipairs({ "Top", "Middle", "Bottom", "ScrollBarTop", "ScrollBarMiddle", "ScrollBarBottom", "Track", "BG", "Background" }) do
                self:HideNamedObject(pn .. sfx)
            end
        end
        for _, reg in ipairs({ parent:GetRegions() }) do
            if reg and reg:GetObjectType() == "Texture" then
                local t = tostring(reg:GetTexture() or ""):lower()
                if t:find("scrollbar", 1, true) or t:find("paperdollinfo", 1, true) or t:find("class-trainer", 1, true) or t:find("ui-scrollbar", 1, true) then
                    reg:SetTexture(nil)
                    reg:SetAlpha(0)
                end
            end
        end
    end
    if n then
        for _, sfx in ipairs({ "Track", "BG", "Top", "Middle", "Bottom", "ScrollBarTop", "ScrollBarMiddle", "ScrollBarBottom" }) do
            self:HideNamedObject(n .. sfx)
        end
        local up = _G[n .. "ScrollUpButton"]
        local dn = _G[n .. "ScrollDownButton"]
        if up then self:SkinArrowButton(up, "^"); up:SetSize(14, 14) end
        if dn then self:SkinArrowButton(dn, "v"); dn:SetSize(14, 14) end
        local thumb = _G[n .. "ThumbTexture"] or (sb.GetThumbTexture and sb:GetThumbTexture())
        if thumb then
            thumb:SetTexture(AkameUI.Media.SOLID)
            thumb:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.80)
            thumb:SetSize(8, 18)
        end
    end
end

local function UpdateBottomTabAppearance(tab)
    if not tab or not tab._akamePill then return end
    local parent = tab:GetParent()
    local selectedId = parent and parent.selectedTab
    local isSel = (selectedId and tab:GetID() == selectedId) or (tab.isSelected)
    if not isSel and parent == SpellBookFrame and tab.bookType then
        isSel = (SpellBookFrame.bookType == tab.bookType)
    end
    local pill = tab._akamePill
    local fs = tab._akameFS or tab.text or (tab.GetFontString and tab:GetFontString())
    if fs and pill then
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", pill, "CENTER", 0, 0)
    end
    if tab.text and tab.text ~= fs and pill then
        tab.text:ClearAllPoints()
        tab.text:SetPoint("CENTER", pill, "CENTER", 0, 0)
    end

    if isSel then
        pill:SetBackdropColor(0.09, 0.095, 0.135, 0.97)
        pill:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        pill.topLine:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        pill.topLine:Show()
        if fs then fs:SetTextColor(0.98, 0.98, 1.0) end
    else
        pill:SetBackdropColor(0.04, 0.04, 0.06, 0.88)
        pill:SetBackdropBorderColor(0.13, 0.14, 0.18, 0.9)
        pill.topLine:Hide()
        if fs then fs:SetTextColor(0.62, 0.65, 0.72) end
    end
end

function SK:SkinBottomTab(tab)
    if not tab then return end
    if not tab._akameTabSkinned then
        tab._akameTabSkinned = true
        local n = tab:GetName()
        if n then
            for _, sfx in ipairs({
                "Left", "Middle", "Right",
                "LeftDisabled", "MiddleDisabled", "RightDisabled",
                "HighlightTexture",
            }) do
                self:HideNamedObject(n .. sfx)
            end
        end
        self:StripFrameTextures(tab)
        if tab.GetHighlightTexture and tab:GetHighlightTexture() then
            tab:GetHighlightTexture():SetTexture(nil)
            tab:GetHighlightTexture():SetAlpha(0)
        end

        local pill = CreateFrame("Frame", nil, tab)
        pill:SetPoint("TOPLEFT", tab, "TOPLEFT", 6, -2)
        pill:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -6, -2)
        pill:SetHeight(22)
        pill:SetFrameLevel(math.max(1, tab:GetFrameLevel()))
        AkameUI:CreateBackdrop(pill, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local line = AkameUI:CreateSolidTexture(pill, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        line:SetPoint("TOPLEFT", pill, "TOPLEFT", 1, -1)
        line:SetPoint("TOPRIGHT", pill, "TOPRIGHT", -1, -1)
        line:SetHeight(2)
        pill.topLine = line
        tab._akamePill = pill

        local fs = (n and _G[n .. "Text"]) or (tab.GetFontString and tab:GetFontString())
        if fs then
            AkameUI:SetFont(fs, 10, "OUTLINE", true)
            fs:ClearAllPoints()
            fs:SetPoint("CENTER", pill, "CENTER", 0, 0)
            tab._akameFS = fs
        end

        tab:HookScript("OnEnter", function(self)
            if self._akamePill then
                self._akamePill:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
            end
            if self._akameFS then self._akameFS:SetTextColor(1, 1, 1) end
        end)
        tab:HookScript("OnLeave", function(self)
            UpdateBottomTabAppearance(self)
        end)
    end
    UpdateBottomTabAppearance(tab)
end

-------------------------------------------------------------------------------
-- 2. INFORMACIÓN DE PERSONAJE (CharacterFrame, PaperDoll, Rep, Hab., Mascota)
-------------------------------------------------------------------------------
local CHAR_SLOTS = {
    "HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "ShirtSlot",
    "TabardSlot", "WristSlot", "HandsSlot", "WaistSlot", "LegsSlot", "FeetSlot",
    "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot",
    "MainHandSlot", "SecondaryHandSlot", "RangedSlot", "AmmoSlot",
}

local function UpdateEquipmentSlotQuality(unit, prefix, slotName)
    local btn = _G[prefix .. slotName]
    if not btn or not btn._akameSlotBg then return end
    local slotId = btn:GetID()
    local icon = _G[prefix .. slotName .. "IconTexture"]
    local link = slotId and GetInventoryItemLink and GetInventoryItemLink(unit, slotId)
    if link then
        local _, _, quality, iLevel = GetItemInfo(link)
        if icon then icon:SetVertexColor(1, 1, 1) end
        if quality and quality >= 2 and GetItemQualityColor then
            local r, g, b = GetItemQualityColor(quality)
            btn._akameSlotBg:SetBackdropBorderColor(r, g, b, 1)
        else
            btn._akameSlotBg:SetBackdropBorderColor(0.32, 0.35, 0.42, 1)
        end
        if btn._akameIlvl then
            btn._akameIlvl:SetText((iLevel and iLevel > 1) and tostring(iLevel) or "")
        end
    else
        if icon then icon:SetVertexColor(0.48, 0.50, 0.58) end
        btn._akameSlotBg:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        if btn._akameIlvl then btn._akameIlvl:SetText("") end
    end
end

local function SkinEquipmentSlot(prefix, slotName)
    local full = prefix .. slotName
    local btn = _G[full]
    if not btn or btn._akameSlotBg then return end

    SK:HideNamedObject(full .. "NormalTexture")
    SK:HideNamedObject(full .. "Frame")
    if btn.SetNormalTexture then btn:SetNormalTexture("") end
    for _, reg in ipairs({ btn:GetRegions() }) do
        if reg and reg:GetObjectType() == "Texture" then
            local rName = reg:GetName() or ""
            if not rName:find("IconTexture", 1, true) and not rName:find("Cooldown", 1, true) then
                reg:SetTexture(nil)
                reg:SetAlpha(0)
            end
        end
    end

    local icon = _G[full .. "IconTexture"]
    if icon then
        AkameUI:SkinIcon(icon)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    end

    local bg = CreateFrame("Frame", nil, btn)
    bg:SetAllPoints(btn)
    bg:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
    AkameUI:CreateBackdrop(bg, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    btn._akameSlotBg = bg

    local ilvl = btn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(ilvl, 9, "OUTLINE", true)
    ilvl:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 2)
    ilvl:SetTextColor(1, 0.86, 0.28)
    btn._akameIlvl = ilvl
end

local function RefreshAllPlayerSlotQualities()
    for _, s in ipairs(CHAR_SLOTS) do
        UpdateEquipmentSlotQuality("player", "Character", s)
    end
end

local function SkinCharacterFrame()
    if not CharacterFrame or skinned.CharacterFrame then return end
    skinned.CharacterFrame = true

    SK:HideNamedObject("CharacterFramePortrait")
    SK:StripFrameTextures(CharacterFrame)
    local panelBg = SK:CreatePanelBackdrop(CharacterFrame, 10, -12, -31, 74)
    SK:SkinCloseButton(CharacterFrameCloseButton, panelBg, -4, -4)

    if CharacterNameText then
        AkameUI:SetFont(CharacterNameText, 12, "OUTLINE", true)
        CharacterNameText:SetTextColor(0.98, 0.98, 1.0)
    end
    if CharacterLevelText then
        AkameUI:SetFont(CharacterLevelText, 10, "OUTLINE", false)
    end

    -- PaperDollFrame (Equipamiento + Modelo 3D + Stats + Resistencias)
    if PaperDollFrame then
        SK:StripFrameTextures(PaperDollFrame)
        for _, s in ipairs(CHAR_SLOTS) do
            SkinEquipmentSlot("Character", s)
        end

        if CharacterModelFrame then
            local mCard = CreateFrame("Frame", nil, PaperDollFrame)
            mCard:SetPoint("TOPLEFT", CharacterModelFrame, "TOPLEFT", -2, 2)
            mCard:SetPoint("BOTTOMRIGHT", CharacterModelFrame, "BOTTOMRIGHT", 2, -2)
            mCard:SetFrameLevel(math.max(0, CharacterModelFrame:GetFrameLevel() - 1))
            AkameUI:CreateBackdrop(mCard, { 0.048, 0.052, 0.075, 0.88 }, AkameUI.Colors.border, 1)
            SK:SkinArrowButton(CharacterModelFrameRotateLeftButton, "<")
            SK:SkinArrowButton(CharacterModelFrameRotateRightButton, ">")
        end

        for i = 1, 5 do
            local res = _G["MagicResFrame" .. i]
            if res and not res._akameResBg then
                local rbg = CreateFrame("Frame", nil, res)
                rbg:SetAllPoints(res)
                rbg:SetFrameLevel(math.max(0, res:GetFrameLevel()))
                AkameUI:CreateBackdrop(rbg, { 0, 0, 0, 0 }, AkameUI.Colors.border, 1)
                res._akameResBg = rbg
            end
        end

        if CharacterAttributesFrame then
            SK:StripFrameTextures(CharacterAttributesFrame)
            if PlayerStatFrameLeft1 and PlayerStatFrameLeft6 then
                local lCard = CreateFrame("Frame", nil, CharacterAttributesFrame)
                lCard:SetPoint("TOPLEFT", PlayerStatFrameLeft1, "TOPLEFT", -6, 4)
                lCard:SetPoint("BOTTOMRIGHT", PlayerStatFrameLeft6, "BOTTOMRIGHT", 4, -4)
                lCard:SetFrameLevel(math.max(0, CharacterAttributesFrame:GetFrameLevel()))
                AkameUI:CreateBackdrop(lCard, { 0.062, 0.066, 0.094, 0.95 }, AkameUI.Colors.border, 1)
            end
            if PlayerStatFrameRight1 and PlayerStatFrameRight6 then
                local rCard = CreateFrame("Frame", nil, CharacterAttributesFrame)
                rCard:SetPoint("TOPLEFT", PlayerStatFrameRight1, "TOPLEFT", -6, 4)
                rCard:SetPoint("BOTTOMRIGHT", PlayerStatFrameRight6, "BOTTOMRIGHT", 4, -4)
                rCard:SetFrameLevel(math.max(0, CharacterAttributesFrame:GetFrameLevel()))
                AkameUI:CreateBackdrop(rCard, { 0.062, 0.066, 0.094, 0.95 }, AkameUI.Colors.border, 1)
            end
            SK:SkinDropDown(PlayerStatFrameLeftDropDown)
            SK:SkinDropDown(PlayerStatFrameRightDropDown)
            SK:SkinDropDown(PlayerTitleDropDown)
        end

        if GearManagerToggleButton then
            SK:SkinButton(GearManagerToggleButton)
        end

        if PaperDollItemSlotButton_Update then
            hooksecurefunc("PaperDollItemSlotButton_Update", function(btn)
                if btn and btn.GetName then
                    local n = btn:GetName() or ""
                    local slot = n:match("^Character(.+)$")
                    if slot then UpdateEquipmentSlotQuality("player", "Character", slot) end
                end
            end)
        end
        PaperDollFrame:HookScript("OnShow", RefreshAllPlayerSlotQualities)
        RefreshAllPlayerSlotQualities()
    end

    -- PetPaperDollFrame (Mascotas / Monturas / Compañeros en 3.3.5a)
    if PetPaperDollFrame then
        SK:StripFrameTextures(PetPaperDollFrame)
        if PetPaperDollFrameExpBar then
            SK:StripFrameTextures(PetPaperDollFrameExpBar)
            PetPaperDollFrameExpBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
            AkameUI:CreateBackdrop(PetPaperDollFrameExpBar, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        end
        if PetModelFrameRotateLeftButton then SK:SkinArrowButton(PetModelFrameRotateLeftButton, "<") end
        if PetModelFrameRotateRightButton then SK:SkinArrowButton(PetModelFrameRotateRightButton, ">") end
        if PetPaperDollCloseButton then SK:SkinButton(PetPaperDollCloseButton) end
        for i = 1, 3 do
            local pTab = _G["PetPaperDollFrameTab" .. i]
            if pTab then SK:SkinBottomTab(pTab) end
        end
        if PetPaperDollFrameCompanionFrame then
            SK:StripFrameTextures(PetPaperDollFrameCompanionFrame)
            SK:SkinArrowButton(CompanionPrevPageButton, "<")
            SK:SkinArrowButton(CompanionNextPageButton, ">")
            SK:SkinButton(CompanionSummonButton)
            for i = 1, 12 do
                local cb = _G["CompanionButton" .. i]
                if cb then
                    SK:HideNamedObject("CompanionButton" .. i .. "SlotFrame")
                    local ic = _G["CompanionButton" .. i .. "IconTexture"]
                    if ic then AkameUI:SkinIcon(ic) end
                    AkameUI:CreateBackdrop(cb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
                end
            end
        end
    end

    -- ReputationFrame (Barras de Reputación Planas)
    if ReputationFrame then
        SK:StripFrameTextures(ReputationFrame)
        if ReputationListScrollFrameScrollBar then SK:SkinScrollBar(ReputationListScrollFrameScrollBar) end
        for i = 1, NUM_FACTIONS_DISPLAYED or 15 do
            local bar = _G["ReputationBar" .. i .. "ReputationBar"]
            if bar then
                SK:HideNamedObject("ReputationBar" .. i .. "ReputationBarLeftTexture")
                SK:HideNamedObject("ReputationBar" .. i .. "ReputationBarRightTexture")
                SK:HideNamedObject("ReputationBar" .. i .. "Background")
                SK:HideNamedObject("ReputationBar" .. i .. "LeftLine")
                SK:HideNamedObject("ReputationBar" .. i .. "BottomLine")
                bar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
                if not bar._akameRepBg then
                    local rbg = CreateFrame("Frame", nil, bar)
                    rbg:SetPoint("TOPLEFT", -1, 1)
                    rbg:SetPoint("BOTTOMRIGHT", 1, -1)
                    rbg:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
                    AkameUI:CreateBackdrop(rbg, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
                    bar._akameRepBg = rbg
                end
            end
        end
        if ReputationDetailFrame then
            SK:StripFrameTextures(ReputationDetailFrame)
            AkameUI:CreateBackdrop(ReputationDetailFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
            SK:SkinCloseButton(ReputationDetailCloseButton, ReputationDetailFrame, -4, -4)
            SK:SkinCheckBox(ReputationDetailAtWarCheckBox)
            SK:SkinCheckBox(ReputationDetailInactiveCheckBox)
            SK:SkinCheckBox(ReputationDetailMainScreenCheckBox)
        end
    end

    -- SkillFrame (Barras de Habilidades y Profesiones Planas)
    if SkillFrame then
        SK:StripFrameTextures(SkillFrame)
        if SkillFrameExpandButtonFrame then
            SK:StripFrameTextures(SkillFrameExpandButtonFrame)
            SK:HideNamedObject("SkillFrameExpandTabLeft")
            SK:HideNamedObject("SkillFrameExpandTabMiddle")
            SK:HideNamedObject("SkillFrameExpandTabRight")
        end
        if SkillListScrollFrameScrollBar then SK:SkinScrollBar(SkillListScrollFrameScrollBar) end
        if SkillDetailScrollFrameScrollBar then SK:SkinScrollBar(SkillDetailScrollFrameScrollBar) end
        if SkillFrameCancelButton then SK:SkinButton(SkillFrameCancelButton) end
        for i = 1, SKILLS_TO_DISPLAY or 12 do
            local sr = _G["SkillRankFrame" .. i]
            if sr then
                SK:HideNamedObject("SkillRankFrame" .. i .. "BorderNormal")
                SK:HideNamedObject("SkillRankFrame" .. i .. "BorderPulse")
                SK:HideNamedObject("SkillRankFrame" .. i .. "BorderHighlight")
                sr:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
                if not sr._akameSkillBg then
                    local sbg = CreateFrame("Frame", nil, sr)
                    sbg:SetPoint("TOPLEFT", -1, 1)
                    sbg:SetPoint("BOTTOMRIGHT", 1, -1)
                    sbg:SetFrameLevel(math.max(0, sr:GetFrameLevel() - 1))
                    AkameUI:CreateBackdrop(sbg, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
                    sr._akameSkillBg = sbg
                end
            end
        end
    end

    -- TokenFrame (Monedas / Emblemas)
    if TokenFrame then
        SK:StripFrameTextures(TokenFrame)
        if TokenFrameCancelButton then SK:SkinButton(TokenFrameCancelButton) end
        if TokenFrameContainerScrollBar then SK:SkinScrollBar(TokenFrameContainerScrollBar) end
        if TokenFramePopup then
            SK:StripFrameTextures(TokenFramePopup)
            AkameUI:CreateBackdrop(TokenFramePopup, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
            SK:SkinCloseButton(TokenFramePopupCloseButton, TokenFramePopup, -4, -4)
            SK:SkinCheckBox(TokenFramePopupInactiveCheckBox)
            SK:SkinCheckBox(TokenFramePopupBackpackCheckBox)
        end
    end

    for i = 1, 5 do
        local tab = _G["CharacterFrameTab" .. i]
        if tab then SK:SkinBottomTab(tab) end
    end
end

-------------------------------------------------------------------------------
-- 3. LIBRO DE HECHIZOS (SpellBookFrame)
-------------------------------------------------------------------------------
local function UpdateStyledSpellButton(btn)
    if not btn or not btn:GetName() then return end
    local n = btn:GetName()
    local icon = _G[n .. "IconTexture"]
    local nameFS = _G[n .. "SpellName"]
    local subFS = _G[n .. "SubSpellName"]
    local hasSpell = icon and icon:IsShown() and icon:GetTexture()

    if btn._akameSlotBg then
        if hasSpell then
            btn._akameSlotBg:SetAlpha(1)
            btn._akameSlotBg:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        else
            btn._akameSlotBg:SetAlpha(0.28)
        end
    end
    if nameFS then
        AkameUI:SetFont(nameFS, 10.5, "", true)
        nameFS:SetTextColor(0.97, 0.90, 0.62)
    end
    if subFS then
        AkameUI:SetFont(subFS, 9.5, "", false)
        subFS:SetTextColor(0.65, 0.69, 0.78)
    end
end

local function SkinSpellBookFrame()
    if not SpellBookFrame or skinned.SpellBookFrame then return end
    skinned.SpellBookFrame = true

    -- Eliminar retrato redondo del libro, bordes de piedra y pergamino marrón
    SK:StripFrameTextures(SpellBookFrame)
    SK:HideNamedObject("SpellBookPage1")
    SK:HideNamedObject("SpellBookPage2")

    local panelBg = SK:CreatePanelBackdrop(SpellBookFrame, 10, -12, -31, 82)
    SK:SkinCloseButton(SpellBookCloseButton, panelBg, -4, -4)

    -- Tarjeta interior pizarra oscura detrás de los 12 hechizos (dejando aire limpio arriba de < Ant. / Sig. >)
    local pageCard = SK:CreateInnerCard(SpellBookFrame, panelBg, 8, -58, -8, 34)
    pageCard:SetFrameLevel(math.max(1, panelBg:GetFrameLevel() + 1))

    if SpellBookTitleText then
        AkameUI:SetFont(SpellBookTitleText, 12, "OUTLINE", true)
        SpellBookTitleText:SetTextColor(0.98, 0.98, 1.0)
    end
    if SpellBookPageText then
        AkameUI:SetFont(SpellBookPageText, 10, "OUTLINE", false)
        SpellBookPageText:SetTextColor(0.84, 0.86, 0.92)
    end

    if ShowAllSpellRanksCheckBox then
        SK:SkinCheckBox(ShowAllSpellRanksCheckBox)
        if ShowAllSpellRanksCheckBoxText then
            AkameUI:SetFont(ShowAllSpellRanksCheckBoxText, 9.5, "", false)
            ShowAllSpellRanksCheckBoxText:SetTextColor(0.86, 0.88, 0.94)
        end
    end

    SK:SkinArrowButton(SpellBookPrevPageButton, "<")
    SK:SkinArrowButton(SpellBookNextPageButton, ">")

    -- 12 casillas de hechizos por página
    for i = 1, SPELLS_PER_PAGE or 12 do
        local n = "SpellButton" .. i
        local btn = _G[n]
        if btn then
            SK:HideNamedObject(n .. "Background")
            SK:HideNamedObject(n .. "SlotFrame")
            SK:HideNamedObject(n .. "NormalTexture")
            if btn.SetNormalTexture then btn:SetNormalTexture("") end

            btn:SetFrameLevel(math.max(3, pageCard:GetFrameLevel() + 2))

            local ic = _G[n .. "IconTexture"]
            if ic then
                AkameUI:SkinIcon(ic)
                ic:ClearAllPoints()
                ic:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
                ic:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
                ic:SetAlpha(1)
            end

            -- Parentar el slot a pageCard (nivel inferior a btn) para que nunca tape el IconTexture del hechizo
            local sbg = CreateFrame("Frame", nil, pageCard)
            sbg:SetAllPoints(btn)
            sbg:SetFrameLevel(math.max(1, pageCard:GetFrameLevel()))
            AkameUI:CreateBackdrop(sbg, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
            btn._akameSlotBg = sbg

            UpdateStyledSpellButton(btn)
        end
    end

    if SpellButton_UpdateButton then
        hooksecurefunc("SpellButton_UpdateButton", function(self)
            UpdateStyledSpellButton(self)
        end)
    end
    if SpellBookFrame_Update then
        hooksecurefunc("SpellBookFrame_Update", function()
            if SpellBookPageText then SpellBookPageText:SetTextColor(0.84, 0.86, 0.92) end
            for i = 1, SPELLS_PER_PAGE or 12 do
                UpdateStyledSpellButton(_G["SpellButton" .. i])
            end
            for i = 1, 3 do
                local bt = _G["SpellBookFrameTabButton" .. i]
                if bt and bt._akamePill then UpdateBottomTabAppearance(bt) end
            end
            for i = 1, MAX_SKILLLINE_TABS or 8 do
                local st = _G["SpellBookSkillLineTab" .. i]
                if st and st._akameTabBg then
                    local isChecked = st.GetChecked and st:GetChecked()
                    if isChecked then
                        st._akameTabBg:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
                    else
                        st._akameTabBg:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
                    end
                end
            end
        end)
    end

    -- Pestañas laterales de ramas (General / Sagrado / Protección / Represión)
    -- ¡Importante en 3.3.5a!: GetNormalTexture() contiene el icono de la rama; NO borrarlo, solo recortarlo.
    for i = 1, MAX_SKILLLINE_TABS or 8 do
        local st = _G["SpellBookSkillLineTab" .. i]
        if st then
            for _, reg in ipairs({ st:GetRegions() }) do
                if reg and reg:GetObjectType() == "Texture" and reg ~= st:GetNormalTexture() and reg ~= st:GetCheckedTexture() and reg ~= st:GetHighlightTexture() then
                    reg:SetTexture(nil)
                    reg:SetAlpha(0)
                end
            end
            local nt = st:GetNormalTexture()
            if nt then
                AkameUI:SkinIcon(nt)
                nt:ClearAllPoints()
                nt:SetPoint("TOPLEFT", st, "TOPLEFT", 2, -2)
                nt:SetPoint("BOTTOMRIGHT", st, "BOTTOMRIGHT", -2, 2)
            end
            local ct = st:GetCheckedTexture()
            if ct then
                ct:SetTexture(AkameUI.Media.SOLID)
                ct:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.25)
                ct:SetAllPoints(st)
            end
            local tbg = CreateFrame("Frame", nil, st)
            tbg:SetAllPoints(st)
            tbg:SetFrameLevel(math.max(0, st:GetFrameLevel() - 1))
            AkameUI:CreateBackdrop(tbg, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
            st._akameTabBg = tbg
        end
    end

    -- Pestañas inferiores (Libro hechizos / Mascota) ancladas al ras del borde inferior del panel
    for i = 1, 3 do
        local bTab = _G["SpellBookFrameTabButton" .. i]
        if bTab then
            SK:SkinBottomTab(bTab)
            bTab:ClearAllPoints()
            if i == 1 then
                bTab:SetPoint("TOPLEFT", panelBg, "BOTTOMLEFT", -4, 2)
            else
                bTab:SetPoint("LEFT", _G["SpellBookFrameTabButton" .. (i - 1)], "RIGHT", -8, 0)
            end
        end
    end
end

-------------------------------------------------------------------------------
-- 4. MISIONES Y DIÁLOGOS DE NPC (QuestLogFrame, GossipFrame, QuestFrame)
-------------------------------------------------------------------------------
local QUEST_HEADER_FONTS = {
    "QuestInfoTitleHeader", "QuestInfoDescriptionHeader", "QuestInfoObjectivesHeader",
    "QuestInfoRewardsHeader", "QuestProgressTitleText", "QuestProgressRequiredItemsText",
    "CurrentQuestsText", "AvailableQuestsText",
}

local QUEST_BODY_FONTS = {
    "QuestInfoDescriptionText", "QuestInfoObjectivesText", "QuestInfoGroupSize",
    "QuestInfoRewardText", "QuestInfoItemChooseText", "QuestInfoItemReceiveText",
    "QuestInfoSpellLearnText", "QuestInfoXPFrameReceiveText",
    "QuestProgressText", "GreetingText", "GossipGreetingText", "EmptyQuestLogFrameText",
}

local function RecolorQuestAndGossipFonts()
    for _, n in ipairs(QUEST_HEADER_FONTS) do
        local fs = _G[n]
        if fs and fs.SetTextColor then
            AkameUI:SetFont(fs, 12.5, "", true)
            fs:SetTextColor(1.0, 0.84, 0.30)
        end
    end
    for _, n in ipairs(QUEST_BODY_FONTS) do
        local fs = _G[n]
        if fs and fs.SetTextColor then
            AkameUI:SetFont(fs, 11, "", false)
            fs:SetTextColor(0.91, 0.92, 0.96)
        end
    end
    for i = 1, 10 do
        local obj = _G["QuestInfoObjective" .. i]
        if obj and obj.SetTextColor then obj:SetTextColor(0.86, 0.88, 0.94) end
    end
    local function LightenDarkQuestText(btn)
        if not btn or not btn.GetText then return end
        local txt = btn:GetText()
        if type(txt) == "string" and txt ~= "" then
            local fixed = txt
                :gsub("|c[fF][fF]000000", "|cffffd100")
                :gsub("|c[fF][fF]191919", "|cffffd100")
                :gsub("|c[fF][fF]333333", "|cffffd100")
                :gsub("|c[fF][fF]0000[fF][fF]", "|cff38bdf8")
                :gsub("|c[fF][fF]0008e8", "|cff38bdf8")
            if fixed ~= txt then
                btn:SetText(fixed)
            end
        end
        local fs = btn.GetFontString and btn:GetFontString()
        if fs then fs:SetTextColor(1.0, 0.88, 0.42) end
    end

    for i = 1, 32 do
        LightenDarkQuestText(_G["GossipTitleButton" .. i])
        LightenDarkQuestText(_G["QuestTitleButton" .. i])
    end
end

local function SkinQuestAndGossipFrames()
    -- GossipFrame (Diálogo de NPCs)
    if GossipFrame and not skinned.GossipFrame then
        skinned.GossipFrame = true
        SK:HideNamedObject("GossipFramePortrait")
        SK:StripFrameTextures(GossipFrame)
        if GossipFrameGreetingPanel then SK:StripFrameTextures(GossipFrameGreetingPanel) end
        local pBg = SK:CreatePanelBackdrop(GossipFrame, 10, -12, -31, 66)
        SK:SkinCloseButton(GossipFrameCloseButton, pBg, -4, -4)
        SK:CreateInnerCard(GossipFrame, pBg, 8, -52, -8, 36)
        if GossipFrameGreetingGoodbyeButton then SK:SkinButton(GossipFrameGreetingGoodbyeButton) end
        if GossipGreetingScrollFrameScrollBar then SK:SkinScrollBar(GossipGreetingScrollFrameScrollBar) end
        if GossipFrameUpdate then hooksecurefunc("GossipFrameUpdate", RecolorQuestAndGossipFonts) end
        GossipFrame:HookScript("OnShow", RecolorQuestAndGossipFonts)
    end

    -- QuestFrame (Aceptar / Entregar Misión con NPC)
    if QuestFrame and not skinned.QuestFrame then
        skinned.QuestFrame = true
        SK:HideNamedObject("QuestFramePortrait")
        SK:StripFrameTextures(QuestFrame)
        local pBg = SK:CreatePanelBackdrop(QuestFrame, 10, -12, -31, 66)
        SK:SkinCloseButton(QuestFrameCloseButton, pBg, -4, -4)
        SK:CreateInnerCard(QuestFrame, pBg, 8, -52, -8, 36)

        for _, sub in ipairs({ "QuestFrameDetailPanel", "QuestFrameProgressPanel", "QuestFrameRewardPanel", "QuestFrameGreetingPanel" }) do
            if _G[sub] then SK:StripFrameTextures(_G[sub]) end
        end
        for _, sb in ipairs({ "QuestDetailScrollFrameScrollBar", "QuestProgressScrollFrameScrollBar", "QuestRewardScrollFrameScrollBar", "QuestGreetingScrollFrameScrollBar" }) do
            if _G[sb] then SK:SkinScrollBar(_G[sb]) end
        end
        for _, b in ipairs({
            "QuestFrameAcceptButton", "QuestFrameDeclineButton",
            "QuestFrameCompleteButton", "QuestFrameGoodbyeButton",
            "QuestFrameCompleteQuestButton", "QuestFrameCancelButton",
            "QuestFrameGreetingGoodbyeButton",
        }) do
            if _G[b] then SK:SkinButton(_G[b]) end
        end

        if QuestInfo_Display then hooksecurefunc("QuestInfo_Display", RecolorQuestAndGossipFonts) end
        if QuestFrameProgressItems_Update then hooksecurefunc("QuestFrameProgressItems_Update", RecolorQuestAndGossipFonts) end
        if QuestFrameGreetingPanel_OnShow then hooksecurefunc("QuestFrameGreetingPanel_OnShow", RecolorQuestAndGossipFonts) end
        QuestFrame:HookScript("OnShow", RecolorQuestAndGossipFonts)
    end

    -- QuestLogFrame (Registro de Misiones WotLK 3.3.5a)
    if QuestLogFrame and not skinned.QuestLogFrame then
        skinned.QuestLogFrame = true
        SK:StripFrameTextures(QuestLogFrame)
        if EmptyQuestLogFrame then SK:StripFrameTextures(EmptyQuestLogFrame) end
        if QuestLogCount then SK:StripFrameTextures(QuestLogCount) end

        -- En 3.3.5a QuestLogFrameCloseButton marca la esquina superior derecha real tanto en modo doble como vacío
        local qBg = CreateFrame("Frame", nil, QuestLogFrame)
        qBg:SetPoint("TOPLEFT", QuestLogFrame, "TOPLEFT", 10, -12)
        if QuestLogFrameCloseButton then
            qBg:SetPoint("TOPRIGHT", QuestLogFrameCloseButton, "TOPRIGHT", -2, -2)
        else
            qBg:SetPoint("TOPRIGHT", QuestLogFrame, "TOPRIGHT", -30, -12)
        end
        qBg:SetPoint("BOTTOM", QuestLogFrame, "BOTTOM", 0, 12)
        qBg:SetFrameLevel(math.max(0, QuestLogFrame:GetFrameLevel()))
        AkameUI:CreateBackdrop(qBg, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        local acc = AkameUI:CreateSolidTexture(qBg, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
        acc:SetPoint("TOPLEFT", 1, -1)
        acc:SetPoint("TOPRIGHT", -1, -1)
        acc:SetHeight(2)
        QuestLogFrame._akamePanelBg = qBg

        SK:SkinCloseButton(QuestLogFrameCloseButton)
        if QuestLogDetailScrollFrame then
            SK:StripFrameTextures(QuestLogDetailScrollFrame)
            local dCard = CreateFrame("Frame", nil, QuestLogDetailScrollFrame)
            dCard:SetPoint("TOPLEFT", -4, 4)
            dCard:SetPoint("BOTTOMRIGHT", 22, -4)
            dCard:SetFrameLevel(math.max(0, QuestLogDetailScrollFrame:GetFrameLevel() - 1))
            AkameUI:CreateBackdrop(dCard, { 0.062, 0.066, 0.094, 0.95 }, AkameUI.Colors.border, 1)
        end
        if QuestLogScrollFrame then
            SK:StripFrameTextures(QuestLogScrollFrame)
        end
        for _, sb in ipairs({ "QuestLogScrollFrameScrollBar", "QuestLogDetailScrollFrameScrollBar", "QuestLogListScrollFrameScrollBar" }) do
            if _G[sb] then SK:SkinScrollBar(_G[sb]) end
        end
        for _, b in ipairs({
            "QuestLogFrameAbandonButton", "QuestLogFramePushQuestButton",
            "QuestLogFrameTrackButton", "QuestLogFrameCancelButton",
        }) do
            if _G[b] then SK:SkinButton(_G[b]) end
        end
        if QuestLogFrameShowMapButton then
            SK:SkinButton(QuestLogFrameShowMapButton)
            QuestLogFrameShowMapButton:SetSize(108, 22)
            QuestLogFrameShowMapButton:ClearAllPoints()
            QuestLogFrameShowMapButton:SetPoint("TOPRIGHT", qBg, "TOPRIGHT", -8, -28)
            local mTxt = _G["QuestLogFrameShowMapButtonText"] or (QuestLogFrameShowMapButton.GetFontString and QuestLogFrameShowMapButton:GetFontString())
            if mTxt then
                mTxt:ClearAllPoints()
                mTxt:SetPoint("CENTER", QuestLogFrameShowMapButton, "CENTER", 0, 0)
            end
        end
        QuestLogFrame:HookScript("OnShow", RecolorQuestAndGossipFonts)
    end

    -- QuestLogDetailFrame (Ventana independiente "Detalles de misión" al clickear desde el tracker)
    if QuestLogDetailFrame and not skinned.QuestLogDetailFrame then
        skinned.QuestLogDetailFrame = true
        SK:HideNamedObject("QuestLogDetailFramePortrait")
        SK:StripFrameTextures(QuestLogDetailFrame)
        if QuestLogDetailScrollFrame then SK:StripFrameTextures(QuestLogDetailScrollFrame) end
        if QuestLogDetailScrollChildFrame then SK:StripFrameTextures(QuestLogDetailScrollChildFrame) end

        local dBg = CreateFrame("Frame", nil, QuestLogDetailFrame)
        dBg:SetPoint("TOPLEFT", QuestLogDetailFrame, "TOPLEFT", 10, -12)
        if QuestLogDetailFrameCloseButton then
            dBg:SetPoint("TOPRIGHT", QuestLogDetailFrameCloseButton, "TOPRIGHT", -2, -2)
        else
            dBg:SetPoint("TOPRIGHT", QuestLogDetailFrame, "TOPRIGHT", -6, -12)
        end
        dBg:SetPoint("BOTTOM", QuestLogDetailFrame, "BOTTOM", 0, 6)
        dBg:SetFrameLevel(math.max(0, QuestLogDetailFrame:GetFrameLevel()))
        AkameUI:CreateBackdrop(dBg, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        local dAcc = AkameUI:CreateSolidTexture(dBg, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
        dAcc:SetPoint("TOPLEFT", 1, -1)
        dAcc:SetPoint("TOPRIGHT", -1, -1)
        dAcc:SetHeight(2)
        dBg.topAccent = dAcc
        QuestLogDetailFrame._akamePanelBg = dBg

        SK:SkinCloseButton(QuestLogDetailFrameCloseButton, dBg, -4, -4)
        if QuestLogDetailTitleText then
            AkameUI:SetFont(QuestLogDetailTitleText, 12, "OUTLINE", true)
            QuestLogDetailTitleText:SetTextColor(1.0, 0.84, 0.28)
        end
        if QuestLogDetailScrollFrame then
            local dCard = CreateFrame("Frame", nil, QuestLogDetailScrollFrame)
            dCard:SetPoint("TOPLEFT", -4, 4)
            dCard:SetPoint("BOTTOMRIGHT", 22, -4)
            dCard:SetFrameLevel(math.max(0, QuestLogDetailScrollFrame:GetFrameLevel() - 1))
            AkameUI:CreateBackdrop(dCard, { 0.062, 0.066, 0.094, 0.95 }, AkameUI.Colors.border, 1)
        end
        if QuestLogDetailScrollFrameScrollBar then SK:SkinScrollBar(QuestLogDetailScrollFrameScrollBar) end

        local function RefreshQuestDetailButtons()
            for _, ch in ipairs({ QuestLogDetailFrame:GetChildren() }) do
                if ch and ch:GetObjectType() == "Button" and ch ~= QuestLogDetailFrameCloseButton then
                    local cn = ch:GetName() or ""
                    if not cn:find("CloseButton", 1, true) then
                        SK:SkinButton(ch)
                    end
                end
            end
            RecolorQuestAndGossipFonts()
        end
        RefreshQuestDetailButtons()
        QuestLogDetailFrame:HookScript("OnShow", RefreshQuestDetailButtons)
    end
end

-------------------------------------------------------------------------------
-- 5. SOCIAL, VENDEDOR, CORREO, LFD, PVP, PROBADOR Y MENÚS DEL SISTEMA
-------------------------------------------------------------------------------
local function SkinCoreGamePanels()
    -- FriendsFrame (Amigos / Quién / Hermandad / Chat / Banda)
    if FriendsFrame and not skinned.FriendsFrame then
        skinned.FriendsFrame = true
        SK:HideNamedObject("FriendsFrameIcon")
        SK:StripFrameTextures(FriendsFrame)
        local pBg = SK:CreatePanelBackdrop(FriendsFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(FriendsFrameCloseButton, pBg, -4, -4)
        for _, sub in ipairs({ "FriendsListFrame", "IgnoreListFrame", "PendingListFrame", "WhoFrame", "GuildFrame", "ChannelFrame", "RaidFrame" }) do
            if _G[sub] then SK:StripFrameTextures(_G[sub]) end
        end
        for _, b in ipairs({
            "FriendsFrameAddFriendButton", "FriendsFrameSendMessageButton",
            "FriendsFrameIgnorePlayerButton", "FriendsFrameUnsquelchButton",
            "WhoFrameWhoButton", "WhoFrameAddFriendButton", "WhoFrameGroupInviteButton",
            "GuildFrameControlButton", "GuildFrameAddMemberButton", "GuildFrameGuildInformationButton",
            "RaidFrameConvertToRaidButton", "RaidFrameRaidInfoButton",
            "RaidFrameRaidBrowserButton", "RaidFrameNotInRaidRaidBrowserButton",
            "ChannelFrameNewButton",
        }) do
            if _G[b] then SK:SkinButton(_G[b]) end
        end
        if ChannelFrameVerticalBar then SK:HideNamedObject(ChannelFrameVerticalBar) end
        for i = 1, MAX_DISPLAY_CHANNEL_BUTTONS or 22 do
            local cb = _G["ChannelButton" .. i]
            if cb then
                SK:HideNamedObject("ChannelButton" .. i .. "NormalTexture")
                if cb.SetNormalTexture then cb:SetNormalTexture("") end
                SK:StripFrameTextures(cb)
                AkameUI:CreateBackdrop(cb, { 0.062, 0.066, 0.094, 0.90 }, AkameUI.Colors.border, 1)
            end
        end
        for _, sb in ipairs({ "FriendsFrameFriendsScrollFrameScrollBar", "WhoListScrollFrameScrollBar", "GuildListScrollFrameScrollBar", "ChannelListScrollFrameScrollBar", "ChannelRosterScrollFrameScrollBar" }) do
            if _G[sb] then SK:SkinScrollBar(_G[sb]) end
        end
        for i = 1, 4 do
            local wh = _G["WhoFrameColumnHeader" .. i]
            if wh then
                SK:HideNamedObject("WhoFrameColumnHeader" .. i .. "Left")
                SK:HideNamedObject("WhoFrameColumnHeader" .. i .. "Middle")
                SK:HideNamedObject("WhoFrameColumnHeader" .. i .. "Right")
                SK:StripFrameTextures(wh)
                AkameUI:CreateBackdrop(wh, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
            end
            local gh = _G["GuildFrameColumnHeader" .. i]
            if gh then
                SK:HideNamedObject("GuildFrameColumnHeader" .. i .. "Left")
                SK:HideNamedObject("GuildFrameColumnHeader" .. i .. "Middle")
                SK:HideNamedObject("GuildFrameColumnHeader" .. i .. "Right")
                SK:StripFrameTextures(gh)
                AkameUI:CreateBackdrop(gh, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
            end
        end
        if WhoFrameEditBox then
            SK:SkinEditBox(WhoFrameEditBox)
            WhoFrameEditBox:SetHeight(20)
            WhoFrameEditBox:SetTextInsets(6, 6, 0, 0)
            WhoFrameEditBox:ClearAllPoints()
            WhoFrameEditBox:SetPoint("BOTTOMLEFT", pBg, "BOTTOMLEFT", 8, 30)
            WhoFrameEditBox:SetPoint("BOTTOMRIGHT", pBg, "BOTTOMRIGHT", -8, 30)
        end
        if WhoFrameTotals and WhoFrameEditBox then
            WhoFrameTotals:ClearAllPoints()
            WhoFrameTotals:SetPoint("BOTTOM", WhoFrameEditBox, "TOP", 0, 5)
            AkameUI:SetFont(WhoFrameTotals, 10, "OUTLINE", false)
            WhoFrameTotals:SetTextColor(0.95, 0.84, 0.35)
        end
        if FriendsFrameStatusDropDown then
            SK:SkinDropDown(FriendsFrameStatusDropDown)
            FriendsFrameStatusDropDown:ClearAllPoints()
            FriendsFrameStatusDropDown:SetPoint("TOPLEFT", pBg, "TOPLEFT", 2, -8)
        end
        if WhoFrameDropDown then
            SK:SkinDropDown(WhoFrameDropDown)
            WhoFrameDropDown:SetPoint("TOPLEFT", WhoFrameColumnHeader2 or WhoFrame, "TOPLEFT", -14, 1)
        end
        for i = 1, 5 do
            local ft = _G["FriendsFrameTab" .. i]
            if ft then
                SK:SkinBottomTab(ft)
                if ft._akameFS then AkameUI:SetFont(ft._akameFS, 9.5, "OUTLINE", true) end
                if i == 1 then
                    ft:ClearAllPoints()
                    ft:SetPoint("TOPLEFT", pBg, "BOTTOMLEFT", -4, 2)
                else
                    ft:ClearAllPoints()
                    ft:SetPoint("LEFT", _G["FriendsFrameTab" .. (i - 1)], "RIGHT", -15, 0)
                end
            end
        end
        for i = 1, 3 do
            if _G["FriendsTabHeaderTab" .. i] then SK:SkinBottomTab(_G["FriendsTabHeaderTab" .. i]) end
        end
    end

    -- MerchantFrame (Vendedores y Reparar)
    if MerchantFrame and not skinned.MerchantFrame then
        skinned.MerchantFrame = true
        SK:HideNamedObject("MerchantFramePortrait")
        SK:StripFrameTextures(MerchantFrame)
        local pBg = SK:CreatePanelBackdrop(MerchantFrame, 10, -12, -31, 58)
        SK:SkinCloseButton(MerchantFrameCloseButton, pBg, -4, -4)
        SK:SkinArrowButton(MerchantPrevPageButton, "<")
        SK:SkinArrowButton(MerchantNextPageButton, ">")
        for i = 1, 12 do
            local item = _G["MerchantItem" .. i]
            local btn = _G["MerchantItem" .. i .. "ItemButton"]
            if item then
                SK:HideNamedObject("MerchantItem" .. i .. "SlotTexture")
                SK:HideNamedObject("MerchantItem" .. i .. "NameFrame")
                AkameUI:CreateBackdrop(item, { 0.062, 0.066, 0.094, 0.90 }, AkameUI.Colors.border, 1)
            end
            if btn then
                if btn.SetNormalTexture then btn:SetNormalTexture("") end
                local ic = _G["MerchantItem" .. i .. "ItemButtonIconTexture"]
                if ic then AkameUI:SkinIcon(ic) end
                AkameUI:CreateBackdrop(btn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
            end
        end
        for i = 1, 2 do
            if _G["MerchantFrameTab" .. i] then SK:SkinBottomTab(_G["MerchantFrameTab" .. i]) end
        end
    end

    -- MailFrame (Buzón: Bandeja de Entrada y Enviar Correo)
    if MailFrame and not skinned.MailFrame then
        skinned.MailFrame = true
        SK:HideNamedObject("MailFramePortrait")
        SK:StripFrameTextures(MailFrame)
        local pBg = SK:CreatePanelBackdrop(MailFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(InboxCloseButton, pBg, -4, -4)
        if InboxFrame then SK:StripFrameTextures(InboxFrame) end
        if SendMailFrame then
            SK:StripFrameTextures(SendMailFrame)
            SK:SkinEditBox(SendMailNameEditBox)
            SK:SkinEditBox(SendMailSubjectEditBox)
            SK:SkinButton(SendMailMailButton)
            SK:SkinButton(SendMailCancelButton)
        end
        if OpenMailFrame then
            SK:HideNamedObject("OpenMailFrameIcon")
            SK:StripFrameTextures(OpenMailFrame)
            local oBg = SK:CreatePanelBackdrop(OpenMailFrame, 10, -12, -31, 74)
            SK:SkinCloseButton(OpenMailCloseButton, oBg, -4, -4)
            SK:CreateInnerCard(OpenMailFrame, oBg, 8, -56, -8, 38)
            for _, b in ipairs({ "OpenMailReplyButton", "OpenMailDeleteButton", "OpenMailCancelButton", "OpenMailReportSpamButton" }) do
                if _G[b] then SK:SkinButton(_G[b]) end
            end
            OpenMailFrame:HookScript("OnShow", function()
                if OpenMailBodyText then OpenMailBodyText:SetTextColor(0.92, 0.93, 0.96) end
            end)
        end
        for i = 1, 2 do
            if _G["MailFrameTab" .. i] then SK:SkinBottomTab(_G["MailFrameTab" .. i]) end
        end
    end

    -- DressUpFrame (Probador 3D)
    if DressUpFrame and not skinned.DressUpFrame then
        skinned.DressUpFrame = true
        SK:HideNamedObject("DressUpFramePortrait")
        SK:StripFrameTextures(DressUpFrame)
        local pBg = SK:CreatePanelBackdrop(DressUpFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(DressUpFrameCloseButton, pBg, -4, -4)
        SK:SkinButton(DressUpFrameResetButton)
        SK:SkinButton(DressUpFrameCancelButton)
        SK:SkinArrowButton(DressUpModelRotateLeftButton, "<")
        SK:SkinArrowButton(DressUpModelRotateRightButton, ">")
    end

    -- LFDParentFrame / LFDQueueFrame (Buscador de Mazmorras WotLK 3.3.5a)
    -- En 3.3.5a LFDParentFrame tiene dimensiones compactas (~341x428), NO 384x512
    if (LFDParentFrame or LFDQueueFrame) and not skinned.LFDQueueFrame then
        skinned.LFDQueueFrame = true
        local host = LFDParentFrame or LFDQueueFrame
        SK:HideNamedObject("LFDParentFramePortrait")
        SK:HideNamedObject("LFDParentFrameBackground")
        SK:HideNamedObject("LFDQueueFrameBackground")
        SK:StripFrameTextures(host)
        if LFDQueueFrame then SK:StripFrameTextures(LFDQueueFrame) end
        local pBg = SK:CreatePanelBackdrop(host, 8, -12, -4, 4)
        local lfdClose = LFDParentFrameCloseButton or LFDQueueFrameCloseButton
        if not lfdClose then
            for _, ch in ipairs({ host:GetChildren() }) do
                local cn = ch and ch.GetName and ch:GetName() or ""
                if cn:find("CloseButton", 1, true) then lfdClose = ch; break end
            end
        end
        if lfdClose then SK:SkinCloseButton(lfdClose, pBg, -4, -4) end
        SK:SkinButton(LFDQueueFrameFindGroupButton)
        SK:SkinButton(LFDQueueFrameCancelButton)
        SK:SkinButton(LFDQueueFramePartyBackfillBackfillButton)
        SK:SkinButton(LFDQueueFramePartyBackfillNoBackfillButton)
        SK:SkinDropDown(LFDQueueFrameTypeDropDown)
        if LFDQueueFrameSpecificListScrollFrameScrollBar then SK:SkinScrollBar(LFDQueueFrameSpecificListScrollFrameScrollBar) end
        for _, rb in ipairs({ "LFDQueueFrameRoleButtonTank", "LFDQueueFrameRoleButtonHealer", "LFDQueueFrameRoleButtonDPS", "LFDQueueFrameRoleButtonLeader" }) do
            local f = _G[rb]
            if f and f.checkButton then SK:SkinCheckBox(f.checkButton) end
        end
        for i = 1, 2 do
            if _G["LFDParentFrameTab" .. i] then SK:SkinBottomTab(_G["LFDParentFrameTab" .. i]) end
        end
    end

    -- HelpFrame (Ayuda Básica + Integración "Reportar problema" -> AkameBugReport Discord)
    if HelpFrame and not skinned.HelpFrame then
        skinned.HelpFrame = true
        SK:StripFrameTextures(HelpFrame)
        if KnowledgeBaseFrame then SK:StripFrameTextures(KnowledgeBaseFrame) end
        if KnowledgeBaseFrameHeader then SK:StripFrameTextures(KnowledgeBaseFrameHeader) end
        -- Ocultar barras divisoras metálicas y títulos duplicados en HelpFrame/KnowledgeBaseFrame
        for _, div in ipairs({
            "HelpFrameHeader", "KnowledgeBaseFrameDivider1", "KnowledgeBaseFrameDivider2",
            "KnowledgeBaseFrameDivider3", "KnowledgeBaseFrameTopDivider", "KnowledgeBaseFrameBottomDivider",
            "KnowledgeBaseFrameDivider", "KnowledgeBaseFrameDividerLeft", "KnowledgeBaseFrameDividerRight",
        }) do
            SK:HideNamedObject(div)
        end
        -- Evitar textos de título solapados ("Atención al cliente" + "Ayuda básica")
        if HelpFrameHeader and HelpFrameHeader.Hide then HelpFrameHeader:Hide() end
        for _, reg in ipairs({ HelpFrame:GetRegions() }) do
            if reg and reg:GetObjectType() == "FontString" then
                local txt = tostring(reg:GetText() or "")
                if txt:find("Atenci", 1, true) or txt:find("Customer", 1, true) then
                    reg:SetText("")
                    reg:Hide()
                end
            end
        end

        local pBg = SK:CreatePanelBackdrop(HelpFrame, 6, -6, -6, 6)
        SK:SkinCloseButton(HelpFrameCloseButton, pBg, -4, -4)
        for _, host in ipairs({ HelpFrame, KnowledgeBaseFrame, KnowledgeBaseFrameHeader }) do
            if host then
                for _, reg in ipairs({ host:GetRegions() }) do
                    if reg and reg:GetObjectType() == "FontString" then
                        local txt = tostring(reg:GetText() or "")
                        if txt ~= "" and (txt:find("Ayuda", 1, true) or txt:find("Help", 1, true) or txt:find("Knowledge", 1, true)) then
                            reg:ClearAllPoints()
                            reg:SetPoint("TOP", pBg, "TOP", 0, -10)
                            AkameUI:SetFont(reg, 12, "OUTLINE", true)
                            reg:SetTextColor(1.0, 0.84, 0.25)
                        end
                    end
                end
            end
        end

        -- Estilizar TODOS los botones hijos de HelpFrame y KnowledgeBaseFrame (incl. "Abrir registro de chat con MJ")
        for _, container in ipairs({ HelpFrame, KnowledgeBaseFrame }) do
            if container then
                for _, ch in ipairs({ container:GetChildren() }) do
                    if ch and ch:GetObjectType() == "Button" and ch ~= HelpFrameCloseButton then
                        local cn = ch:GetName() or ""
                        if not cn:find("CloseButton", 1, true) and not cn:find("DropDown", 1, true) and not cn:find("Next", 1, true) and not cn:find("Prev", 1, true) then
                            SK:SkinButton(ch)
                        end
                    end
                end
                for _, reg in ipairs({ container:GetRegions() }) do
                    if reg and reg:GetObjectType() == "Texture" then
                        reg:SetTexture(nil)
                        reg:SetAlpha(0)
                    end
                end
            end
        end
        if KnowledgeBaseFrameEditBox then SK:SkinEditBox(KnowledgeBaseFrameEditBox) end
        if KnowledgeBaseFrameCategoryDropDown then SK:SkinDropDown(KnowledgeBaseFrameCategoryDropDown) end
        if KnowledgeBaseFrameSubCategoryDropDown then SK:SkinDropDown(KnowledgeBaseFrameSubCategoryDropDown) end

        -- Integrar el botón "Reportar problema" directamente con nuestro addon AkameBugReport (Discord)
        local reportBtn = KnowledgeBaseFrameReportIssue or HelpFrameReportIssue
        if reportBtn then
            reportBtn:SetText("Reportar Bug (Akame)")
            reportBtn:SetScript("OnClick", function()
                if HideUIPanel then HideUIPanel(HelpFrame) else HelpFrame:Hide() end
                if _G.AkameBugReport_Toggle then
                    if not (_G.AkameBugReportFrame and _G.AkameBugReportFrame:IsShown()) then
                        _G.AkameBugReport_Toggle()
                    end
                elseif _G.AkameBugReportFrame then
                    _G.AkameBugReportFrame:Show()
                else
                    AkameUI:Print("Usa /bug para enviar un reporte de bug al Discord de Akame.")
                end
            end)
        end
    end

    -- WorldMapFrame (Mapa del Mundo - marco exterior y controles en Obsidiana/Carmesí)
    if WorldMapFrame and not skinned.WorldMapFrame then
        skinned.WorldMapFrame = true
        for _, reg in ipairs({ WorldMapFrame:GetRegions() }) do
            if reg and reg:GetObjectType() == "Texture" then
                local n = (reg:GetName() or ""):lower()
                local t = tostring(reg:GetTexture() or ""):lower()
                if not n:find("blackout", 1, true) and (not t:find("worldmap\\", 1, true) or n:find("border", 1, true) or t:find("ui%-worldmap", 1, true)) then
                    reg:SetTexture(nil)
                    reg:SetAlpha(0)
                end
            end
        end
        for _, mTex in ipairs({
            "WorldMapFrameMiniBorderLeft", "WorldMapFrameMiniBorderRight",
            "WorldMapFrameTexture1", "WorldMapFrameTexture2", "WorldMapFrameTexture3",
            "WorldMapFrameTexture4", "WorldMapFrameTexture5", "WorldMapFrameTexture6",
            "WorldMapFrameTexture7", "WorldMapFrameTexture8", "WorldMapFrameTexture9",
            "WorldMapFrameTexture10", "WorldMapFrameTexture11", "WorldMapFrameTexture12",
            "WorldMapFrameTexture13", "WorldMapFrameTexture14", "WorldMapFrameTexture15",
            "WorldMapFrameTexture16", "WorldMapFrameTexture17", "WorldMapFrameTexture18",
        }) do
            SK:HideNamedObject(mTex)
        end

        local wmBg = CreateFrame("Frame", nil, WorldMapFrame)
        wmBg:SetFrameLevel(math.max(0, (WorldMapDetailFrame and WorldMapDetailFrame:GetFrameLevel() or WorldMapFrame:GetFrameLevel()) - 1))
        AkameUI:CreateBackdrop(wmBg, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        local acc = AkameUI:CreateSolidTexture(wmBg, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.95)
        acc:SetPoint("TOPLEFT", 1, -1)
        acc:SetPoint("TOPRIGHT", -1, -1)
        acc:SetHeight(2)
        wmBg.topAccent = acc
        WorldMapFrame._akamePanelBg = wmBg

        local function LayoutWorldMapChrome()
            local isMini = (WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE)
            local hasQuestPane = (not isMini) and WorldMapQuestScrollFrame and WorldMapQuestScrollFrame:IsShown()
            wmBg:ClearAllPoints()
            if isMini then
                wmBg:SetPoint("TOPLEFT", WorldMapDetailFrame or WorldMapFrame, "TOPLEFT", -6, 30)
                wmBg:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame or WorldMapFrame, "BOTTOMRIGHT", 6, -30)
            elseif hasQuestPane and WorldMapPositioningGuide then
                wmBg:SetPoint("TOPLEFT", WorldMapPositioningGuide, "TOPLEFT", 0, 0)
                wmBg:SetPoint("BOTTOMRIGHT", WorldMapPositioningGuide, "BOTTOMRIGHT", 0, 0)
            else
                wmBg:SetPoint("TOPLEFT", WorldMapDetailFrame or WorldMapFrame, "TOPLEFT", -6, 66)
                wmBg:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame or WorldMapFrame, "BOTTOMRIGHT", 6, -28)
            end
            if WorldMapFrameCloseButton then
                WorldMapFrameCloseButton:ClearAllPoints()
                WorldMapFrameCloseButton:SetPoint("TOPRIGHT", wmBg, "TOPRIGHT", -4, -4)
            end
            if WorldMapFrameSizeDownButton and WorldMapFrameCloseButton then
                WorldMapFrameSizeDownButton:ClearAllPoints()
                WorldMapFrameSizeDownButton:SetPoint("RIGHT", WorldMapFrameCloseButton, "LEFT", -4, 0)
            end
            if WorldMapFrameSizeUpButton and WorldMapFrameCloseButton then
                WorldMapFrameSizeUpButton:ClearAllPoints()
                WorldMapFrameSizeUpButton:SetPoint("RIGHT", WorldMapFrameCloseButton, "LEFT", -4, 0)
            end
        end

        SK:SkinCloseButton(WorldMapFrameCloseButton, wmBg, -4, -4)
        if WorldMapFrameSizeDownButton then SK:SkinArrowButton(WorldMapFrameSizeDownButton, "-") end
        if WorldMapFrameSizeUpButton then SK:SkinArrowButton(WorldMapFrameSizeUpButton, "+") end
        if WorldMapZoomOutButton then SK:SkinButton(WorldMapZoomOutButton) end
        if WorldMapContinentDropDown then SK:SkinDropDown(WorldMapContinentDropDown) end
        if WorldMapZoneDropDown then SK:SkinDropDown(WorldMapZoneDropDown) end
        if WorldMapZoneMinimapDropDown then SK:SkinDropDown(WorldMapZoneMinimapDropDown) end
        if WorldMapTrackQuest then SK:SkinCheckBox(WorldMapTrackQuest) end
        if WorldMapQuestShowObjectives then SK:SkinCheckBox(WorldMapQuestShowObjectives) end
        for _, sbName in ipairs({ "WorldMapQuestScrollFrameScrollBar", "WorldMapQuestDetailScrollFrameScrollBar", "WorldMapQuestRewardScrollFrameScrollBar" }) do
            if _G[sbName] then SK:SkinScrollBar(_G[sbName]) end
        end
        if WorldMapFrameTitle then
            AkameUI:SetFont(WorldMapFrameTitle, 12, "OUTLINE", true)
            WorldMapFrameTitle:SetTextColor(0.98, 0.98, 1.0)
        end

        LayoutWorldMapChrome()
        WorldMapFrame:HookScript("OnShow", LayoutWorldMapChrome)
        if WorldMap_ToggleSizeDown then hooksecurefunc("WorldMap_ToggleSizeDown", LayoutWorldMapChrome) end
        if WorldMap_ToggleSizeUp then hooksecurefunc("WorldMap_ToggleSizeUp", LayoutWorldMapChrome) end
        if WorldMapFrame_AdjustMapAndQuestList then hooksecurefunc("WorldMapFrame_AdjustMapAndQuestList", LayoutWorldMapChrome) end

        -- Mapa del Mundo movible + Zoom REAL interno 1x-3x (AkameUI v3.2.16)
        local function IsWorldMapMini()
            return (WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE)
        end

        local function GetWorldMapDB()
            if not AkameUI.db then return nil end
            if type(AkameUI.db.worldmap) ~= "table" then
                AkameUI.db.worldmap = { pos = nil }
            end
            return AkameUI.db.worldmap
        end

        local wmZoom = 1.0
        local wmPanX, wmPanY = 0, 0
        local wmBaseScale = nil
        local wmOrigParent = nil
        local wmOrigPoint = nil
        local wmSavedChildren = {}
        local wmSavedFooter = {}
        local wmScroll = CreateFrame("ScrollFrame", "AkameUI_WmZoomScroll", WorldMapFrame)
        wmScroll:EnableMouse(true)
        wmScroll:EnableMouseWheel(true)
        wmScroll:Hide()

        -- Overlay de paneo interno: intercepta clic/arrastre sobre el mapa cuando zoom > 1x
        -- para que NUNCA mueva la camara 3D del juego.
        local wmPanOverlay = CreateFrame("Frame", "AkameUI_WmPanOverlay", wmScroll)
        wmPanOverlay:SetAllPoints(wmScroll)
        wmPanOverlay:EnableMouse(true)
        wmPanOverlay:EnableMouseWheel(true)
        wmPanOverlay:RegisterForDrag("LeftButton", "RightButton")
        wmPanOverlay:Hide()

        -- Etiqueta compacta en la barra superior (solo visible cuando zoom > 1x)
        local wmZoomBadge = wmBg:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(wmZoomBadge, 10, "OUTLINE", true)
        wmZoomBadge:SetPoint("TOPRIGHT", wmBg, "TOPRIGHT", -64, -7)
        wmZoomBadge:SetTextColor(0.95, 0.80, 0.40)
        wmZoomBadge:Hide()

        local function HideQuestBlobs()
            if WorldMapBlobFrame then
                pcall(function()
                    if WorldMapBlobFrame.DrawNone then WorldMapBlobFrame:DrawNone() end
                    WorldMapBlobFrame:Hide()
                end)
            end
        end

        -- Timer corto (0.03s) para recalculo C++ de WorldMapBlobFrame tras mover/volver a 1x
        local blobTimer = CreateFrame("Frame")
        blobTimer:Hide()
        local blobWait = 0
        local function DoRedrawQuestBlobs()
            if not WorldMapFrame or not WorldMapFrame:IsShown() then return end
            if wmZoom > 1.01 then
                HideQuestBlobs()
                return
            end
            pcall(function()
                local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
                if c and c >= 0 and SetMapZoom then
                    SetMapZoom(c, z or 0)
                end
                if WorldMapBlobFrame then
                    WorldMapBlobFrame:SetAlpha(1)
                    if WorldMapBlobFrame.Show then WorldMapBlobFrame:Show() end
                end
                if WorldMapFrame_UpdateQuests then WorldMapFrame_UpdateQuests() end
                if WorldMapFrame_DisplayQuests then WorldMapFrame_DisplayQuests() end
            end)
        end
        blobTimer:SetScript("OnUpdate", function(self, elapsed)
            blobWait = blobWait - elapsed
            if blobWait <= 0 then
                self:Hide()
                DoRedrawQuestBlobs()
            end
        end)
        local function ScheduleBlobRedraw(delay)
            if wmZoom > 1.01 then
                HideQuestBlobs()
                return
            end
            blobWait = delay or 0.03
            blobTimer:Show()
        end

        local function AnchorMiniFooter()
            if WorldMapTrackQuest then
                WorldMapTrackQuest:ClearAllPoints()
                WorldMapTrackQuest:SetPoint("BOTTOMLEFT", wmBg, "BOTTOMLEFT", 8, 4)
            end
            if WorldMapQuestShowObjectives then
                WorldMapQuestShowObjectives:ClearAllPoints()
                WorldMapQuestShowObjectives:SetPoint("BOTTOMRIGHT", wmBg, "BOTTOMRIGHT", -232, 4)
            end
        end

        local function ClampAndApplyZoom()
            if not WorldMapDetailFrame or not wmScroll:IsShown() or not wmBaseScale then return end
            local dw = WorldMapDetailFrame:GetWidth() or 1002
            local dh = WorldMapDetailFrame:GetHeight() or 668
            local vw = wmScroll:GetWidth() or (dw * wmBaseScale)
            local vh = wmScroll:GetHeight() or (dh * wmBaseScale)

            local effScale = wmBaseScale * wmZoom
            WorldMapDetailFrame:SetScale(effScale)

            -- Rango maximo de desplazamiento dentro del ScrollFrame
            local maxScrollX = math.max(0, (dw * effScale - vw) / effScale)
            local maxScrollY = math.max(0, (dh * effScale - vh) / effScale)
            if wmPanX < 0 then wmPanX = 0 elseif wmPanX > maxScrollX then wmPanX = maxScrollX end
            if wmPanY < 0 then wmPanY = 0 elseif wmPanY > maxScrollY then wmPanY = maxScrollY end

            pcall(function()
                wmScroll:SetHorizontalScroll(wmPanX)
                wmScroll:SetVerticalScroll(wmPanY)
            end)

            -- Re-anclar wmBg y los checkboxes del pie al viewport fijo (NO al mapa agrandado!)
            wmBg:ClearAllPoints()
            wmBg:SetPoint("TOPLEFT", wmScroll, "TOPLEFT", -6, 30)
            wmBg:SetPoint("BOTTOMRIGHT", wmScroll, "BOTTOMRIGHT", 6, -30)
            AnchorMiniFooter()

            if wmZoom > 1.01 then
                HideQuestBlobs()
                wmZoomBadge:SetText(string.format("%.2fx", wmZoom))
                wmZoomBadge:Show()
                wmPanOverlay:SetFrameLevel((wmScroll:GetFrameLevel() or 2) + 30)
                wmPanOverlay:Show()
            else
                wmZoomBadge:Hide()
                wmPanOverlay:Hide()
            end
        end

        local wmAttached = false
        local function AttachMiniZoom()
            if wmAttached or not IsWorldMapMini() or not WorldMapDetailFrame or InCombatLockdown() then return end
            pcall(function()
                wmOrigParent = WorldMapDetailFrame:GetParent()
                wmBaseScale = WorldMapDetailFrame:GetScale() or 0.62
                local p, rel, rp, x, y = WorldMapDetailFrame:GetPoint(1)
                wmOrigPoint = { p, rel, rp, x, y }

                local dw = WorldMapDetailFrame:GetWidth() or 1002
                local dh = WorldMapDetailFrame:GetHeight() or 668
                local vw = dw * wmBaseScale
                local vh = dh * wmBaseScale

                wmScroll:ClearAllPoints()
                wmScroll:SetPoint(p or "TOPLEFT", rel or WorldMapFrame, rp or "TOPLEFT", (x or 0) * wmBaseScale, (y or 0) * wmBaseScale)
                wmScroll:SetSize(vw, vh)
                wmScroll:SetFrameLevel(math.max(1, (WorldMapDetailFrame:GetFrameLevel() or 2) - 1))
                wmScroll:Show()

                WorldMapDetailFrame:SetParent(wmScroll)
                wmScroll:SetScrollChild(WorldMapDetailFrame)
                WorldMapDetailFrame:ClearAllPoints()
                WorldMapDetailFrame:SetPoint("TOPLEFT", wmScroll, "TOPLEFT", 0, 0)

                -- Meter pines, boton y flecha de jugador dentro de WorldMapDetailFrame
                -- para que se escalen y recorten 1:1 dentro del ScrollFrame
                wmSavedChildren = {}
                for _, child in ipairs({ WorldMapButton, WorldMapPOIFrame, WorldMapPlayer, WorldMapPing }) do
                    if child and child.GetParent and child:GetParent() ~= WorldMapDetailFrame then
                        local cp, crel, crp, cx, cy = child:GetPoint(1)
                        table.insert(wmSavedChildren, {
                            frame = child,
                            parent = child:GetParent(),
                            point = { cp, crel, crp, cx, cy },
                        })
                        child:SetParent(WorldMapDetailFrame)
                        if child == WorldMapButton or child == WorldMapPOIFrame then
                            child:ClearAllPoints()
                            child:SetAllPoints(WorldMapDetailFrame)
                        end
                    end
                end

                -- Guardar posicion original de los checkboxes del pie antes de anclarlos a wmBg
                wmSavedFooter = {}
                for _, cb in ipairs({ WorldMapTrackQuest, WorldMapQuestShowObjectives }) do
                    if cb and cb.GetPoint then
                        local fp, frel, frp, fx, fy = cb:GetPoint(1)
                        table.insert(wmSavedFooter, {
                            frame = cb,
                            point = { fp, frel, frp, fx, fy },
                        })
                    end
                end

                wmAttached = true
                wmZoom = 1.0
                wmPanX, wmPanY = 0, 0
                ClampAndApplyZoom()
            end)
        end

        local function DetachMiniZoom()
            if not wmAttached or not WorldMapDetailFrame or InCombatLockdown() then return end
            pcall(function()
                wmZoom = 1.0
                wmPanX, wmPanY = 0, 0
                wmZoomBadge:Hide()
                wmPanOverlay:Hide()

                for _, rec in ipairs(wmSavedChildren) do
                    if rec.frame and rec.parent then
                        rec.frame:SetParent(rec.parent)
                        if rec.point and rec.point[1] then
                            rec.frame:ClearAllPoints()
                            rec.frame:SetPoint(rec.point[1], rec.point[2], rec.point[3], rec.point[4] or 0, rec.point[5] or 0)
                        end
                    end
                end
                wmSavedChildren = {}

                for _, rec in ipairs(wmSavedFooter) do
                    if rec.frame and rec.point and rec.point[1] then
                        rec.frame:ClearAllPoints()
                        rec.frame:SetPoint(rec.point[1], rec.point[2], rec.point[3], rec.point[4] or 0, rec.point[5] or 0)
                    end
                end
                wmSavedFooter = {}

                wmScroll:SetScrollChild(nil)
                wmScroll:Hide()
                WorldMapDetailFrame:SetParent(wmOrigParent or WorldMapFrame)
                if wmBaseScale then WorldMapDetailFrame:SetScale(wmBaseScale) end
                if wmOrigPoint and wmOrigPoint[1] then
                    WorldMapDetailFrame:ClearAllPoints()
                    WorldMapDetailFrame:SetPoint(wmOrigPoint[1], wmOrigPoint[2], wmOrigPoint[3], wmOrigPoint[4] or 0, wmOrigPoint[5] or 0)
                end
                wmAttached = false
            end)
        end

        local function ApplyMiniMapSaved()
            if not IsWorldMapMini() or InCombatLockdown() then return end
            local mdb = GetWorldMapDB()
            pcall(function()
                WorldMapFrame:SetScale(1.0)
                WorldMapFrame:SetMovable(true)
                WorldMapFrame:SetClampedToScreen(true)
                if mdb and mdb.pos and type(mdb.pos) == "table" and mdb.pos.point then
                    WorldMapFrame:ClearAllPoints()
                    WorldMapFrame:SetPoint(
                        mdb.pos.point,
                        UIParent,
                        mdb.pos.relPoint or mdb.pos.point,
                        tonumber(mdb.pos.x) or 0,
                        tonumber(mdb.pos.y) or 0
                    )
                end
            end)
            AttachMiniZoom()
            ScheduleBlobRedraw(0.05)
        end

        -- Barra superior para mover la ventana
        local wmDragBar = CreateFrame("Frame", "AkameUI_WmDragBar", WorldMapFrame)
        wmDragBar:SetHeight(24)
        wmDragBar:EnableMouse(true)
        wmDragBar:RegisterForDrag("LeftButton")
        wmDragBar:Hide()

        wmDragBar:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("|cff" .. AkameUI.Colors.accentHex .. "Mapa AkameUI|r")
            GameTooltip:AddLine("Arrastra aqui para mover la ventana.", 0.88, 0.88, 0.92)
            GameTooltip:AddLine("Rueda sobre el mapa: Zoom real 1x - 3x.", 0.88, 0.88, 0.92)
            GameTooltip:AddLine("Con zoom > 1x: arrastrar el mapa mueve la vista.", 0.88, 0.88, 0.92)
            GameTooltip:AddLine("Comando /mapreset: centrar y volver a 1x.", 0.95, 0.82, 0.45)
            GameTooltip:Show()
        end)
        wmDragBar:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local function SyncWmDragBar()
            if IsWorldMapMini() then
                wmDragBar:ClearAllPoints()
                wmDragBar:SetPoint("TOPLEFT", wmBg, "TOPLEFT", 4, -2)
                wmDragBar:SetPoint("TOPRIGHT", wmBg, "TOPRIGHT", -56, -2)
                wmDragBar:SetFrameLevel(math.max(1, (WorldMapFrame:GetFrameLevel() or 1) + 40))
                wmDragBar:Show()
            else
                wmDragBar:Hide()
            end
        end

        wmDragBar:SetScript("OnDragStart", function()
            if not IsWorldMapMini() or InCombatLockdown() then return end
            HideQuestBlobs()
            pcall(function()
                WorldMapFrame:SetMovable(true)
                WorldMapFrame:SetClampedToScreen(true)
                WorldMapFrame:StartMoving()
            end)
        end)

        wmDragBar:SetScript("OnDragStop", function()
            pcall(function()
                WorldMapFrame:StopMovingOrSizing()
                WorldMapFrame:SetUserPlaced(true)
                local mdb = GetWorldMapDB()
                if mdb then
                    local point, _, relPoint, x, y = WorldMapFrame:GetPoint(1)
                    if point then
                        mdb.pos = {
                            point = point,
                            relPoint = relPoint or point,
                            x = math.floor((x or 0) + 0.5),
                            y = math.floor((y or 0) + 0.5),
                        }
                    end
                end
            end)
            ScheduleBlobRedraw(0.03)
        end)

        -- Paneo interno via wmPanOverlay (captura 100% del mouse cuando zoom > 1x; cero movimiento de camara)
        local panning = false
        local panStartX, panStartY, panOriginX, panOriginY = 0, 0, 0, 0
        local panFrame = CreateFrame("Frame")
        panFrame:Hide()
        panFrame:SetScript("OnUpdate", function()
            if not panning or not wmAttached or not wmBaseScale then
                panFrame:Hide()
                return
            end
            local cx, cy = GetCursorPosition()
            local uiScale = wmScroll:GetEffectiveScale() or 1
            local effScale = wmBaseScale * wmZoom
            local dx = (cx - panStartX) / uiScale
            local dy = (cy - panStartY) / uiScale
            wmPanX = panOriginX - (dx / effScale)
            wmPanY = panOriginY + (dy / effScale)
            ClampAndApplyZoom()
        end)

        wmPanOverlay:SetScript("OnMouseDown", function()
            if not wmAttached or wmZoom <= 1.01 then return end
            panning = true
            panStartX, panStartY = GetCursorPosition()
            panOriginX, panOriginY = wmPanX, wmPanY
            panFrame:Show()
        end)
        wmPanOverlay:SetScript("OnMouseUp", function()
            panning = false
            panFrame:Hide()
        end)
        wmPanOverlay:SetScript("OnDragStop", function()
            panning = false
            panFrame:Hide()
        end)

        -- Zoom REAL 1x - 3x con rueda hacia el cursor (sin cambiar el tamano de la tarjeta!)
        local function OnWmWheel(_, delta)
            if not IsWorldMapMini() or InCombatLockdown() then return end
            if not wmAttached then AttachMiniZoom() end
            if not wmAttached or not wmBaseScale then return end

            local oldZoom = wmZoom
            local nxt = oldZoom + (delta > 0 and 0.25 or -0.25)
            if nxt < 1.0 then nxt = 1.0 elseif nxt > 3.0 then nxt = 3.0 end
            if nxt == oldZoom then return end

            -- Mantener el punto bajo el cursor fijo al hacer zoom
            local cx, cy = GetCursorPosition()
            local sc = wmScroll:GetEffectiveScale() or 1
            local left, top = wmScroll:GetLeft() or 0, wmScroll:GetTop() or 0
            local vw, vh = wmScroll:GetWidth() or 600, wmScroll:GetHeight() or 400
            local fx = math.max(0, math.min(1, ((cx / sc) - left) / vw))
            local fy = math.max(0, math.min(1, (top - (cy / sc)) / vh))

            local oldEff = wmBaseScale * oldZoom
            local worldX = wmPanX + (fx * vw) / oldEff
            local worldY = wmPanY + (fy * vh) / oldEff

            wmZoom = nxt
            local newEff = wmBaseScale * wmZoom
            if wmZoom <= 1.01 then
                wmZoom = 1.0
                wmPanX, wmPanY = 0, 0
                ClampAndApplyZoom()
                ScheduleBlobRedraw(0.03)
            else
                wmPanX = worldX - (fx * vw) / newEff
                wmPanY = worldY - (fy * vh) / newEff
                ClampAndApplyZoom()
            end
        end

        wmPanOverlay:SetScript("OnMouseWheel", OnWmWheel)
        for _, t in ipairs({ WorldMapFrame, WorldMapDetailFrame, WorldMapButton, wmScroll, wmDragBar }) do
            if t and t.EnableMouseWheel then
                t:EnableMouseWheel(true)
                t:HookScript("OnMouseWheel", OnWmWheel)
            end
        end

        SLASH_AKAMEMAPRESET1 = "/mapreset"
        SlashCmdList["AKAMEMAPRESET"] = function()
            local mdb = GetWorldMapDB()
            if mdb then mdb.pos = nil end
            wmZoom = 1.0
            wmPanX, wmPanY = 0, 0
            if IsWorldMapMini() and not InCombatLockdown() then
                pcall(function()
                    WorldMapFrame:SetScale(1.0)
                    WorldMapFrame:ClearAllPoints()
                    WorldMapFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
                end)
                ClampAndApplyZoom()
                ScheduleBlobRedraw(0.04)
            end
            AkameUI:Print("Mapa del Mundo centrado y zoom 1x restaurado.")
        end

        SyncWmDragBar()
        WorldMapFrame:HookScript("OnShow", function()
            SyncWmDragBar()
            if IsWorldMapMini() then
                ApplyMiniMapSaved()
            else
                DetachMiniZoom()
            end
        end)
        WorldMapFrame:HookScript("OnHide", function()
            panning = false
            panFrame:Hide()
        end)
        if WorldMap_ToggleSizeDown then
            hooksecurefunc("WorldMap_ToggleSizeDown", function()
                SyncWmDragBar()
                ApplyMiniMapSaved()
            end)
        end
        if WorldMap_ToggleSizeUp then
            hooksecurefunc("WorldMap_ToggleSizeUp", function()
                DetachMiniZoom()
                SyncWmDragBar()
                LayoutWorldMapChrome()
                ScheduleBlobRedraw(0.05)
            end)
        end
    end

    -- PVPParentFrame / PVPFrame
    if PVPParentFrame and not skinned.PVPParentFrame then
        skinned.PVPParentFrame = true
        SK:HideNamedObject("PVPFramePortrait")
        SK:StripFrameTextures(PVPParentFrame)
        if PVPFrame then SK:StripFrameTextures(PVPFrame) end
        if BattlegroundFrame then SK:StripFrameTextures(BattlegroundFrame) end
        local pBg = SK:CreatePanelBackdrop(PVPParentFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(PVPParentFrameCloseButton, pBg, -4, -4)
        SK:SkinButton(BattlegroundFrameJoinButton)
        SK:SkinButton(BattlegroundFrameGroupJoinButton)
        SK:SkinButton(BattlegroundFrameCancelButton)
        for i = 1, 2 do
            if _G["PVPParentFrameTab" .. i] then SK:SkinBottomTab(_G["PVPParentFrameTab" .. i]) end
        end
    end

    -- Menú ESC, Popups, Dropdowns y Diálogo de Mazmorra Lista
    if GameMenuFrame and not skinned.GameMenuFrame then
        skinned.GameMenuFrame = true
        SK:StripFrameTextures(GameMenuFrame)
        SK:HideNamedObject("GameMenuFrameHeader")
        AkameUI:CreateBackdrop(GameMenuFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        for _, child in ipairs({ GameMenuFrame:GetChildren() }) do
            if child and child:GetObjectType() == "Button" then
                SK:SkinButton(child)
            end
        end
    end

    for i = 1, 4 do
        local sp = _G["StaticPopup" .. i]
        if sp and not sp._akamePopupSkinned then
            sp._akamePopupSkinned = true
            AkameUI:CreateBackdrop(sp, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
            for b = 1, 3 do
                SK:SkinButton(_G["StaticPopup" .. i .. "Button" .. b])
            end
            SK:SkinEditBox(_G["StaticPopup" .. i .. "EditBox"])
            SK:SkinCloseButton(_G["StaticPopup" .. i .. "CloseButton"])
        end
    end

    for i = 1, 2 do
        local dd = _G["DropDownList" .. i .. "MenuBackdrop"]
        local ddb = _G["DropDownList" .. i .. "Backdrop"]
        if dd and not dd._akameSkinned then
            dd._akameSkinned = true
            AkameUI:CreateBackdrop(dd, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        end
        if ddb and not ddb._akameSkinned then
            ddb._akameSkinned = true
            AkameUI:CreateBackdrop(ddb, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        end
    end

    if LFDDungeonReadyDialog and not skinned.LFDDungeonReadyDialog then
        skinned.LFDDungeonReadyDialog = true
        AkameUI:CreateBackdrop(LFDDungeonReadyDialog, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        SK:SkinButton(LFDDungeonReadyDialogEnterDungeonButton)
        SK:SkinButton(LFDDungeonReadyDialogLeaveQueueButton)
    end

    -- LootFrame (Botín)
    if LootFrame and not skinned.LootFrame then
        skinned.LootFrame = true
        SK:HideNamedObject("LootFramePortraitOverlay")
        SK:StripFrameTextures(LootFrame)
        local pBg = SK:CreatePanelBackdrop(LootFrame, 12, -12, -62, 14)
        SK:SkinCloseButton(LootCloseButton, pBg, -4, -4)
        SK:SkinArrowButton(LootFrameUpButton, "<")
        SK:SkinArrowButton(LootFrameDownButton, ">")
        for i = 1, LOOTFRAME_NUMBUTTONS or 4 do
            local lb = _G["LootButton" .. i]
            if lb then
                SK:HideNamedObject("LootButton" .. i .. "NameFrame")
                local ic = _G["LootButton" .. i .. "IconTexture"]
                if ic then AkameUI:SkinIcon(ic) end
                AkameUI:CreateBackdrop(lb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
            end
        end
    end

    -- TradeFrame (Comercio entre jugadores)
    if TradeFrame and not skinned.TradeFrame then
        skinned.TradeFrame = true
        SK:HideNamedObject("TradeFramePlayerPortrait")
        SK:HideNamedObject("TradeFrameRecipientPortrait")
        SK:StripFrameTextures(TradeFrame)
        local pBg = SK:CreatePanelBackdrop(TradeFrame, 10, -12, -31, 66)
        SK:SkinCloseButton(TradeFrameCloseButton, pBg, -4, -4)
        SK:SkinButton(TradeFrameTradeButton)
        SK:SkinButton(TradeFrameCancelButton)
        SK:SkinEditBox(TradePlayerInputMoneyFrameGold)
        SK:SkinEditBox(TradePlayerInputMoneyFrameSilver)
        SK:SkinEditBox(TradePlayerInputMoneyFrameCopper)
        for i = 1, 7 do
            for _, pfx in ipairs({ "TradePlayerItem", "TradeRecipientItem" }) do
                local btn = _G[pfx .. i .. "ItemButton"]
                SK:HideNamedObject(pfx .. i .. "SlotTexture")
                SK:HideNamedObject(pfx .. i .. "NameFrame")
                if btn then
                    if btn.SetNormalTexture then btn:SetNormalTexture("") end
                    local ic = _G[pfx .. i .. "ItemButtonIconTexture"]
                    if ic then AkameUI:SkinIcon(ic) end
                    AkameUI:CreateBackdrop(btn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
                end
            end
        end
    end

    -- TaxiFrame (Maestro de Vuelo)
    if TaxiFrame and not skinned.TaxiFrame then
        skinned.TaxiFrame = true
        SK:HideNamedObject("TaxiPortrait")
        SK:StripFrameTextures(TaxiFrame)
        local pBg = SK:CreatePanelBackdrop(TaxiFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(TaxiCloseButton, pBg, -4, -4)
    end

    -- BankFrame (Banco Personal)
    if BankFrame and not skinned.BankFrame then
        skinned.BankFrame = true
        SK:HideNamedObject("BankPortraitTexture")
        SK:StripFrameTextures(BankFrame)
        local pBg = SK:CreatePanelBackdrop(BankFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(BankCloseButton, pBg, -4, -4)
        SK:SkinButton(BankFramePurchaseButton)
        for i = 1, 28 do
            local btn = _G["BankFrameItem" .. i]
            if btn then
                if btn.SetNormalTexture then btn:SetNormalTexture("") end
                local ic = _G["BankFrameItem" .. i .. "IconTexture"]
                if ic then AkameUI:SkinIcon(ic) end
                AkameUI:CreateBackdrop(btn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
            end
        end
        for i = 1, 7 do
            local bag = _G["BankFrameBag" .. i]
            if bag then
                if bag.SetNormalTexture then bag:SetNormalTexture("") end
                local ic = _G["BankFrameBag" .. i .. "IconTexture"]
                if ic then AkameUI:SkinIcon(ic) end
                AkameUI:CreateBackdrop(bag, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
            end
        end
    end

    -- ItemTextFrame (Libros, Cartas y Pergaminos legibles del mundo)
    if ItemTextFrame and not skinned.ItemTextFrame then
        skinned.ItemTextFrame = true
        SK:HideNamedObject("ItemTextFramePortrait")
        SK:StripFrameTextures(ItemTextFrame)
        local pBg = SK:CreatePanelBackdrop(ItemTextFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(ItemTextCloseButton, pBg, -4, -4)
        SK:CreateInnerCard(ItemTextFrame, pBg, 8, -52, -8, 36)
        SK:SkinArrowButton(ItemTextPrevPageButton, "<")
        SK:SkinArrowButton(ItemTextNextPageButton, ">")
        if ItemTextScrollFrameScrollBar then SK:SkinScrollBar(ItemTextScrollFrameScrollBar) end
        ItemTextFrame:HookScript("OnShow", function()
            if ItemTextPageText then ItemTextPageText:SetTextColor(0.92, 0.93, 0.96) end
            if ItemTextTitleText then ItemTextTitleText:SetTextColor(1.0, 0.84, 0.28) end
        end)
    end

    -- TabardFrame (Diseñador de Tabardos)
    if TabardFrame and not skinned.TabardFrame then
        skinned.TabardFrame = true
        SK:HideNamedObject("TabardFramePortrait")
        SK:StripFrameTextures(TabardFrame)
        local pBg = SK:CreatePanelBackdrop(TabardFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(TabardFrameCloseButton, pBg, -4, -4)
        SK:SkinButton(TabardFrameAcceptButton)
        SK:SkinButton(TabardFrameCancelButton)
        SK:SkinArrowButton(TabardCharacterModelRotateLeftButton, "<")
        SK:SkinArrowButton(TabardCharacterModelRotateRightButton, ">")
        for i = 1, 5 do
            SK:SkinArrowButton(_G["TabardFrameCustomization" .. i .. "LeftButton"], "<")
            SK:SkinArrowButton(_G["TabardFrameCustomization" .. i .. "RightButton"], ">")
        end
    end

    -- PetitionFrame (Estatutos de Hermandad / Arena)
    if PetitionFrame and not skinned.PetitionFrame then
        skinned.PetitionFrame = true
        SK:HideNamedObject("PetitionFramePortrait")
        SK:StripFrameTextures(PetitionFrame)
        local pBg = SK:CreatePanelBackdrop(PetitionFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(PetitionFrameCloseButton, pBg, -4, -4)
        SK:CreateInnerCard(PetitionFrame, pBg, 8, -52, -8, 36)
        SK:SkinButton(PetitionFrameSignButton)
        SK:SkinButton(PetitionFrameRequestButton)
        SK:SkinButton(PetitionFrameRenameButton)
        SK:SkinButton(PetitionFrameCancelButton)
    end

    -- PetStableFrame (Establo de Mascotas)
    if PetStableFrame and not skinned.PetStableFrame then
        skinned.PetStableFrame = true
        SK:HideNamedObject("PetStableFramePortrait")
        SK:StripFrameTextures(PetStableFrame)
        local pBg = SK:CreatePanelBackdrop(PetStableFrame, 10, -12, -31, 74)
        SK:SkinCloseButton(PetStableFrameCloseButton, pBg, -4, -4)
        SK:SkinButton(PetStablePurchaseButton)
        SK:SkinArrowButton(PetStableModelRotateLeftButton, "<")
        SK:SkinArrowButton(PetStableModelRotateRightButton, ">")
    end

    -- LFRParentFrame (Buscador de Bandas)
    if LFRParentFrame and not skinned.LFRParentFrame then
        skinned.LFRParentFrame = true
        SK:HideNamedObject("LFRParentFramePortrait")
        SK:StripFrameTextures(LFRParentFrame)
        if LFRQueueFrame then SK:StripFrameTextures(LFRQueueFrame) end
        if LFRBrowseFrame then SK:StripFrameTextures(LFRBrowseFrame) end
        local pBg = SK:CreatePanelBackdrop(LFRParentFrame, 8, -12, -4, 4)
        SK:SkinCloseButton(LFRParentFrameCloseButton, pBg, -4, -4)
        SK:SkinButton(LFRQueueFrameFindGroupButton)
        SK:SkinButton(LFRQueueFrameAcceptCommentButton)
        SK:SkinButton(LFRBrowseFrameSendMessageButton)
        SK:SkinButton(LFRBrowseFrameInviteButton)
        SK:SkinButton(LFRBrowseFrameRefreshButton)
        SK:SkinDropDown(LFRBrowseFrameRaidDropDown)
        for i = 1, 2 do
            if _G["LFRParentFrameTab" .. i] then SK:SkinBottomTab(_G["LFRParentFrameTab" .. i]) end
        end
    end

    -- ColorPickerFrame, StackSplitFrame e ItemRefTooltip
    if ColorPickerFrame and not skinned.ColorPickerFrame then
        skinned.ColorPickerFrame = true
        SK:StripFrameTextures(ColorPickerFrame)
        AkameUI:CreateBackdrop(ColorPickerFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        SK:SkinButton(ColorPickerOkayButton)
        SK:SkinButton(ColorPickerCancelButton)
    end
    if StackSplitFrame and not skinned.StackSplitFrame then
        skinned.StackSplitFrame = true
        SK:StripFrameTextures(StackSplitFrame)
        AkameUI:CreateBackdrop(StackSplitFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        SK:SkinButton(StackSplitOkayButton)
        SK:SkinButton(StackSplitCancelButton)
    end
    if ItemRefTooltip and not skinned.ItemRefTooltip then
        skinned.ItemRefTooltip = true
        AkameUI:CreateBackdrop(ItemRefTooltip, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        if ItemRefCloseButton then SK:SkinCloseButton(ItemRefCloseButton, ItemRefTooltip, -4, -4) end
    end

    -- Opciones del Juego (VideoOptionsFrame, InterfaceOptionsFrame, AudioOptionsFrame)
    for _, optName in ipairs({ "VideoOptionsFrame", "InterfaceOptionsFrame", "AudioOptionsFrame" }) do
        local opt = _G[optName]
        if opt and not skinned[optName] then
            skinned[optName] = true
            SK:HideNamedObject(optName .. "Header")
            SK:StripFrameTextures(opt)
            AkameUI:CreateBackdrop(opt, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
            for _, sfx in ipairs({ "Okay", "Cancel", "Defaults", "Apply" }) do
                if _G[optName .. sfx] then SK:SkinButton(_G[optName .. sfx]) end
            end
            for _, panelSfx in ipairs({ "CategoryFrame", "PanelContainer", "AddOns" }) do
                local sub = _G[optName .. panelSfx]
                if sub then
                    AkameUI:CreateBackdrop(sub, { 0.055, 0.058, 0.085, 0.92 }, AkameUI.Colors.border, 1)
                end
            end
        end
    end
end

-------------------------------------------------------------------------------
-- 6. MÓDULOS LOAD-ON-DEMAND (Talentos, Inspeccionar, Instructor, Profesiones)
-------------------------------------------------------------------------------
local function SkinTalentUI()
    if not PlayerTalentFrame or skinned.PlayerTalentFrame then return end
    skinned.PlayerTalentFrame = true

    SK:HideNamedObject("PlayerTalentFramePortrait")
    SK:StripFrameTextures(PlayerTalentFrame)
    local pBg = SK:CreatePanelBackdrop(PlayerTalentFrame, 10, -12, -31, 74)
    SK:SkinCloseButton(PlayerTalentFrameCloseButton, pBg, -4, -4)
    if PlayerTalentFramePointsBar then SK:StripFrameTextures(PlayerTalentFramePointsBar) end
    if PlayerTalentFramePreviewBar then SK:StripFrameTextures(PlayerTalentFramePreviewBar) end
    if PlayerTalentFrameScrollFrameScrollBar then SK:SkinScrollBar(PlayerTalentFrameScrollFrameScrollBar) end
    if PlayerTalentFrameActivateButton then SK:SkinButton(PlayerTalentFrameActivateButton) end

    for i = 1, MAX_NUM_TALENTS or 40 do
        local tb = _G["PlayerTalentFrameTalent" .. i]
        if tb then
            SK:HideNamedObject("PlayerTalentFrameTalent" .. i .. "Slot")
            SK:HideNamedObject("PlayerTalentFrameTalent" .. i .. "RankBorder")
            local ic = _G["PlayerTalentFrameTalent" .. i .. "IconTexture"]
            if ic then
                AkameUI:SkinIcon(ic)
                ic:ClearAllPoints()
                ic:SetPoint("TOPLEFT", tb, "TOPLEFT", 1, -1)
                ic:SetPoint("BOTTOMRIGHT", tb, "BOTTOMRIGHT", -1, 1)
                ic:SetAlpha(1)
            end
            -- Fondo 100% transparente + solo borde 1px para que NUNCA tape el icono del talento
            if not tb._akameBg then
                local bg = CreateFrame("Frame", nil, tb)
                bg:SetAllPoints(tb)
                bg:SetFrameLevel(math.max(1, tb:GetFrameLevel()))
                AkameUI:CreateBackdrop(bg, { 0, 0, 0, 0 }, AkameUI.Colors.border, 1)
                tb._akameBg = bg
            end
        end
    end

    for i = 1, 5 do
        if _G["PlayerTalentFrameTab" .. i] then SK:SkinBottomTab(_G["PlayerTalentFrameTab" .. i]) end
    end
    for i = 1, 2 do
        local specTab = _G["PlayerSpecTab" .. i]
        if specTab then
            for _, reg in ipairs({ specTab:GetRegions() }) do
                if reg and reg:GetObjectType() == "Texture" and reg ~= specTab:GetNormalTexture() and reg ~= specTab:GetCheckedTexture() then
                    reg:SetTexture(nil); reg:SetAlpha(0)
                end
            end
            local nt = specTab:GetNormalTexture()
            if nt then AkameUI:SkinIcon(nt) end
            AkameUI:CreateBackdrop(specTab, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
        end
    end
end

local function SkinInspectUI()
    if not InspectFrame or skinned.InspectFrame then return end
    skinned.InspectFrame = true

    SK:HideNamedObject("InspectFramePortrait")
    SK:StripFrameTextures(InspectFrame)
    if InspectPaperDollFrame then SK:StripFrameTextures(InspectPaperDollFrame) end
    if InspectPVPFrame then SK:StripFrameTextures(InspectPVPFrame) end
    if InspectTalentFrame then SK:StripFrameTextures(InspectTalentFrame) end

    local pBg = SK:CreatePanelBackdrop(InspectFrame, 10, -12, -31, 74)
    SK:SkinCloseButton(InspectFrameCloseButton, pBg, -4, -4)
    if InspectModelRotateLeftButton then SK:SkinArrowButton(InspectModelRotateLeftButton, "<") end
    if InspectModelRotateRightButton then SK:SkinArrowButton(InspectModelRotateRightButton, ">") end

    for _, s in ipairs(CHAR_SLOTS) do
        if s ~= "AmmoSlot" then
            SkinEquipmentSlot("Inspect", s)
        end
    end
    InspectFrame:HookScript("OnShow", function()
        local u = InspectFrame.unit or "target"
        for _, s in ipairs(CHAR_SLOTS) do
            if s ~= "AmmoSlot" then UpdateEquipmentSlotQuality(u, "Inspect", s) end
        end
    end)

    for i = 1, 3 do
        if _G["InspectFrameTab" .. i] then SK:SkinBottomTab(_G["InspectFrameTab" .. i]) end
    end
end

local function SkinTrainerUI()
    if not ClassTrainerFrame or skinned.ClassTrainerFrame then return end
    skinned.ClassTrainerFrame = true

    SK:HideNamedObject("ClassTrainerFramePortrait")
    SK:StripFrameTextures(ClassTrainerFrame)
    local pBg = SK:CreatePanelBackdrop(ClassTrainerFrame, 10, -12, -31, 74)
    SK:SkinCloseButton(ClassTrainerFrameCloseButton, pBg, -4, -4)
    SK:SkinButton(ClassTrainerTrainButton)
    SK:SkinButton(ClassTrainerCancelButton)
    SK:SkinDropDown(ClassTrainerFrameFilterDropDown)
    if ClassTrainerListScrollFrameScrollBar then SK:SkinScrollBar(ClassTrainerListScrollFrameScrollBar) end
    if ClassTrainerDetailScrollFrameScrollBar then SK:SkinScrollBar(ClassTrainerDetailScrollFrameScrollBar) end
    if ClassTrainerSkillIcon then
        if ClassTrainerSkillIcon.SetNormalTexture then ClassTrainerSkillIcon:SetNormalTexture("") end
        AkameUI:CreateBackdrop(ClassTrainerSkillIcon, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    end
end

local function SkinTradeSkillUI()
    if not TradeSkillFrame or skinned.TradeSkillFrame then return end
    skinned.TradeSkillFrame = true

    SK:HideNamedObject("TradeSkillFramePortrait")
    SK:StripFrameTextures(TradeSkillFrame)
    local pBg = SK:CreatePanelBackdrop(TradeSkillFrame, 10, -12, -31, 74)
    SK:SkinCloseButton(TradeSkillFrameCloseButton, pBg, -4, -4)
    for _, b in ipairs({ "TradeSkillCreateButton", "TradeSkillCreateAllButton", "TradeSkillCancelButton" }) do
        if _G[b] then SK:SkinButton(_G[b]) end
    end
    SK:SkinEditBox(TradeSkillFrameEditBox)
    SK:SkinEditBox(TradeSkillInputBox)
    SK:SkinDropDown(TradeSkillSubClassDropDown)
    SK:SkinDropDown(TradeSkillInvSlotDropDown)
    if TradeSkillListScrollFrameScrollBar then SK:SkinScrollBar(TradeSkillListScrollFrameScrollBar) end
    if TradeSkillDetailScrollFrameScrollBar then SK:SkinScrollBar(TradeSkillDetailScrollFrameScrollBar) end
    if TradeSkillRankFrame then
        SK:HideNamedObject("TradeSkillRankFrameBorder")
        TradeSkillRankFrame:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
        AkameUI:CreateBackdrop(TradeSkillRankFrame, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    end
end

local function SkinAchievementRow(btn)
    if not btn or btn._akameAchSkinned then return end
    btn._akameAchSkinned = true
    local n = btn:GetName()
    if n then
        for _, sfx in ipairs({ "Background", "TopLeftTsunami", "BottomLeftTsunami", "TopRightTsunami", "BottomRightTsunami", "TopTsunami1", "BottomTsunami1", "TitleBackground", "Glow", "RewardBackground", "GuildCornerL", "GuildCornerR" }) do
            SK:HideNamedObject(n .. sfx)
        end
        local ic = _G[n .. "IconTexture"] or (btn.icon and btn.icon.texture)
        if ic then AkameUI:SkinIcon(ic) end
        local ov = _G[n .. "IconOverlay"]
        if ov then ov:SetTexture(nil); ov:SetAlpha(0) end
    end
    AkameUI:CreateBackdrop(btn, { 0.068, 0.072, 0.102, 0.94 }, AkameUI.Colors.border, 1)
    if btn.label then btn.label:SetTextColor(0.98, 0.92, 0.68) end
    if btn.description then btn.description:SetTextColor(0.82, 0.84, 0.90) end
    if btn.hiddenDescription then btn.hiddenDescription:SetTextColor(0.82, 0.84, 0.90) end
end

local function SkinAchievementUI()
    if not AchievementFrame or skinned.AchievementFrame then return end
    skinned.AchievementFrame = true

    for _, f in ipairs({
        AchievementFrame, AchievementFrameHeader, AchievementFrameCategories,
        AchievementFrameAchievements, AchievementFrameStats, AchievementFrameSummary,
        AchievementFrameSummaryCategoriesHeader, AchievementFrameSummaryAchievementsHeader,
    }) do
        if f then SK:StripFrameTextures(f) end
    end
    for _, bgName in ipairs({
        "AchievementFrameCategoriesBG", "AchievementFrameAchievementsBackground",
        "AchievementFrameStatsBG", "AchievementFrameSummaryBackground",
        "AchievementFrameWoodBorderTopLeft", "AchievementFrameWoodBorderTopRight",
        "AchievementFrameWoodBorderBottomLeft", "AchievementFrameWoodBorderBottomRight",
        "AchievementFrameMetalBorderLeft", "AchievementFrameMetalBorderRight",
        "AchievementFrameMetalBorderTop", "AchievementFrameMetalBorderBottom",
        "AchievementFrameMetalBorderTopLeft", "AchievementFrameMetalBorderTopRight",
        "AchievementFrameMetalBorderBottomLeft", "AchievementFrameMetalBorderBottomRight",
        "AchievementFrameHeaderLeft", "AchievementFrameHeaderRight",
    }) do
        SK:HideNamedObject(bgName)
    end

    local pBg = SK:CreatePanelBackdrop(AchievementFrame, 0, 0, 0, 0)
    SK:SkinCloseButton(AchievementFrameCloseButton, pBg, -4, -4)
    if AchievementFrameFilterDropDown then SK:SkinDropDown(AchievementFrameFilterDropDown) end
    if AchievementFrameHeader then
        AchievementFrameHeader:ClearAllPoints()
        AchievementFrameHeader:SetPoint("TOP", pBg, "TOP", 0, -4)
    end
    if AchievementFrameHeaderTitle then
        AchievementFrameHeaderTitle:ClearAllPoints()
        AchievementFrameHeaderTitle:SetPoint("TOP", pBg, "TOP", -18, -7)
        AkameUI:SetFont(AchievementFrameHeaderTitle, 11, "OUTLINE", true)
        AchievementFrameHeaderTitle:SetTextColor(0.95, 0.85, 0.40)
    end
    if AchievementFrameHeaderPoints then
        AchievementFrameHeaderPoints:ClearAllPoints()
        if AchievementFrameHeaderTitle then
            AchievementFrameHeaderPoints:SetPoint("LEFT", AchievementFrameHeaderTitle, "RIGHT", 8, 0)
        else
            AchievementFrameHeaderPoints:SetPoint("TOP", pBg, "TOP", 0, -7)
        end
        AkameUI:SetFont(AchievementFrameHeaderPoints, 12, "OUTLINE", true)
        AchievementFrameHeaderPoints:SetTextColor(1, 0.88, 0.30)
    end

    -- Tarjetas internas para categorías y contenido
    if AchievementFrameCategories then
        AkameUI:CreateBackdrop(AchievementFrameCategories, { 0.052, 0.055, 0.080, 0.95 }, AkameUI.Colors.border, 1)
    end
    if AchievementFrameSummary then
        AkameUI:CreateBackdrop(AchievementFrameSummary, { 0.058, 0.062, 0.088, 0.95 }, AkameUI.Colors.border, 1)
    end

    -- Barras de progreso de Resumen de Logros planas
    local bars = { AchievementFrameSummaryCategoriesStatusBar }
    for i = 1, 10 do
        local cb = _G["AchievementFrameSummaryCategoriesCategory" .. i]
        if cb then table.insert(bars, cb) end
    end
    for _, sb in ipairs(bars) do
        if sb then
            SK:StripFrameTextures(sb)
            sb:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
            AkameUI:CreateBackdrop(sb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        end
    end

    for _, sbName in ipairs({ "AchievementFrameCategoriesContainerScrollBar", "AchievementFrameAchievementsContainerScrollBar", "AchievementFrameStatsContainerScrollBar" }) do
        if _G[sbName] then SK:SkinScrollBar(_G[sbName]) end
    end

    for i = 1, 4 do
        SkinAchievementRow(_G["AchievementFrameSummaryAchievement" .. i])
    end
    if AchievementFrameAchievementsContainer and AchievementFrameAchievementsContainer.buttons then
        for _, btn in ipairs(AchievementFrameAchievementsContainer.buttons) do
            SkinAchievementRow(btn)
        end
    end
    if AchievementButton_DisplayAchievement then
        hooksecurefunc("AchievementButton_DisplayAchievement", function(button)
            SkinAchievementRow(button)
            if button and button.description then button.description:SetTextColor(0.84, 0.86, 0.92) end
            if button and button.label then button.label:SetTextColor(0.98, 0.92, 0.68) end
        end)
    end
    if AchievementFrameSummary_UpdateAchievements then
        hooksecurefunc("AchievementFrameSummary_UpdateAchievements", function()
            for i = 1, 4 do
                local b = _G["AchievementFrameSummaryAchievement" .. i]
                if b then
                    SkinAchievementRow(b)
                    if b.description then b.description:SetTextColor(0.84, 0.86, 0.92) end
                end
            end
        end)
    end

    for i = 1, 3 do
        local at = _G["AchievementFrameTab" .. i]
        if at then
            SK:SkinBottomTab(at)
            at:HookScript("OnClick", function()
                for j = 1, 3 do
                    local t = _G["AchievementFrameTab" .. j]
                    if t and t._akamePill then UpdateBottomTabAppearance(t) end
                end
            end)
        end
    end
    if AchievementFrameBaseTab_OnClick then
        hooksecurefunc("AchievementFrameBaseTab_OnClick", function()
            for j = 1, 3 do
                local t = _G["AchievementFrameTab" .. j]
                if t and t._akamePill then UpdateBottomTabAppearance(t) end
            end
        end)
    end
end

local function SkinMacroUI()
    if not MacroFrame or skinned.MacroFrame then return end
    skinned.MacroFrame = true

    SK:HideNamedObject("MacroFramePortrait")
    SK:StripFrameTextures(MacroFrame)
    local pBg = SK:CreatePanelBackdrop(MacroFrame, 10, -12, -31, 74)
    SK:SkinCloseButton(MacroFrameCloseButton, pBg, -4, -4)
    for _, b in ipairs({ "MacroDeleteButton", "MacroNewButton", "MacroExitButton", "MacroEditButton", "MacroSaveButton", "MacroCancelButton" }) do
        if _G[b] then SK:SkinButton(_G[b]) end
    end
    for i = 1, 2 do
        if _G["MacroFrameTab" .. i] then SK:SkinBottomTab(_G["MacroFrameTab" .. i]) end
    end
end

local function SkinAuctionUI()
    if not AuctionFrame or skinned.AuctionFrame then return end
    skinned.AuctionFrame = true
    SK:HideNamedObject("AuctionPortraitTexture")
    SK:StripFrameTextures(AuctionFrame)
    local pBg = SK:CreatePanelBackdrop(AuctionFrame, 10, -12, 0, 8)
    SK:SkinCloseButton(AuctionFrameCloseButton, pBg, -4, -4)
    for _, b in ipairs({
        "BrowseSearchButton", "BrowseResetButton", "BrowseBidButton", "BrowseBuyoutButton", "BrowseCloseButton",
        "BidBidButton", "BidBuyoutButton", "BidCloseButton",
        "AuctionsCreateAuctionButton", "AuctionsCancelAuctionButton", "AuctionsCloseButton",
    }) do
        if _G[b] then SK:SkinButton(_G[b]) end
    end
    for _, eb in ipairs({ "BrowseName", "BrowseMinLevel", "BrowseMaxLevel", "BrowseBidPriceGold", "BrowseBidPriceSilver", "BrowseBidPriceCopper" }) do
        if _G[eb] then SK:SkinEditBox(_G[eb]) end
    end
    if BrowseDropDown then SK:SkinDropDown(BrowseDropDown) end
    if IsUsableCheckButton then SK:SkinCheckBox(IsUsableCheckButton) end
    if ShowOnPlayerCheckButton then SK:SkinCheckBox(ShowOnPlayerCheckButton) end
    for _, sb in ipairs({ "BrowseFilterScrollFrameScrollBar", "BrowseScrollFrameScrollBar", "BidScrollFrameScrollBar", "AuctionsScrollFrameScrollBar" }) do
        if _G[sb] then SK:SkinScrollBar(_G[sb]) end
    end
    for i = 1, 3 do
        if _G["AuctionFrameTab" .. i] then SK:SkinBottomTab(_G["AuctionFrameTab" .. i]) end
    end
end

local function SkinGuildBankUI()
    if not GuildBankFrame or skinned.GuildBankFrame then return end
    skinned.GuildBankFrame = true
    SK:StripFrameTextures(GuildBankFrame)
    local pBg = SK:CreatePanelBackdrop(GuildBankFrame, 10, -12, -10, 6)
    if GuildBankFrameCloseButton then SK:SkinCloseButton(GuildBankFrameCloseButton, pBg, -4, -4) end
    SK:SkinButton(GuildBankFrameDepositButton)
    SK:SkinButton(GuildBankFrameWithdrawButton)
    SK:SkinButton(GuildBankInfoSaveButton)
    SK:SkinButton(GuildBankFramePurchaseButton)
    for i = 1, 4 do
        if _G["GuildBankFrameTab" .. i] then SK:SkinBottomTab(_G["GuildBankFrameTab" .. i]) end
    end
end

local function SkinCalendarUI()
    if not CalendarFrame or skinned.CalendarFrame then return end
    skinned.CalendarFrame = true
    SK:StripFrameTextures(CalendarFrame)
    local pBg = SK:CreatePanelBackdrop(CalendarFrame, 4, -4, -4, 4)
    SK:SkinCloseButton(CalendarCloseButton, pBg, -4, -4)
    SK:SkinArrowButton(CalendarPrevMonthButton, "<")
    SK:SkinArrowButton(CalendarNextMonthButton, ">")
    if CalendarViewEventFrame then
        SK:StripFrameTextures(CalendarViewEventFrame)
        AkameUI:CreateBackdrop(CalendarViewEventFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        SK:SkinCloseButton(CalendarViewEventCloseButton, CalendarViewEventFrame, -4, -4)
    end
    if CalendarCreateEventFrame then
        SK:StripFrameTextures(CalendarCreateEventFrame)
        AkameUI:CreateBackdrop(CalendarCreateEventFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        SK:SkinCloseButton(CalendarCreateEventCloseButton, CalendarCreateEventFrame, -4, -4)
        SK:SkinButton(CalendarCreateEventCreateButton)
    end
end

local function SkinGlyphUI()
    if not GlyphFrame or skinned.GlyphFrame then return end
    skinned.GlyphFrame = true
    SK:StripFrameTextures(GlyphFrame)
    if GlyphFrameBackground then GlyphFrameBackground:SetAlpha(0.25) end
end

local function SkinBarberShopUI()
    if not BarberShopFrame or skinned.BarberShopFrame then return end
    skinned.BarberShopFrame = true
    SK:StripFrameTextures(BarberShopFrame)
    AkameUI:CreateBackdrop(BarberShopFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
    SK:SkinButton(BarberShopFrameOkayButton)
    SK:SkinButton(BarberShopFrameCancelButton)
    SK:SkinButton(BarberShopFrameResetButton)
    for i = 1, 4 do
        SK:SkinArrowButton(_G["BarberShopFrameSelector" .. i .. "Prev"], "<")
        SK:SkinArrowButton(_G["BarberShopFrameSelector" .. i .. "Next"], ">")
    end
end

local function SkinTimeManagerUI()
    if not TimeManagerFrame or skinned.TimeManagerFrame then return end
    skinned.TimeManagerFrame = true
    SK:StripFrameTextures(TimeManagerFrame)
    local pBg = SK:CreatePanelBackdrop(TimeManagerFrame, 4, -4, -40, 4)
    SK:SkinCloseButton(TimeManagerCloseButton, pBg, -4, -4)
    SK:SkinCheckBox(TimeManagerMilitaryTimeCheck)
    SK:SkinCheckBox(TimeManagerLocalTimeCheck)
    SK:SkinCheckBox(TimeManagerAlarmEnabledButton)
    SK:SkinDropDown(TimeManagerAlarmHourDropDown)
    SK:SkinDropDown(TimeManagerAlarmMinuteDropDown)
    SK:SkinDropDown(TimeManagerAlarmAMPMDropDown)
    SK:SkinEditBox(TimeManagerAlarmMessageEditBox)
end

local function SkinBindingUI()
    if not KeyBindingFrame or skinned.KeyBindingFrame then return end
    skinned.KeyBindingFrame = true
    SK:StripFrameTextures(KeyBindingFrame)
    local pBg = SK:CreatePanelBackdrop(KeyBindingFrame, 4, -4, -4, 4)
    for _, b in ipairs({ "KeyBindingFrameDefaultButton", "KeyBindingFrameUnbindButton", "KeyBindingFrameOkayButton", "KeyBindingFrameCancelButton" }) do
        if _G[b] then SK:SkinButton(_G[b]) end
    end
    if KeyBindingFrameCharacterButton then SK:SkinCheckBox(KeyBindingFrameCharacterButton) end
    if KeyBindingFrameScrollFrameScrollBar then SK:SkinScrollBar(KeyBindingFrameScrollFrameScrollBar) end
end

local function SkinItemSocketingUI()
    if not ItemSocketingFrame or skinned.ItemSocketingFrame then return end
    skinned.ItemSocketingFrame = true
    SK:HideNamedObject("ItemSocketingFramePortrait")
    SK:StripFrameTextures(ItemSocketingFrame)
    local pBg = SK:CreatePanelBackdrop(ItemSocketingFrame, 10, -12, -31, 74)
    SK:SkinCloseButton(ItemSocketingCloseButton, pBg, -4, -4)
    SK:SkinButton(ItemSocketingSocketButton)
    if ItemSocketingScrollFrameScrollBar then SK:SkinScrollBar(ItemSocketingScrollFrameScrollBar) end
end

-------------------------------------------------------------------------------
-- 7. Orquestación, Eventos y Ciclo de Vida
-------------------------------------------------------------------------------
function SK:ApplyAll()
    if not (AkameUI.db and AkameUI.db.extras and AkameUI.db.extras.skinBlizzard) then return end

    SafeRun("CharacterFrame", SkinCharacterFrame)
    SafeRun("SpellBookFrame", SkinSpellBookFrame)
    SafeRun("QuestAndGossip", SkinQuestAndGossipFrames)
    SafeRun("CoreGamePanels", SkinCoreGamePanels)

    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_TalentUI") then SafeRun("TalentUI", SkinTalentUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_InspectUI") then SafeRun("InspectUI", SkinInspectUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_TrainerUI") then SafeRun("TrainerUI", SkinTrainerUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_TradeSkillUI") then SafeRun("TradeSkillUI", SkinTradeSkillUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_AchievementUI") then SafeRun("AchievementUI", SkinAchievementUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_MacroUI") then SafeRun("MacroUI", SkinMacroUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_AuctionUI") then SafeRun("AuctionUI", SkinAuctionUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_GuildBankUI") then SafeRun("GuildBankUI", SkinGuildBankUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_Calendar") then SafeRun("CalendarUI", SkinCalendarUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_GlyphUI") then SafeRun("GlyphUI", SkinGlyphUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_BarbershopUI") then SafeRun("BarberShopUI", SkinBarberShopUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_TimeManager") then SafeRun("TimeManagerUI", SkinTimeManagerUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_BindingUI") then SafeRun("BindingUI", SkinBindingUI) end
    if IsAddOnLoaded and IsAddOnLoaded("Blizzard_ItemSocketingUI") then SafeRun("ItemSocketingUI", SkinItemSocketingUI) end

    -- Refrescar acento del tema activo en los paneles ya estilizados
    for _, f in ipairs({
        CharacterFrame, SpellBookFrame, GossipFrame, QuestFrame, QuestLogFrame, QuestLogDetailFrame,
        FriendsFrame, MerchantFrame, MailFrame, DressUpFrame, LFDParentFrame, LFRParentFrame,
        HelpFrame, WorldMapFrame, LootFrame, TradeFrame, TaxiFrame, BankFrame, ItemTextFrame,
        TabardFrame, PetitionFrame, PetStableFrame, AchievementFrame, PlayerTalentFrame,
        InspectFrame, ClassTrainerFrame, TradeSkillFrame, MacroFrame, AuctionFrame,
        GuildBankFrame, CalendarFrame, TimeManagerFrame, KeyBindingFrame, ItemSocketingFrame,
    }) do
        if f and f._akamePanelBg and f._akamePanelBg.topAccent then
            f._akamePanelBg.topAccent:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        end
    end
end

function SK:Apply()
    self:ApplyAll()
end

function SK:Init()
    -- Mantener sincronizado el estado activo y centrado de todas las pestañas inferiores
    if PanelTemplates_UpdateTabs then
        hooksecurefunc("PanelTemplates_UpdateTabs", function(frame)
            if not frame or not frame.GetName then return end
            local fn = frame:GetName()
            if not fn then return end
            for i = 1, (frame.numTabs or 6) do
                local t = _G[fn .. "Tab" .. i] or _G[fn .. "TabButton" .. i]
                if t and t._akamePill then
                    UpdateBottomTabAppearance(t)
                end
            end
        end)
    end
    if PanelTemplates_SelectTab then
        hooksecurefunc("PanelTemplates_SelectTab", function(tab)
            if tab and tab._akamePill then UpdateBottomTabAppearance(tab) end
        end)
    end
    if PanelTemplates_DeselectTab then
        hooksecurefunc("PanelTemplates_DeselectTab", function(tab)
            if tab and tab._akamePill then UpdateBottomTabAppearance(tab) end
        end)
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ADDON_LOADED")
    ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    ev:RegisterEvent("UNIT_INVENTORY_CHANGED")
    ev:SetScript("OnEvent", function(_, event, arg1)
        if not (AkameUI.db and AkameUI.db.extras and AkameUI.db.extras.skinBlizzard) then return end
        if event == "ADDON_LOADED" then
            if arg1 == "Blizzard_TalentUI" then SafeRun("TalentUI", SkinTalentUI)
            elseif arg1 == "Blizzard_InspectUI" then SafeRun("InspectUI", SkinInspectUI)
            elseif arg1 == "Blizzard_TrainerUI" then SafeRun("TrainerUI", SkinTrainerUI)
            elseif arg1 == "Blizzard_TradeSkillUI" then SafeRun("TradeSkillUI", SkinTradeSkillUI)
            elseif arg1 == "Blizzard_AchievementUI" then SafeRun("AchievementUI", SkinAchievementUI)
            elseif arg1 == "Blizzard_MacroUI" then SafeRun("MacroUI", SkinMacroUI)
            elseif arg1 == "Blizzard_AuctionUI" then SafeRun("AuctionUI", SkinAuctionUI)
            elseif arg1 == "Blizzard_GuildBankUI" then SafeRun("GuildBankUI", SkinGuildBankUI)
            elseif arg1 == "Blizzard_Calendar" then SafeRun("CalendarUI", SkinCalendarUI)
            elseif arg1 == "Blizzard_GlyphUI" then SafeRun("GlyphUI", SkinGlyphUI)
            elseif arg1 == "Blizzard_BarbershopUI" then SafeRun("BarberShopUI", SkinBarberShopUI)
            elseif arg1 == "Blizzard_TimeManager" then SafeRun("TimeManagerUI", SkinTimeManagerUI)
            elseif arg1 == "Blizzard_BindingUI" then SafeRun("BindingUI", SkinBindingUI)
            elseif arg1 == "Blizzard_ItemSocketingUI" then SafeRun("ItemSocketingUI", SkinItemSocketingUI)
            end
        elseif event == "PLAYER_EQUIPMENT_CHANGED" or (event == "UNIT_INVENTORY_CHANGED" and arg1 == "player") then
            if CharacterFrame and CharacterFrame:IsShown() then
                RefreshAllPlayerSlotQualities()
            end
        else
            SK:ApplyAll()
        end
    end)

    self:ApplyAll()
end

AkameUI:RegisterModule("Skins", SK)
