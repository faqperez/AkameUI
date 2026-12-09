-------------------------------------------------------------------------------
-- AkameUI_Cooldowns.lua
-- Integrated Cooldown Manager (CDM / WeakAuras-style) for WoW 3.3.5a (30300).
-- Displays up to 8 large icons (34x34) above the Castbar, scanning the player's
-- spellbook every 0.2s for active cooldowns (> 1.5s and < 300s).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local CD = {}
local barFrame = nil
local iconSlots = {}
local previewMode = false
local MAX_SLOTS = 8

-------------------------------------------------------------------------------
-- Format remaining cooldown time cleanly
-------------------------------------------------------------------------------
local function FormatRemaining(rem)
    if rem >= 60 then
        return string.format("%dm", math.ceil(rem / 60))
    elseif rem >= 5 then
        return string.format("%d", math.ceil(rem))
    else
        return string.format("%.1f", rem)
    end
end

-------------------------------------------------------------------------------
-- Create the Cooldown Bar container and up to 8 icon slots
-------------------------------------------------------------------------------
local function CreateCooldownBar()
    if barFrame then return barFrame end

    local f = CreateFrame("Frame", "AkameUI_CooldownBar", UIParent)
    f:SetWidth(320)
    f:SetHeight(38)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, -125)
    f:SetFrameStrata("MEDIUM")

    for i = 1, MAX_SLOTS do
        local slot = CreateFrame("Frame", "AkameUI_CooldownIcon" .. i, f)
        slot:SetWidth(34)
        slot:SetHeight(34)
        AkameUI:CreateBackdrop(slot, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

        local tex = slot:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        slot._icon = tex

        -- Subtle dark veil so the big countdown text is always crisp
        local shade = AkameUI:CreateSolidTexture(slot, "OVERLAY", 0.02, 0.02, 0.04, 0.48)
        shade:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
        shade:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
        slot._shade = shade

        local textLayer = CreateFrame("Frame", nil, slot)
        textLayer:SetAllPoints(slot)
        textLayer:SetFrameLevel(slot:GetFrameLevel() + 3)

        local cdText = textLayer:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(cdText, 15, "OUTLINE", true)
        cdText:SetPoint("CENTER", textLayer, "CENTER", 0, 0)
        cdText:SetTextColor(1, 1, 1, 1)
        slot._text = cdText

        slot:Hide()
        iconSlots[i] = slot
    end

    barFrame = f
    CD.frame = f
    return f
end

-------------------------------------------------------------------------------
-- Layout active cooldowns centered inside AkameUI_CooldownBar
-------------------------------------------------------------------------------
local function RenderCooldowns(list)
    if not barFrame then return end
    local db = AkameUI.db and AkameUI.db.cooldowns
    local size = (db and db.iconSize) or 34
    local spacing = (db and db.spacing) or 6
    local maxIcons = (db and db.maxIcons) or MAX_SLOTS
    if maxIcons > MAX_SLOTS then maxIcons = MAX_SLOTS end

    local count = #list
    if count > maxIcons then count = maxIcons end

    local totalW = (count > 0) and ((count * size) + ((count - 1) * spacing)) or (size * 4)
    if not InCombatLockdown() then
        barFrame:SetWidth(math.max(totalW, 180))
        barFrame:SetHeight(size + 4)
    end

    local startX = -((totalW - size) / 2)

    for i = 1, MAX_SLOTS do
        local slot = iconSlots[i]
        if i <= count then
            local entry = list[i]
            slot:SetWidth(size)
            slot:SetHeight(size)
            slot:ClearAllPoints()
            slot:SetPoint("CENTER", barFrame, "CENTER", startX + ((i - 1) * (size + spacing)), 0)

            slot._icon:SetTexture(entry.texture)
            slot._text:SetText(FormatRemaining(entry.remaining))

            if entry.remaining <= 3 then
                slot._text:SetTextColor(0.95, 0.25, 0.25, 1)
                slot:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
            elseif entry.remaining <= 8 then
                slot._text:SetTextColor(0.96, 0.80, 0.20, 1)
                slot:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            else
                slot._text:SetTextColor(1, 1, 1, 1)
                slot:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            end

            slot:Show()
        else
            slot:Hide()
        end
    end
end

-------------------------------------------------------------------------------
-- Scan player's WotLK 3.3.5a spellbook for active cooldowns (> 1.5s & < 300s)
-------------------------------------------------------------------------------
local function ScanSpellbookCooldowns()
    if previewMode then
        RenderCooldowns({
            { texture = "Interface\\Icons\\Spell_Holy_PowerInfusion", remaining = 2.4 },
            { texture = "Interface\\Icons\\Ability_Warrior_ShieldWall", remaining = 12.0 },
            { texture = "Interface\\Icons\\Spell_Fire_FlameBolt", remaining = 28.0 },
            { texture = "Interface\\Icons\\Spell_Nature_BloodLust", remaining = 145.0 },
        })
        return
    end

    local db = AkameUI.db and AkameUI.db.cooldowns
    if not db or not db.enabled then
        RenderCooldowns({})
        return
    end

    local now = GetTime()
    local active = {}
    local seen = {}
    local numTabs = GetNumSpellTabs() or 0

    for tab = 1, numTabs do
        local _, _, offset, numSpells = GetSpellTabInfo(tab)
        if offset and numSpells then
            for i = 1, numSpells do
                local slot = offset + i
                local spellName = GetSpellName(slot, BOOKTYPE_SPELL)
                if spellName and not seen[spellName] then
                    local start, duration, enabled = GetSpellCooldown(slot, BOOKTYPE_SPELL)
                    if enabled == 1 and start and start > 0 and duration and duration > 1.5 and duration < 300 then
                        local rem = (start + duration) - now
                        if rem > 0.1 then
                            local tex = GetSpellTexture(slot, BOOKTYPE_SPELL)
                            if tex then
                                seen[spellName] = true
                                table.insert(active, {
                                    name = spellName,
                                    texture = tex,
                                    remaining = rem,
                                })
                            end
                        end
                    end
                end
            end
        end
    end

    table.sort(active, function(a, b)
        return a.remaining < b.remaining
    end)

    RenderCooldowns(active)
end

-------------------------------------------------------------------------------
-- EditMode Preview Toggle
-------------------------------------------------------------------------------
function CD:SetPreviewMode(state)
    previewMode = state and true or false
    ScanSpellbookCooldowns()
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function CD:Apply()
    local f = CreateCooldownBar()
    if not AkameUI.db or not AkameUI.db.cooldowns then return end

    if AkameUI.db.cooldowns.enabled then
        f:Show()
        local savedPos = AkameUI.db.positions and AkameUI.db.positions["Cooldowns"]
        if not InCombatLockdown() then
            f:ClearAllPoints()
            if savedPos and savedPos.point then
                f:SetPoint(savedPos.point, UIParent, savedPos.point, savedPos.x or 0, savedPos.y or 0)
            else
                local castY = (AkameUI.db.castbar and AkameUI.db.castbar.posY) or -175
                f:SetPoint("CENTER", UIParent, "CENTER", 0, castY + 50)
            end
        end
        ScanSpellbookCooldowns()
    else
        f:Hide()
    end
end

function CD:Init()
    local f = CreateCooldownBar()
    self:Apply()

    local elapsedAcc = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        elapsedAcc = elapsedAcc + elapsed
        if elapsedAcc < 0.2 then return end
        elapsedAcc = 0
        ScanSpellbookCooldowns()
    end)
end

AkameUI:RegisterModule("Cooldowns", CD)
