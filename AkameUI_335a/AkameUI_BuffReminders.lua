-------------------------------------------------------------------------------
-- AkameUI_BuffReminders.lua (v3.0.0 - Ellesmere Aura & Buff Reminders 3.3.5a)
-- Estilizado de Buffs/Debuffs del jugador + Recordatorios inteligentes de
-- buffs de clase faltantes (Sellos, Auras, Bendiciones, Intelecto, Entereza,
-- Fuego Interno, Marca Salvaje, Gritos, Escudos, Aspectos y Armaduras).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local BR = {}
local reminderHolder, buffMoverAnchor
local reminderIcons = {}
local isPreview = false

local CLASS_REMINDERS = {
    PALADIN = {
        { label = "Falta Sello",     icon = "Interface\\Icons\\Spell_Holy_RighteousnessAura", spellIds = { 21084, 20154, 20165, 20166, 20164, 53736, 31801, 20375 }, patterns = { "sello", "seal" } },
        { label = "Falta Bendicion", icon = "Interface\\Icons\\Spell_Holy_FistOfJustice",     spellIds = { 19740, 19742, 20217, 20911, 25782, 25894, 25898, 25899 }, patterns = { "bendici", "blessing" } },
        { label = "Falta Aura",      icon = "Interface\\Icons\\Spell_Holy_DevotionAura",      checkAuraForms = true },
    },
    PRIEST = {
        { label = "Falta Entereza",      icon = "Interface\\Icons\\Spell_Holy_WordFortitude", spellIds = { 1243, 21562 },  patterns = { "entereza", "fortitude" } },
        { label = "Falta Fuego Interno", icon = "Interface\\Icons\\Spell_Holy_InnerFire",     spellIds = { 588 },          patterns = { "fuego interno", "inner fire" } },
        { label = "Falta Espiritu",      icon = "Interface\\Icons\\Spell_Holy_DivineSpirit",  spellIds = { 14752, 27681 }, patterns = { "espiritu divino", "espíritu divino", "divine spirit", "prayer of spirit", "rezo de esp" } },
    },
    MAGE = {
        { label = "Falta Intelecto", icon = "Interface\\Icons\\Spell_Holy_MagicalSentry", spellIds = { 1459, 23028, 61024, 61316 }, patterns = { "intelecto", "intellect", "luminosidad", "brilliance" } },
        { label = "Falta Armadura",  icon = "Interface\\Icons\\Spell_Frost_FrostArmor02", spellIds = { 168, 7302, 6117, 30482 },    patterns = { "armadura", "armor" } },
    },
    DRUID = {
        { label = "Falta Marca Salvaje", icon = "Interface\\Icons\\Spell_Nature_Regeneration", spellIds = { 1126, 21849 }, patterns = { "salvaje", "wild" } },
    },
    WARRIOR = {
        { label = "Falta Grito", icon = "Interface\\Icons\\Ability_Warrior_BattleShout", spellIds = { 6673, 469 }, patterns = { "grito de batalla", "grito de orden", "battle shout", "commanding shout" } },
    },
    SHAMAN = {
        { label = "Falta Escudo", icon = "Interface\\Icons\\Spell_Nature_LightningShield", spellIds = { 324, 52127, 974 }, patterns = { "escudo de rel", "escudo de agua", "escudo de tierra", "lightning shield", "water shield", "earth shield" } },
    },
    WARLOCK = {
        { label = "Falta Armadura", icon = "Interface\\Icons\\Spell_Shadow_FelArmour", spellIds = { 687, 706, 28176 }, patterns = { "armadura", "piel de demonio", "armor", "demon skin" } },
    },
    HUNTER = {
        { label = "Falta Aspecto", icon = "Interface\\Icons\\Spell_Nature_RavenForm", spellIds = { 13165, 13163, 5118, 13159, 20043, 34074, 61846 }, patterns = { "aspecto", "aspect" } },
    },
    DEATHKNIGHT = {
        { label = "Falta Cuerno Invierno", icon = "Interface\\Icons\\INV_Misc_Horn_02", spellIds = { 57330 }, patterns = { "cuerno de invierno", "horn of winter", "fuerza de tierra", "strength of earth" } },
    },
}

local function HasAnyBuffMatch(patterns)
    for i = 1, 40 do
        local name = UnitBuff("player", i)
        if not name then break end
        local low = name:lower()
        for _, p in ipairs(patterns) do
            if low:find(p, 1, true) then return true end
        end
    end
    return false
end

local function SkinSingleAuraButton(btnName, index)
    local btn = _G[btnName .. index]
    if not btn or btn._akameSkinned then return end
    btn._akameSkinned = true

    local icon = _G[btnName .. index .. "Icon"]
    if icon then
        AkameUI:SkinIcon(icon)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    end

    local border = _G[btnName .. index .. "Border"]
    if border then border:SetAlpha(0) end

    local bg = CreateFrame("Frame", nil, btn)
    bg:SetAllPoints(btn)
    bg:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
    AkameUI:CreateBackdrop(bg, AkameUI.Colors.bg, btnName:find("Debuff") and AkameUI.Colors.danger or AkameUI.Colors.border, 1)

    local dur = _G[btnName .. index .. "Duration"]
    if dur then
        AkameUI:SetFont(dur, 9.5, "OUTLINE", false)
    end
end

local function SkinBlizzardPlayerAuras()
    if not (AkameUI.db and AkameUI.db.buffreminders and AkameUI.db.buffreminders.skinPlayerAuras) then return end
    for i = 1, BUFF_MAX_DISPLAY or 32 do SkinSingleAuraButton("BuffButton", i) end
    for i = 1, DEBUFF_MAX_DISPLAY or 16 do SkinSingleAuraButton("DebuffButton", i) end
    for i = 1, 2 do SkinSingleAuraButton("TempEnchant", i) end
end

local function EnsureReminderWidget(idx, size)
    local w = reminderIcons[idx]
    if not w then
        w = CreateFrame("Frame", nil, reminderHolder)
        AkameUI:CreateBackdrop(w, AkameUI.Colors.bg, AkameUI.Colors.warning, 1)
        local ic = w:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 1, -1)
        ic:SetPoint("BOTTOMRIGHT", -1, 1)
        AkameUI:SkinIcon(ic)
        w.icon = ic

        local lbl = w:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 9.5, "OUTLINE", true)
        lbl:SetPoint("TOP", w, "BOTTOM", 0, -2)
        lbl:SetTextColor(1, 0.82, 0.22)
        w.lbl = lbl
        reminderIcons[idx] = w
    end
    w:SetSize(size, size)
    return w
end

local function UpdateReminders()
    if not reminderHolder then return end
    local db = AkameUI.db.buffreminders
    if not db.enabled or not db.showReminders then
        reminderHolder:Hide()
        return
    end

    if not isPreview then
        if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
            reminderHolder:Hide()
            return
        end
        if db.hideInCombat ~= false and UnitAffectingCombat("player") then
            reminderHolder:Hide()
            return
        end
        if db.onlyInCombatGroup and not UnitAffectingCombat("player") and GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0 then
            reminderHolder:Hide()
            return
        end
    end

    local missing = {}
    if isPreview then
        missing = {
            { label = "Falta Sello", icon = "Interface\\Icons\\Spell_Holy_RighteousnessAura" },
            { label = "Falta Bendicion", icon = "Interface\\Icons\\Spell_Holy_FistOfJustice" },
        }
    else
        local _, cls = UnitClass("player")
        local checks = cls and CLASS_REMINDERS[cls]
        if checks then
            for _, rule in ipairs(checks) do
                if rule.checkAuraForms then
                    local numForms = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
                    if numForms > 0 and (GetShapeshiftForm() or 0) == 0 then
                        table.insert(missing, rule)
                    end
                elseif rule.spellIds then
                    local knows, learned = AkameUI:PlayerKnowsAnySpell(rule.spellIds)
                    if knows and not HasAnyBuffMatch(rule.patterns) then
                        table.insert(missing, {
                            label = rule.label,
                            icon = (learned and learned.icon) or rule.icon,
                        })
                    end
                end
            end
        end
    end

    if #missing == 0 then
        reminderHolder:Hide()
        return
    end

    local size = db.reminderSize or 36
    local gap = 64
    local totalW = #missing * size + (#missing - 1) * gap
    reminderHolder:SetSize(totalW, size + 16)
    reminderHolder:Show()

    for i, m in ipairs(missing) do
        local w = EnsureReminderWidget(i, size)
        w:ClearAllPoints()
        w:SetPoint("TOPLEFT", reminderHolder, "TOPLEFT", (i - 1) * (size + gap), 0)
        w.icon:SetTexture(m.icon)
        w.lbl:SetText(m.label)
        w:Show()
    end
    for i = #missing + 1, #reminderIcons do reminderIcons[i]:Hide() end
end

local isReanchoringBuffs = false
local function ReanchorBlizzardBuffs()
    if not (buffMoverAnchor and BuffFrame and AkameUI.db and AkameUI.db.buffreminders and AkameUI.db.buffreminders.enabled) then return end
    if InCombatLockdown() or isReanchoringBuffs then return end
    isReanchoringBuffs = true
    BuffFrame:ClearAllPoints()
    BuffFrame:SetPoint("TOPRIGHT", buffMoverAnchor, "TOPRIGHT", 0, 0)
    if ConsolidatedBuffs then
        ConsolidatedBuffs:ClearAllPoints()
        ConsolidatedBuffs:SetPoint("TOPRIGHT", buffMoverAnchor, "TOPRIGHT", 0, 0)
    end
    if TemporaryEnchantFrame then
        TemporaryEnchantFrame:ClearAllPoints()
        TemporaryEnchantFrame:SetPoint("TOPRIGHT", buffMoverAnchor, "TOPRIGHT", 0, 0)
    end
    isReanchoringBuffs = false
end

function BR:Apply()
    SkinBlizzardPlayerAuras()
    UpdateReminders()
    AkameUI.CombatQueue:Defer("buff_anchor", ReanchorBlizzardBuffs)
end

function BR:Init()
    reminderHolder = CreateFrame("Frame", "AkameUI_BuffReminders", UIParent)
    reminderHolder:SetSize(100, 50)

    buffMoverAnchor = CreateFrame("Frame", "AkameUI_PlayerBuffsAnchor", UIParent)
    buffMoverAnchor:SetSize(220, 68)

    if BuffFrame_Update then
        hooksecurefunc("BuffFrame_Update", function()
            SkinBlizzardPlayerAuras()
            ReanchorBlizzardBuffs()
        end)
    end
    if BuffFrame_UpdateAllBuffAnchors then
        hooksecurefunc("BuffFrame_UpdateAllBuffAnchors", ReanchorBlizzardBuffs)
    end
    if UIParent_ManageFramePositions then
        hooksecurefunc("UIParent_ManageFramePositions", ReanchorBlizzardBuffs)
    end
    if BuffFrame then
        hooksecurefunc(BuffFrame, "SetPoint", function()
            if not isReanchoringBuffs then
                ReanchorBlizzardBuffs()
            end
        end)
    end

    AkameUI:RegisterMover({
        key = "BuffReminders",
        label = "Avisos de Buffs Faltantes",
        frame = reminderHolder,
        width = 140,
        height = 52,
        defaultPoint = "CENTER",
        defaultX = 0,
        defaultY = 135,
        tab = "buffreminders",
        onPreview = function(on)
            isPreview = on and true or false
            BR:Apply()
        end,
    })

    AkameUI:RegisterMover({
        key = "PlayerBuffs",
        label = "Buffs / Debuffs Jugador",
        frame = buffMoverAnchor,
        width = 220,
        height = 68,
        defaultPoint = "TOPRIGHT",
        defaultX = -188,
        defaultY = -14,
        tab = "buffreminders",
        onMove = function() BR:Apply() end,
    })

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("UNIT_AURA")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("PARTY_MEMBERS_CHANGED")
    ev:RegisterEvent("SPELLS_CHANGED")
    ev:RegisterEvent("LEARNED_SPELL_IN_TAB")
    ev:SetScript("OnEvent", function(_, event, unit)
        if event == "UNIT_AURA" and unit ~= "player" then return end
        UpdateReminders()
    end)

    self:Apply()
end

AkameUI:RegisterModule("BuffReminders", BR)
