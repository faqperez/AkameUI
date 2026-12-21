-------------------------------------------------------------------------------
-- AkameUI_Cooldowns.lua (v3.0.0 - Ellesmere Cooldown Manager & Kick Tracker)
-- Barra central dinamica de Cooldowns + Trinkets + Ventana de seguimiento de
-- Cortes de Cast (Interrupts/Kicks) propios y del grupo en tiempo real.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local CD = {}
local cdBar, kickFrame
local cdIcons = {}
local kickRows = {}
local activeKicks = {}
local isPreview = false

-- Hechizos de Corte reales (Interrupts) de WotLK 3.3.5a y su CD base en segundos
local INTERRUPT_SPELLS = {
    [1766]  = { cd = 10, icon = "Interface\\Icons\\Ability_Kick",                 name = "Patada" },
    [6552]  = { cd = 10, icon = "Interface\\Icons\\INV_Gauntlets_04",             name = "Zurrar" },
    [72]    = { cd = 12, icon = "Interface\\Icons\\Ability_Warrior_ShieldBash",   name = "Azote escudo" },
    [47528] = { cd = 10, icon = "Interface\\Icons\\Spell_DeathKnight_MindFreeze", name = "Helada mental" },
    [2139]  = { cd = 24, icon = "Interface\\Icons\\Spell_Frost_IceShock",         name = "Contrahechizo" },
    [57994] = { cd =  6, icon = "Interface\\Icons\\Spell_Nature_Cyclone",         name = "Corte viento" },
    [34490] = { cd = 20, icon = "Interface\\Icons\\Ability_TheBlackArrow",        name = "Disparo silen." },
    [16979] = { cd = 15, icon = "Interface\\Icons\\Ability_Hunter_Pet_Bear",      name = "Carga feral" },
    [19647] = { cd = 24, icon = "Interface\\Icons\\Spell_Shadow_MindRot",         name = "Bloqueo hech." },
    [19244] = { cd = 24, icon = "Interface\\Icons\\Spell_Shadow_MindRot",         name = "Bloqueo hech." },
    [15487] = { cd = 45, icon = "Interface\\Icons\\Spell_Shadow_ImpPhaseShift",   name = "Silencio" },
    [853]   = { cd = 60, icon = "Interface\\Icons\\Spell_Holy_SealOfMight",       name = "Martillo just.", isStun = true },
    [5588]  = { cd = 60, icon = "Interface\\Icons\\Spell_Holy_SealOfMight",       name = "Martillo just.", isStun = true },
    [5589]  = { cd = 60, icon = "Interface\\Icons\\Spell_Holy_SealOfMight",       name = "Martillo just.", isStun = true },
    [10308] = { cd = 60, icon = "Interface\\Icons\\Spell_Holy_SealOfMight",       name = "Martillo just.", isStun = true },
}

local TRUE_PLAYER_KICK_ORDER = { 57994, 1766, 6552, 72, 47528, 2139, 34490, 16979, 19647, 19244, 15487 }
local STUN_PLAYER_KICK_ORDER = { 10308, 5589, 5588, 853 }

local PARTY_TRUE_KICK = {
    ROGUE       = { id = 1766,  minLvl = 12 },
    WARRIOR     = { id = 6552,  minLvl = 12 },
    DEATHKNIGHT = { id = 47528, minLvl = 57 },
    MAGE        = { id = 2139,  minLvl = 24 },
    SHAMAN      = { id = 57994, minLvl = 16 },
}

local function GetPlayerLearnedKick(includeStuns)
    for _, spId in ipairs(TRUE_PLAYER_KICK_ORDER) do
        local knows, rec = AkameUI:PlayerKnowsSpell(spId)
        if knows then
            return spId, rec
        end
    end
    if includeStuns then
        for _, spId in ipairs(STUN_PLAYER_KICK_ORDER) do
            local knows, rec = AkameUI:PlayerKnowsSpell(spId)
            if knows then
                return spId, rec
            end
        end
    end
    return nil, nil
end

local function CreateCDIcon(parent, size)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)
    AkameUI:CreateBackdrop(f, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", -1, 1)
    AkameUI:SkinIcon(tex)
    f.icon = tex

    local spiral = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    spiral:SetAllPoints(tex)
    f.spiral = spiral

    local tfs = f:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(tfs, 11, "OUTLINE", true)
    tfs:SetPoint("CENTER", 0, 0)
    f.timeFS = tfs

    f:Hide()
    return f
end

local function UpdateCooldownBar()
    if not cdBar then return end
    local db = AkameUI.db.cooldowns
    if not db.enabled then cdBar:Hide(); return end
    cdBar:Show()

    local size = db.iconSize or 34
    local maxIcons = db.maxIcons or 8
    local gap = 4
    local list = {}

    if isPreview then
        list = {
            { icon = "Interface\\Icons\\Spell_Holy_AvengersShield", rem = 4.2, dur = 15, start = GetTime() - 10.8 },
            { icon = "Interface\\Icons\\Spell_Holy_DivineShield",   rem = 142, dur = 300, start = GetTime() - 158 },
            { icon = "Interface\\Icons\\Spell_Holy_SealOfMight",    rem = 18,  dur = 60, start = GetTime() - 42 },
        }
    else
        local now = GetTime()
        local seen = {}
        local tabs = GetNumSpellTabs() or 0
        for tab = 1, tabs do
            local _, _, offset, numSpells = GetSpellTabInfo(tab)
            for s = offset + 1, offset + numSpells do
                local sName = GetSpellName(s, BOOKTYPE_SPELL)
                if sName and not seen[sName] then
                    seen[sName] = true
                    local start, dur, en = GetSpellCooldown(s, BOOKTYPE_SPELL)
                    if en == 1 and start and start > 0 and dur and dur > 2.0 and dur <= 900 then
                        local rem = (start + dur) - now
                        if rem > 0.2 then
                            table.insert(list, {
                                icon = GetSpellTexture(s, BOOKTYPE_SPELL),
                                rem = rem,
                                dur = dur,
                                start = start,
                            })
                        end
                    end
                end
            end
        end

        if db.showTrinkets then
            for _, slot in ipairs({ 13, 14 }) do
                local start, dur, en = GetInventoryItemCooldown("player", slot)
                if en == 1 and start and start > 0 and dur and dur > 2.0 then
                    local rem = (start + dur) - now
                    if rem > 0.2 then
                        table.insert(list, {
                            icon = GetInventoryItemTexture("player", slot),
                            rem = rem,
                            dur = dur,
                            start = start,
                        })
                    end
                end
            end
        end
        table.sort(list, function(a, b) return a.rem < b.rem end)
    end

    local count = math.min(maxIcons, #list)
    local totalW = count > 0 and (count * size + (count - 1) * gap) or (size * 3 + gap * 2)
    cdBar:SetSize(totalW, size)

    local startX = -totalW / 2 + size / 2
    for i = 1, count do
        local item = list[i]
        local ic = cdIcons[i] or CreateCDIcon(cdBar, size)
        cdIcons[i] = ic
        ic:SetSize(size, size)
        ic:ClearAllPoints()
        ic:SetPoint("CENTER", cdBar, "CENTER", startX + (i - 1) * (size + gap), 0)
        ic.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        CooldownFrame_SetTimer(ic.spiral, item.start, item.dur, 1)
        ic.timeFS:SetText(AkameUI:FormatTime(item.rem))
        if db.procGlow and item.rem <= 3.0 then
            ic:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        else
            ic:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        end
        ic:Show()
    end
    for i = count + 1, #cdIcons do cdIcons[i]:Hide() end
end

local function EnsureKickRow(idx, w)
    local r = kickRows[idx]
    if not r then
        r = CreateFrame("Frame", nil, kickFrame)
        r:SetHeight(18)
        local ic = r:CreateTexture(nil, "ARTWORK")
        ic:SetSize(16, 16)
        ic:SetPoint("LEFT", 2, 0)
        AkameUI:SkinIcon(ic)
        r.icon = ic

        local bar = CreateFrame("StatusBar", nil, r)
        bar:SetPoint("TOPLEFT", ic, "TOPRIGHT", 3, -1)
        bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -2, 1)
        bar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
        local bg = AkameUI:CreateSolidTexture(bar, "BACKGROUND", 0.05, 0.05, 0.08, 0.92)
        bg:SetAllPoints(bar)
        r.bar = bar

        local nfs = bar:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(nfs, 9.5, "OUTLINE", true)
        nfs:SetPoint("LEFT", 4, 0)
        r.nameFS = nfs

        local tfs = bar:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(tfs, 9.5, "OUTLINE", false)
        tfs:SetPoint("RIGHT", -4, 0)
        r.timeFS = tfs

        kickRows[idx] = r
    end
    r:SetWidth(w - 8)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", kickFrame, "TOPLEFT", 4, -22 - (idx - 1) * 20)
    r.bar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    return r
end

local function UpdateKickTracker()
    if not kickFrame then return end
    local db = AkameUI.db.cooldowns
    if not db.enabled or not db.kickTrackerEnabled then
        kickFrame:Hide()
        return
    end

    local entries = {}
    local now = GetTime()

    if isPreview then
        entries = {
            { player = UnitName("player") or "Vermupala", class = select(2, UnitClass("player")) or "SHAMAN", spellId = 57994, exp = 0, cd = 6 },
            { player = "Shadowrogue", class = "ROGUE", spellId = 1766, exp = now + 5.4, cd = 10 },
            { player = "Arthasdk", class = "DEATHKNIGHT", spellId = 47528, exp = 0, cd = 10 },
        }
    else
        local inGroup = (GetNumPartyMembers() or 0) > 0 or (GetNumRaidMembers() or 0) > 0
        local inCombat = UnitAffectingCombat("player") and true or false
        local mode = db.kickShowMode or "combat_group"
        if mode == "group" and not inGroup then
            kickFrame:Hide()
            return
        elseif mode == "combat_group" and not inGroup and not inCombat then
            kickFrame:Hide()
            return
        end

        -- 1. Jugador propio: SOLO aparece si realmente tiene aprendido el skill de corte en su Libro de Hechizos
        local mySpId, myLearned = GetPlayerLearnedKick(db.kickIncludeStuns)
        if mySpId and INTERRUPT_SPELLS[mySpId] then
            local uname = UnitName("player") or "Jugador"
            local _, cls = UnitClass("player")
            local expTime = 0
            local cdTotal = INTERRUPT_SPELLS[mySpId].cd
            if myLearned and myLearned.name then
                local st, dur = GetSpellCooldown(myLearned.name)
                if st and st > 0 and dur and dur > 1.6 then
                    expTime = st + dur
                    cdTotal = dur
                end
            end
            local rec = activeKicks[uname]
            if expTime == 0 and rec and rec.exp > now then
                expTime = rec.exp
            end
            table.insert(entries, {
                player = uname,
                class = cls,
                spellId = mySpId,
                exp = expTime,
                cd = cdTotal,
            })
        end

        -- 2. Miembros de Grupo: mostrar quienes usaron un corte real o clases con corte de nivel suficiente
        for i = 1, GetNumPartyMembers() or 0 do
            local u = "party" .. i
            if UnitExists(u) then
                local uname = UnitName(u)
                local _, cls = UnitClass(u)
                local ulvl = UnitLevel(u) or 1
                local rec = uname and activeKicks[uname]
                local spId = rec and rec.spellId
                if not spId and cls and PARTY_TRUE_KICK[cls] and ulvl >= PARTY_TRUE_KICK[cls].minLvl then
                    spId = PARTY_TRUE_KICK[cls].id
                end
                if spId and INTERRUPT_SPELLS[spId] and (not INTERRUPT_SPELLS[spId].isStun or db.kickIncludeStuns) then
                    table.insert(entries, {
                        player = uname,
                        class = cls,
                        spellId = spId,
                        exp = rec and rec.exp or 0,
                        cd = INTERRUPT_SPELLS[spId].cd,
                    })
                end
            end
        end
    end

    if #entries == 0 then
        kickFrame:Hide()
        return
    end

    local w = db.kickWidth or 175
    kickFrame:SetSize(w, 26 + #entries * 20)
    kickFrame:Show()

    for i, e in ipairs(entries) do
        local r = EnsureKickRow(i, w)
        local meta = INTERRUPT_SPELLS[e.spellId]
        r.icon:SetTexture(meta.icon)
        local c = e.class and RAID_CLASS_COLORS[e.class] or { r = 0.2, g = 0.75, b = 0.4 }
        local rem = e.exp > now and (e.exp - now) or 0
        if rem > 0 then
            r.bar:SetMinMaxValues(0, e.cd)
            r.bar:SetValue(e.cd - rem)
            r.bar:SetStatusBarColor(c.r * 0.55, c.g * 0.55, c.b * 0.55)
            r.timeFS:SetText(string.format("%.1fs", rem))
        else
            r.bar:SetMinMaxValues(0, 1)
            r.bar:SetValue(1)
            r.bar:SetStatusBarColor(c.r, c.g, c.b)
            r.timeFS:SetText("|cff22c55eLISTO|r")
        end
        r.nameFS:SetText(e.player)
        r:Show()
    end
    for i = #entries + 1, #kickRows do kickRows[i]:Hide() end
end

function CD:Apply()
    UpdateCooldownBar()
    UpdateKickTracker()
end

function CD:Init()
    cdBar = CreateFrame("Frame", "AkameUI_CooldownBar", UIParent)
    cdBar:SetSize(160, 34)

    kickFrame = CreateFrame("Frame", "AkameUI_KickTracker", UIParent)
    kickFrame:SetSize(175, 86)
    AkameUI:CreateBackdrop(kickFrame, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    local hdr = AkameUI:CreateSolidTexture(kickFrame, "ARTWORK", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.85)
    hdr:SetPoint("TOPLEFT", 1, -1)
    hdr:SetPoint("TOPRIGHT", -1, -1)
    hdr:SetHeight(1)
    local title = kickFrame:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(title, 9.5, "OUTLINE", true)
    title:SetPoint("TOPLEFT", 6, -5)
    title:SetText("CORTES (INTERRUPTS)")

    AkameUI:RegisterMover({
        key = "Cooldowns",
        label = "Gestor Cooldowns",
        frame = cdBar,
        width = 220,
        height = 36,
        defaultPoint = "CENTER",
        defaultX = 0,
        defaultY = -125,
        tab = "cooldowns",
        onPreview = function(on)
            isPreview = on and true or false
            CD:Apply()
        end,
    })

    AkameUI:RegisterMover({
        key = "KickTracker",
        label = "Monitor de Cortes",
        frame = kickFrame,
        width = 175,
        height = 86,
        defaultPoint = "LEFT",
        defaultX = 24,
        defaultY = 40,
        tab = "cooldowns",
    })

    local acc = 0
    local ev = CreateFrame("Frame")
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc >= 0.15 then
            acc = 0
            UpdateCooldownBar()
            UpdateKickTracker()
        end
    end)

    ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    ev:SetScript("OnEvent", function(_, _, _, subEvent, _, srcName, _, _, _, _, spellId)
        if subEvent == "SPELL_CAST_SUCCESS" and srcName and spellId and INTERRUPT_SPELLS[spellId] then
            activeKicks[srcName] = {
                spellId = spellId,
                exp = GetTime() + INTERRUPT_SPELLS[spellId].cd,
            }
        end
    end)

    self:Apply()
end

AkameUI:RegisterModule("Cooldowns", CD)
