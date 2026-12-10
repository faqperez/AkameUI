-------------------------------------------------------------------------------
-- AkameUI_UnitFrames.lua (v3.0.0 - Full Standalone UnitFrames for WoW 3.3.5a)
-- Marcos 100% independientes (SecureUnitButtonTemplate) sin arte circular de
-- Blizzard: Player, Target, ToT, Focus, Pet, Boss 1-4 + Castbars con Corte.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local UF = {}
local frames = {}
local castbars = {}
local previewActive = false

local DEBUFF_COLORS = {
    Magic   = { 0.20, 0.60, 1.00 },
    Curse   = { 0.65, 0.15, 1.00 },
    Disease = { 0.65, 0.42, 0.12 },
    Poison  = { 0.12, 0.78, 0.22 },
    none    = { 0.85, 0.18, 0.18 },
}

local MOCK_UNITS = {
    player       = { name = UnitName("player") or "Vermupala", level = UnitLevel("player") or 80, hp = 24850, maxHp = 24850, mp = 16200, maxMp = 16200, class = select(2, UnitClass("player")) or "PALADIN", pType = "MANA" },
    target       = { name = "Rey Exanime", level = "??", classif = "Jefe", hp = 17400000, maxHp = 25000000, mp = 80000, maxMp = 100000, hostile = true, pType = "MANA", raidIcon = 8 },
    targettarget = { name = "Tirion Vadín", level = 80, hp = 89000, maxHp = 100000, class = "PALADIN", pType = "MANA" },
    focus        = { name = "Val'kyr Guardiana", level = 80, classif = "+", hp = 420000, maxHp = 600000, hostile = true, pType = "MANA", raidIcon = 7 },
    pet          = { name = "Necrofago", level = 80, hp = 14200, maxHp = 15000, pType = "ENERGY" },
    boss1        = { name = "Lord Tuetano", level = "??", classif = "Jefe", hp = 5100000, maxHp = 6900000, hostile = true, pType = "MANA" },
    boss2        = { name = "Lady Susurramuerte", level = "??", classif = "Jefe", hp = 3200000, maxHp = 3200000, hostile = true, pType = "MANA" },
}

-------------------------------------------------------------------------------
-- Helpers: Context Menus, Portrait, Power Color & Auras
-------------------------------------------------------------------------------
local function OpenUnitMenu(self)
    local u = self.unit
    if u == "player" and PlayerFrameDropDown then
        ToggleDropDownMenu(1, nil, PlayerFrameDropDown, self, 0, 0)
    elseif u == "target" and TargetFrameDropDown then
        ToggleDropDownMenu(1, nil, TargetFrameDropDown, self, 0, 0)
    elseif u == "focus" and FocusFrameDropDown then
        ToggleDropDownMenu(1, nil, FocusFrameDropDown, self, 0, 0)
    elseif u == "pet" and PetFrameDropDown then
        ToggleDropDownMenu(1, nil, PetFrameDropDown, self, 0, 0)
    end
end

local function SetPowerColor(bar, powerToken, powerType)
    local custom = AkameUI.db and AkameUI.db.resourcebars and AkameUI.db.resourcebars.powerColors
    local c = custom and powerToken and custom[powerToken]
    if c then
        bar:SetStatusBarColor(c[1], c[2], c[3])
        return
    end
    local info = (powerToken and PowerBarColor[powerToken]) or (powerType and PowerBarColor[powerType])
    if info then
        bar:SetStatusBarColor(info.r, info.g, info.b)
    else
        bar:SetStatusBarColor(0.18, 0.52, 0.96)
    end
end

local function UpdatePortrait(f, unit, mock)
    if not f.portraitWrap then return end
    if not AkameUI.db.unitframes.showPortraits or f.noPortrait then
        f.portraitWrap:Hide()
        return
    end
    f.portraitWrap:Show()

    if mock then
        local cls = mock.class
        local coords = cls and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cls]
        if coords then
            f.portraitTex:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
            f.portraitTex:SetTexCoord(coords[1] + 0.02, coords[2] - 0.02, coords[3] + 0.02, coords[4] - 0.02)
        else
            f.portraitTex:SetTexture("Interface\\Icons\\Achievement_Boss_LichKing")
            AkameUI:SkinIcon(f.portraitTex)
        end
        return
    end

    if UnitIsPlayer(unit) then
        local _, cls = UnitClass(unit)
        local coords = cls and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cls]
        if coords then
            f.portraitTex:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
            f.portraitTex:SetTexCoord(coords[1] + 0.02, coords[2] - 0.02, coords[3] + 0.02, coords[4] - 0.02)
            return
        end
    end
    SetPortraitTexture(f.portraitTex, unit)
    f.portraitTex:SetTexCoord(0.14, 0.86, 0.14, 0.86)
end

local function CreateAuraIcon(parent, size)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(size, size)
    AkameUI:CreateBackdrop(b, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetPoint("TOPLEFT", 1, -1)
    ic:SetPoint("BOTTOMRIGHT", -1, 1)
    AkameUI:SkinIcon(ic)
    b.icon = ic

    local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    cd:SetAllPoints(ic)
    cd:SetReverse(true)
    b.cd = cd

    local cnt = b:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(cnt, 9, "OUTLINE", true)
    cnt:SetPoint("BOTTOMRIGHT", 1, 0)
    b.count = cnt

    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        if not self.unit or not self.index then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        if self.isDebuff then
            GameTooltip:SetUnitDebuff(self.unit, self.index)
        else
            GameTooltip:SetUnitBuff(self.unit, self.index)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:Hide()
    return b
end

local function UpdateUnitAuras(f)
    if not f.hasAuras then return end
    local db = AkameUI.db.unitframes
    f.buffPool = f.buffPool or {}
    f.debuffPool = f.debuffPool or {}

    if not db.showAuras then
        for _, b in ipairs(f.buffPool) do b:Hide() end
        for _, b in ipairs(f.debuffPool) do b:Hide() end
        return
    end

    local size = 20
    local gap = 3
    local perRow = math.max(4, math.floor((f:GetWidth() + gap) / (size + gap)))

    if previewActive then
        local sampleIcons = {
            "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings",
            "Interface\\Icons\\Spell_Holy_DevotionAura",
        }
        for i = 1, 2 do
            local b = f.buffPool[i] or CreateAuraIcon(f, size)
            f.buffPool[i] = b
            b:SetSize(size, size)
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", f, "TOPLEFT", (i - 1) * (size + gap), 4)
            b.icon:SetTexture(sampleIcons[i])
            b.count:SetText("")
            b:SetBackdropBorderColor(0.25, 0.28, 0.35, 1)
            b.unit = nil
            b:Show()
        end
        for i = 3, #f.buffPool do f.buffPool[i]:Hide() end
        for i = 1, #f.debuffPool do f.debuffPool[i]:Hide() end
        return
    end

    local unit = f.unit
    if not UnitExists(unit) then
        for _, b in ipairs(f.buffPool) do b:Hide() end
        for _, b in ipairs(f.debuffPool) do b:Hide() end
        return
    end

    local maxBuffs = db.targetBuffs or 8
    local shownBuffs = 0
    for i = 1, maxBuffs do
        local name, _, icon, count, _, duration, expirationTime, _, isStealable = UnitBuff(unit, i)
        if not name then break end
        shownBuffs = shownBuffs + 1
        local b = f.buffPool[shownBuffs] or CreateAuraIcon(f, size)
        f.buffPool[shownBuffs] = b
        b:SetSize(size, size)
        local col = (shownBuffs - 1) % perRow
        local row = math.floor((shownBuffs - 1) / perRow)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", f, "TOPLEFT", col * (size + gap), 4 + row * (size + gap))
        b.icon:SetTexture(icon)
        b.count:SetText((count and count > 1) and tostring(count) or "")
        if duration and duration > 0 and expirationTime then
            CooldownFrame_SetTimer(b.cd, expirationTime - duration, duration, 1)
        else
            b.cd:Hide()
        end
        if isStealable then
            b:SetBackdropBorderColor(1.0, 0.85, 0.20, 1)
        else
            b:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        end
        b.unit, b.index, b.isDebuff = unit, i, false
        b:Show()
    end
    for i = shownBuffs + 1, #f.buffPool do f.buffPool[i]:Hide() end

    local buffRows = shownBuffs > 0 and (math.floor((shownBuffs - 1) / perRow) + 1) or 0
    local baseY = 4 + buffRows * (size + gap) + (buffRows > 0 and 2 or 0)

    local maxDebuffs = db.targetDebuffs or 16
    local shownDebuffs = 0
    for i = 1, maxDebuffs do
        local name, _, icon, count, debuffType, duration, expirationTime = UnitDebuff(unit, i)
        if not name then break end
        shownDebuffs = shownDebuffs + 1
        local b = f.debuffPool[shownDebuffs] or CreateAuraIcon(f, size)
        f.debuffPool[shownDebuffs] = b
        b:SetSize(size, size)
        local col = (shownDebuffs - 1) % perRow
        local row = math.floor((shownDebuffs - 1) / perRow)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", f, "TOPLEFT", col * (size + gap), baseY + row * (size + gap))
        b.icon:SetTexture(icon)
        b.count:SetText((count and count > 1) and tostring(count) or "")
        if duration and duration > 0 and expirationTime then
            CooldownFrame_SetTimer(b.cd, expirationTime - duration, duration, 1)
        else
            b.cd:Hide()
        end
        local dc = DEBUFF_COLORS[debuffType or "none"] or DEBUFF_COLORS.none
        b:SetBackdropBorderColor(dc[1], dc[2], dc[3], 1)
        b.unit, b.index, b.isDebuff = unit, i, true
        b:Show()
    end
    for i = shownDebuffs + 1, #f.debuffPool do f.debuffPool[i]:Hide() end
end

-------------------------------------------------------------------------------
-- UnitFrame Builder & Updater
-------------------------------------------------------------------------------
local function RefreshUnitFrame(f)
    if not f or not AkameUI.db or not AkameUI.db.unitframes.enabled then return end
    local db = AkameUI.db.unitframes
    local unit = f.unit

    f.hpBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    f.mpBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    f.accent:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], unit == "player" and 0.95 or 0.50)

    -- Layout interior (retrato cuadrado opcional)
    local h = f:GetHeight()
    local mpH = f.showPower and (db.powerHeight or 8) or 0
    local pSize = (db.showPortraits and not f.noPortrait) and (h - 4) or 0

    f.hpBar:ClearAllPoints()
    f.mpBar:ClearAllPoints()
    if pSize > 0 then
        f.portraitWrap:SetSize(pSize, pSize)
        f.portraitWrap:ClearAllPoints()
        if f.portraitRight then
            f.portraitWrap:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
            f.hpBar:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
            f.hpBar:SetPoint("TOPRIGHT", f.portraitWrap, "TOPLEFT", -2, 0)
        else
            f.portraitWrap:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
            f.hpBar:SetPoint("TOPLEFT", f.portraitWrap, "TOPRIGHT", 2, 0)
            f.hpBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
        end
    else
        if f.portraitWrap then f.portraitWrap:Hide() end
        f.hpBar:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
        f.hpBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    end

    if mpH > 0 then
        f.hpBar:SetHeight(math.max(10, h - 4 - mpH - 1))
        f.mpBar:SetPoint("TOPLEFT", f.hpBar, "BOTTOMLEFT", 0, -1)
        f.mpBar:SetPoint("TOPRIGHT", f.hpBar, "BOTTOMRIGHT", 0, -1)
        f.mpBar:SetHeight(mpH)
        f.mpBar:Show()
    else
        f.hpBar:SetHeight(math.max(10, h - 4))
        f.mpBar:Hide()
    end

    if previewActive then
        local m = MOCK_UNITS[unit] or MOCK_UNITS.target
        UpdatePortrait(f, unit, m)
        f.hpBar:SetMinMaxValues(0, m.maxHp)
        f.hpBar:SetValue(m.hp)
        if m.class and RAID_CLASS_COLORS[m.class] then
            local c = RAID_CLASS_COLORS[m.class]
            f.hpBar:SetStatusBarColor(c.r, c.g, c.b)
        elseif m.hostile then
            f.hpBar:SetStatusBarColor(0.88, 0.18, 0.22)
        else
            f.hpBar:SetStatusBarColor(0.18, 0.78, 0.38)
        end
        if mpH > 0 then
            f.mpBar:SetMinMaxValues(0, m.maxMp or 100)
            f.mpBar:SetValue(m.mp or 100)
            SetPowerColor(f.mpBar, m.pType)
        end
        local clsTag = m.classif and ("|cfff59e0b" .. m.classif .. "|r ") or ""
        f.nameFS:SetText("|cff9ca3af" .. tostring(m.level) .. "|r " .. clsTag .. m.name)
        local pct = math.floor((m.hp / m.maxHp) * 100 + 0.5)
        f.hpFS:SetText(AkameUI:FormatNumber(m.hp) .. (db.showPercent and (" |cff9ca3af| " .. pct .. "%|r") or ""))
        if m.raidIcon then
            SetRaidTargetIconTexture(f.raidIcon, m.raidIcon)
            f.raidIcon:Show()
        else
            f.raidIcon:Hide()
        end
        f:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        UpdateUnitAuras(f)
        return
    end

    if not UnitExists(unit) then return end

    UpdatePortrait(f, unit, nil)

    local curHp, maxHp = UnitHealth(unit) or 0, UnitHealthMax(unit) or 1
    if maxHp <= 0 then maxHp = 1 end
    f.hpBar:SetMinMaxValues(0, maxHp)
    f.hpBar:SetValue(curHp)

    if db.classColorHealth then
        local r, g, b = AkameUI:GetUnitColor(unit)
        f.hpBar:SetStatusBarColor(r, g, b)
    else
        f.hpBar:SetStatusBarColor(0.18, 0.76, 0.38)
    end

    if not UnitIsConnected(unit) then
        f.hpFS:SetText("|cff9ca3afOffline|r")
    elseif UnitIsDeadOrGhost(unit) then
        f.hpFS:SetText("|cffef4444Muerto|r")
    else
        local pct = math.floor((curHp / maxHp) * 100 + 0.5)
        if db.showPercent and not f.compactText then
            f.hpFS:SetText(AkameUI:FormatNumber(curHp) .. " |cff9ca3af| " .. pct .. "%|r")
        elseif f.compactText then
            f.hpFS:SetText(pct .. "%")
        else
            f.hpFS:SetText(AkameUI:FormatNumber(curHp))
        end
    end

    if mpH > 0 then
        local pType, pToken = UnitPowerType(unit)
        local curMp, maxMp = UnitPower(unit) or 0, UnitPowerMax(unit) or 1
        if maxMp <= 0 then maxMp = 1 end
        f.mpBar:SetMinMaxValues(0, maxMp)
        f.mpBar:SetValue(curMp)
        SetPowerColor(f.mpBar, pToken, pType)
    end

    local lvl = UnitLevel(unit)
    local lvlStr = (lvl and lvl > 0) and tostring(lvl) or "??"
    local classif = UnitClassification(unit)
    local badge = ""
    if classif == "worldboss" or classif == "boss" then
        badge = "|cfff59e0bJefe|r "
    elseif classif == "rareelite" then
        badge = "|cfff59e0bR+|r "
    elseif classif == "elite" then
        badge = "|cfff59e0b+|r "
    elseif classif == "rare" then
        badge = "|cff38bdf8R|r "
    end
    f.nameFS:SetText("|cff9ca3af" .. lvlStr .. "|r " .. badge .. (UnitName(unit) or ""))

    -- Raid Target Icon
    local rt = GetRaidTargetIndex(unit)
    if rt then
        SetRaidTargetIconTexture(f.raidIcon, rt)
        f.raidIcon:Show()
    else
        f.raidIcon:Hide()
    end

    -- Rectangular Threat Border (Cero texturas circulares viejas de Blizzard)
    local threat = UnitThreatSituation(unit)
    if threat and threat >= 2 then
        f:SetBackdropBorderColor(0.95, 0.18, 0.18, 1)
    elseif threat == 1 then
        f:SetBackdropBorderColor(0.96, 0.62, 0.08, 1)
    else
        f:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    end

    -- Estado Combate / Descanso en Player
    if f.statusBadge then
        if UnitAffectingCombat("player") then
            f.statusBadge:SetText("|cffef4444[COMBATE]|r")
        elseif IsResting() then
            f.statusBadge:SetText("|cfff59e0b[ZZZ]|r")
        else
            f.statusBadge:SetText("")
        end
    end

    UpdateUnitAuras(f)
end

local function CreateUnitButton(globalName, unit, opts)
    local f = CreateFrame("Button", globalName, UIParent, "SecureUnitButtonTemplate")
    f:SetSize(opts.w, opts.h)
    f.unit = unit
    f.showPower = opts.showPower
    f.noPortrait = opts.noPortrait
    f.portraitRight = opts.portraitRight
    f.hasAuras = opts.hasAuras
    f.compactText = opts.compactText

    f:SetAttribute("unit", unit)
    f:SetAttribute("*type1", "target")
    f:SetAttribute("*type2", "menu")
    f.menu = OpenUnitMenu
    f:RegisterForClicks("AnyUp")

    AkameUI:CreateBackdrop(f, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local accent = AkameUI:CreateSolidTexture(f, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.8)
    accent:SetPoint("TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", -1, -1)
    accent:SetHeight(1)
    f.accent = accent

    local pWrap = CreateFrame("Frame", nil, f)
    AkameUI:CreateBackdrop(pWrap, AkameUI.Colors.panel, AkameUI.Colors.borderDark, 1)
    local pTex = pWrap:CreateTexture(nil, "ARTWORK")
    pTex:SetPoint("TOPLEFT", 1, -1)
    pTex:SetPoint("BOTTOMRIGHT", -1, 1)
    f.portraitWrap = pWrap
    f.portraitTex = pTex

    local hpBar = CreateFrame("StatusBar", nil, f)
    hpBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local hpBg = AkameUI:CreateSolidTexture(hpBar, "BACKGROUND", AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.95)
    hpBg:SetAllPoints(hpBar)
    f.hpBar = hpBar

    local mpBar = CreateFrame("StatusBar", nil, f)
    mpBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local mpBg = AkameUI:CreateSolidTexture(mpBar, "BACKGROUND", 0.03, 0.03, 0.05, 0.95)
    mpBg:SetAllPoints(mpBar)
    f.mpBar = mpBar

    local txtFrame = CreateFrame("Frame", nil, hpBar)
    txtFrame:SetAllPoints(hpBar)
    txtFrame:SetFrameLevel(hpBar:GetFrameLevel() + 2)

    local hpFS = txtFrame:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(hpFS, opts.fontSize or 11, "OUTLINE", false)
    hpFS:SetPoint("RIGHT", txtFrame, "RIGHT", -5, 0)
    hpFS:SetJustifyH("RIGHT")
    f.hpFS = hpFS

    local nameFS = txtFrame:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(nameFS, opts.fontSize or 11, "OUTLINE", true)
    nameFS:SetPoint("LEFT", txtFrame, "LEFT", 5, 0)
    nameFS:SetPoint("RIGHT", hpFS, "LEFT", -4, 0)
    nameFS:SetJustifyH("LEFT")
    nameFS:SetWordWrap(false)
    f.nameFS = nameFS

    local raidIcon = txtFrame:CreateTexture(nil, "OVERLAY")
    raidIcon:SetSize(16, 16)
    raidIcon:SetPoint("TOP", f, "TOP", 0, 8)
    raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    raidIcon:Hide()
    f.raidIcon = raidIcon

    if unit == "player" then
        local sb = txtFrame:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(sb, 9, "OUTLINE", true)
        sb:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 2, 3)
        f.statusBadge = sb
    end

    f:SetScript("OnEnter", UnitFrame_OnEnter)
    f:SetScript("OnLeave", UnitFrame_OnLeave)

    RegisterUnitWatch(f)
    frames[unit] = f
    return f
end

-------------------------------------------------------------------------------
-- Standalone Castbar Builder (Player, Target & Focus con detección de Corte)
-------------------------------------------------------------------------------
local function CreateStandaloneCastbar(globalName, unit, w, h)
    local cb = CreateFrame("Frame", globalName, UIParent)
    cb:SetSize(w, h)
    cb.unit = unit
    AkameUI:CreateBackdrop(cb, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local iconWrap = CreateFrame("Frame", nil, cb)
    iconWrap:SetSize(h, h)
    iconWrap:SetPoint("TOPLEFT", cb, "TOPLEFT", 0, 0)
    AkameUI:CreateBackdrop(iconWrap, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local icon = iconWrap:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    AkameUI:SkinIcon(icon)
    cb.iconWrap, cb.icon = iconWrap, icon

    local bar = CreateFrame("StatusBar", nil, cb)
    bar:SetPoint("TOPLEFT", iconWrap, "TOPRIGHT", 1, -1)
    bar:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", -1, 1)
    bar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local bg = AkameUI:CreateSolidTexture(bar, "BACKGROUND", AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.95)
    bg:SetAllPoints(bar)
    cb.bar = bar

    if unit == "player" then
        local lat = AkameUI:CreateSolidTexture(bar, "ARTWORK", 0.92, 0.15, 0.15, 0.55)
        lat:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
        lat:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
        lat:SetWidth(1)
        lat:Hide()
        cb.latency = lat
    end

    local spark = bar:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(AkameUI.Media.CAST_SPARK)
    spark:SetBlendMode("ADD")
    spark:SetSize(14, h * 1.6)
    cb.spark = spark

    local shield = bar:CreateTexture(nil, "OVERLAY")
    shield:SetTexture(AkameUI.Media.CAST_SHIELD)
    shield:SetSize(14, 14)
    shield:SetPoint("LEFT", bar, "LEFT", 4, 0)
    shield:Hide()
    cb.shield = shield

    local timeFS = bar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(timeFS, 10, "OUTLINE", false)
    timeFS:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
    cb.timeFS = timeFS

    local textFS = bar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(textFS, 10.5, "OUTLINE", true)
    textFS:SetPoint("LEFT", bar, "LEFT", 6, 0)
    textFS:SetPoint("RIGHT", timeFS, "LEFT", -4, 0)
    textFS:SetJustifyH("LEFT")
    textFS:SetWordWrap(false)
    cb.textFS = textFS

    cb:SetScript("OnUpdate", function(self)
        if self.isPreview then return end
        local now = GetTime()
        if self.casting then
            local elapsed = now - self.startTime
            if elapsed >= self.maxValue then
                self.casting = false
                self:Hide()
                return
            end
            self.bar:SetValue(elapsed)
            self.timeFS:SetText(string.format("%.1fs", math.max(0, self.maxValue - elapsed)))
            local bw = self.bar:GetWidth()
            self.spark:ClearAllPoints()
            self.spark:SetPoint("CENTER", self.bar, "LEFT", (elapsed / self.maxValue) * bw, 0)
        elseif self.channeling then
            local rem = self.endTime - now
            if rem <= 0 then
                self.channeling = false
                self:Hide()
                return
            end
            self.bar:SetValue(rem)
            self.timeFS:SetText(string.format("%.1fs", rem))
            local bw = self.bar:GetWidth()
            self.spark:ClearAllPoints()
            self.spark:SetPoint("CENTER", self.bar, "LEFT", (rem / self.maxValue) * bw, 0)
        else
            self:Hide()
        end
    end)

    cb:Hide()
    castbars[unit] = cb
    return cb
end

local function RefreshCastbar(cb)
    if not cb then return end
    local db = AkameUI.db.unitframes
    if not db.enabled then cb:Hide(); return end
    if (cb.unit == "player" and not db.castbarPlayer)
        or (cb.unit == "target" and not db.castbarTarget)
        or (cb.unit == "focus" and not db.castbarFocus)
    then
        cb:Hide()
        return
    end

    if previewActive then
        cb.isPreview = true
        cb.icon:SetTexture(cb.unit == "player" and "Interface\\Icons\\Spell_Holy_HolyBolt" or "Interface\\Icons\\Spell_Shadow_ShadowBolt")
        cb.bar:SetMinMaxValues(0, 2.5)
        cb.bar:SetValue(1.4)
        if cb.unit == "player" then
            cb.bar:SetStatusBarColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3])
            cb.textFS:SetText("Luz Sagrada")
            cb.shield:Hide()
        else
            local c = AkameUI.db.nameplates.colors.castInterruptible
            cb.bar:SetStatusBarColor(c[1], c[2], c[3])
            cb.textFS:SetText("Descarga de las Sombras [CORTAR]")
            cb.shield:Hide()
        end
        cb.timeFS:SetText("1.1s")
        cb:Show()
        return
    end

    cb.isPreview = false
    local u = cb.unit
    if not UnitExists(u) then
        cb.casting, cb.channeling = false, false
        cb:Hide()
        return
    end

    local name, _, text, texture, startTime, endTime, _, _, notInterruptible = UnitCastingInfo(u)
    local isChan = false
    if not name then
        name, _, text, texture, startTime, endTime, _, notInterruptible = UnitChannelInfo(u)
        isChan = (name ~= nil)
    end
    if not name or not startTime or not endTime then
        cb.casting, cb.channeling = false, false
        cb:Hide()
        return
    end

    cb.startTime = startTime / 1000
    cb.endTime = endTime / 1000
    cb.maxValue = math.max(0.1, cb.endTime - cb.startTime)
    cb.casting = not isChan
    cb.channeling = isChan

    cb.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    cb.bar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    cb.bar:SetMinMaxValues(0, cb.maxValue)

    if u == "player" then
        cb.bar:SetStatusBarColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3])
        cb.shield:Hide()
        cb.textFS:SetPoint("LEFT", cb.bar, "LEFT", 6, 0)
        cb.textFS:SetText(text or name)
        if cb.latency then
            if db.latencyBar then
                local _, _, lag = GetNetStats()
                local pct = math.min(0.35, ((lag or 0) / 1000) / cb.maxValue)
                cb.latency:SetWidth(math.max(1, cb.bar:GetWidth() * pct))
                cb.latency:Show()
            else
                cb.latency:Hide()
            end
        end
    else
        local npColors = AkameUI.db.nameplates.colors
        if notInterruptible then
            local uc = npColors.castUninterruptible
            cb.bar:SetStatusBarColor(uc[1], uc[2], uc[3])
            cb:SetBackdropBorderColor(0.45, 0.45, 0.50, 1)
            cb.shield:Show()
            cb.textFS:SetPoint("LEFT", cb.shield, "RIGHT", 4, 0)
            cb.textFS:SetText((text or name) .. " |cff9ca3af[INMUNE]|r")
        else
            local ic = npColors.castInterruptible
            cb.bar:SetStatusBarColor(ic[1], ic[2], ic[3])
            cb:SetBackdropBorderColor(ic[1], ic[2], ic[3], 1)
            cb.shield:Hide()
            cb.textFS:SetPoint("LEFT", cb.bar, "LEFT", 6, 0)
            cb.textFS:SetText((text or name) .. " |cfff59e0b[CORTAR]|r")
        end
    end
    cb:Show()
end

-------------------------------------------------------------------------------
-- Preview Toggle para Unlock Mode
-------------------------------------------------------------------------------
local function SetUnitFramesPreview(state)
    previewActive = state and true or false
    AkameUI.CombatQueue:Defer("uf_preview", function()
        for unit, f in pairs(frames) do
            if previewActive then
                UnregisterUnitWatch(f)
                f:Show()
                RefreshUnitFrame(f)
            else
                RegisterUnitWatch(f)
                if UnitExists(unit) then
                    f:Show()
                    RefreshUnitFrame(f)
                else
                    f:Hide()
                end
            end
        end
        for _, cb in pairs(castbars) do
            RefreshCastbar(cb)
        end
    end)
end

-------------------------------------------------------------------------------
-- Apply & Init
-------------------------------------------------------------------------------
function UF:Apply()
    local db = AkameUI.db and AkameUI.db.unitframes
    if not db or not db.enabled then return end

    AkameUI.CombatQueue:Defer("uf_apply", function()
        if frames.player then frames.player:SetSize(db.playerWidth or 220, db.playerHeight or 44) end
        if frames.target then frames.target:SetSize(db.targetWidth or 220, db.targetHeight or 44) end
        if frames.targettarget then frames.targettarget:SetSize(db.totWidth or 126, db.totHeight or 30) end
        if frames.focus then frames.focus:SetSize(db.focusWidth or 176, db.focusHeight or 36) end
        if frames.pet then frames.pet:SetSize(db.petWidth or 126, db.petHeight or 28) end
        for i = 1, 4 do
            local bf = frames["boss" .. i]
            if bf then bf:SetSize(db.bossWidth or 186, db.bossHeight or 36) end
        end
        if castbars.player then
            castbars.player:SetSize(db.castWidth or 250, db.castHeight or 24)
            castbars.player.iconWrap:SetSize(db.castHeight or 24, db.castHeight or 24)
        end
        if castbars.target then
            castbars.target:SetSize(db.targetCastWidth or 220, db.targetCastHeight or 20)
            castbars.target.iconWrap:SetSize(db.targetCastHeight or 20, db.targetCastHeight or 20)
        end
        if castbars.focus then
            castbars.focus:SetSize(176, 18)
            castbars.focus.iconWrap:SetSize(18, 18)
        end
    end)

    for _, f in pairs(frames) do
        RefreshUnitFrame(f)
    end
    for _, cb in pairs(castbars) do
        RefreshCastbar(cb)
    end
end

function UF:Init()
    local db = AkameUI.db.unitframes
    if not db.enabled then return end

    local p  = CreateUnitButton("AkameUF_Player", "player", { w = db.playerWidth, h = db.playerHeight, showPower = true, fontSize = 11 })
    local t  = CreateUnitButton("AkameUF_Target", "target", { w = db.targetWidth, h = db.targetHeight, showPower = true, portraitRight = true, hasAuras = true, fontSize = 11 })
    local tt = CreateUnitButton("AkameUF_TargetTarget", "targettarget", { w = db.totWidth, h = db.totHeight, showPower = false, noPortrait = true, compactText = true, fontSize = 10 })
    local fc = CreateUnitButton("AkameUF_Focus", "focus", { w = db.focusWidth, h = db.focusHeight, showPower = true, hasAuras = true, fontSize = 10 })
    local pt = CreateUnitButton("AkameUF_Pet", "pet", { w = db.petWidth, h = db.petHeight, showPower = true, noPortrait = true, compactText = true, fontSize = 10 })

    local bossHolder = CreateFrame("Frame", "AkameUF_BossContainer", UIParent)
    bossHolder:SetSize(db.bossWidth, (db.bossHeight + 10) * 4)
    for i = 1, 4 do
        local bf = CreateUnitButton("AkameUF_Boss" .. i, "boss" .. i, { w = db.bossWidth, h = db.bossHeight, showPower = true, noPortrait = true, fontSize = 10 })
        bf:SetParent(bossHolder)
        bf:ClearAllPoints()
        bf:SetPoint("TOPLEFT", bossHolder, "TOPLEFT", 0, -(i - 1) * (db.bossHeight + 10))
    end

    local pcb = CreateStandaloneCastbar("AkameUF_PlayerCastbar", "player", db.castWidth, db.castHeight)
    local tcb = CreateStandaloneCastbar("AkameUF_TargetCastbar", "target", db.targetCastWidth, db.targetCastHeight)
    local fcb = CreateStandaloneCastbar("AkameUF_FocusCastbar", "focus", 176, 18)

    AkameUI:RegisterMover({ key = "Player",     label = "Jugador (Player)",     frame = p,          width = 220, height = 44, defaultPoint = "CENTER", defaultX = -245, defaultY = -135, tab = "unitframes", onPreview = SetUnitFramesPreview })
    AkameUI:RegisterMover({ key = "Target",     label = "Objetivo (Target)",    frame = t,          width = 220, height = 44, defaultPoint = "CENTER", defaultX =  245, defaultY = -135, tab = "unitframes" })
    AkameUI:RegisterMover({ key = "ToT",        label = "Objetivo de Objetivo", frame = tt,         width = 126, height = 30, defaultPoint = "CENTER", defaultX =  395, defaultY = -142, tab = "unitframes" })
    AkameUI:RegisterMover({ key = "Focus",      label = "Foco (Focus)",         frame = fc,         width = 176, height = 36, defaultPoint = "CENTER", defaultX = -410, defaultY =   85, tab = "unitframes" })
    AkameUI:RegisterMover({ key = "Pet",        label = "Mascota (Pet)",        frame = pt,         width = 126, height = 28, defaultPoint = "CENTER", defaultX = -395, defaultY = -142, tab = "unitframes" })
    AkameUI:RegisterMover({ key = "Boss",       label = "Jefes (Boss 1-4)",     frame = bossHolder, width = 186, height = 160, defaultPoint = "RIGHT", defaultX =  -60, defaultY =  110, tab = "unitframes" })
    AkameUI:RegisterMover({ key = "PlayerCast", label = "Castbar Jugador",      frame = pcb,        width = 250, height = 24, defaultPoint = "CENTER", defaultX =    0, defaultY = -215, tab = "unitframes" })
    AkameUI:RegisterMover({ key = "TargetCast", label = "Castbar Objetivo",     frame = tcb,        width = 220, height = 20, defaultPoint = "CENTER", defaultX =  245, defaultY = -182, tab = "unitframes" })
    AkameUI:RegisterMover({ key = "FocusCast",  label = "Castbar Foco",         frame = fcb,        width = 176, height = 18, defaultPoint = "CENTER", defaultX = -410, defaultY =   48, tab = "unitframes" })

    -- Ticker ligero (0.2s) para ToT
    local totElapsed = 0
    local watcher = CreateFrame("Frame")
    watcher:SetScript("OnUpdate", function(_, elapsed)
        totElapsed = totElapsed + elapsed
        if totElapsed >= 0.20 then
            totElapsed = 0
            if not previewActive and frames.targettarget and UnitExists("targettarget") then
                RefreshUnitFrame(frames.targettarget)
            end
        end
    end)

    for _, ev in ipairs({
        "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
        "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_MANA", "UNIT_ENERGY", "UNIT_RAGE",
        "UNIT_RUNIC_POWER", "UNIT_DISPLAYPOWER", "UNIT_AURA", "UNIT_LEVEL",
        "UNIT_NAME_UPDATE", "UNIT_PET", "UNIT_THREAT_SITUATION_UPDATE",
        "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING",
        "RAID_TARGET_UPDATE",
        "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
        "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
        "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE",
        "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTIBLE",
        "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    }) do
        watcher:RegisterEvent(ev)
    end

    watcher:SetScript("OnEvent", function(_, event, unit)
        if previewActive then return end
        if event == "PLAYER_ENTERING_WORLD" or event == "RAID_TARGET_UPDATE" then
            for _, f in pairs(frames) do RefreshUnitFrame(f) end
            for _, cb in pairs(castbars) do RefreshCastbar(cb) end
        elseif event == "PLAYER_TARGET_CHANGED" then
            RefreshUnitFrame(frames.target)
            RefreshUnitFrame(frames.targettarget)
            RefreshCastbar(castbars.target)
        elseif event == "PLAYER_FOCUS_CHANGED" then
            RefreshUnitFrame(frames.focus)
            RefreshCastbar(castbars.focus)
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_UPDATE_RESTING" then
            RefreshUnitFrame(frames.player)
        elseif event:find("^UNIT_SPELLCAST") then
            if unit and castbars[unit] then
                RefreshCastbar(castbars[unit])
            end
        elseif unit and frames[unit] then
            if event == "UNIT_AURA" then
                UpdateUnitAuras(frames[unit])
            else
                RefreshUnitFrame(frames[unit])
            end
        end
    end)

    self:Apply()
end

AkameUI:RegisterModule("UnitFrames", UF)
