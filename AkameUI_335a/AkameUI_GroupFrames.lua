-------------------------------------------------------------------------------
-- AkameUI_GroupFrames.lua (v3.0.0 - Standalone Party & Raid Frames 3.3.5a)
-- Marcos independientes para Grupo (1-4) y Banda (1-40) con roles, rango 40m,
-- resaltado de debuffs disipables y Modo Vista Previa en Vivo aun estando solo.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local GF = {}
local partyHolder, raidHolder
local partyButtons = {}
local raidButtons = {}
local unlockPreview = false

local MOCK_PARTY = {
    { name = "Arthas",   class = "DEATHKNIGHT", role = "TANK",   hp = 42500, max = 45000, debuff = nil },
    { name = "Whitemane",class = "PRIEST",      role = "HEALER", hp = 24000, max = 24000, debuff = nil },
    { name = "Jaina",    class = "MAGE",        role = "DAMAGER",hp = 16200, max = 21500, debuff = "Magic" },
    { name = "Sylvanas", class = "HUNTER",      role = "DAMAGER",hp = 23100, max = 23100, debuff = nil },
}

local DISPEL_COLORS = {
    Magic   = { 0.20, 0.62, 1.00 },
    Curse   = { 0.68, 0.20, 1.00 },
    Disease = { 0.68, 0.45, 0.14 },
    Poison  = { 0.14, 0.80, 0.25 },
}

local function GetRoleTex(role)
    if role == "TANK" then return AkameUI.Media.ROLE_TANK end
    if role == "HEALER" then return AkameUI.Media.ROLE_HEALER end
    if role == "DAMAGER" then return AkameUI.Media.ROLE_DPS end
    return nil
end

local function CreateMemberButton(globalName, parent, unit, isRaid)
    local b = CreateFrame("Button", globalName, parent, "SecureUnitButtonTemplate")
    b.unit = unit
    b.isRaid = isRaid
    b:SetAttribute("unit", unit)
    b:SetAttribute("*type1", "target")
    b:SetAttribute("*type2", "menu")
    b:RegisterForClicks("AnyUp")
    b.menu = function(self)
        local id = self.unit:match("^party(%d)$")
        if id and _G["PartyMemberFrame" .. id .. "DropDown"] then
            ToggleDropDownMenu(1, nil, _G["PartyMemberFrame" .. id .. "DropDown"], self, 0, 0)
        end
    end

    AkameUI:CreateBackdrop(b, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local hp = CreateFrame("StatusBar", nil, b)
    hp:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local hpBg = AkameUI:CreateSolidTexture(hp, "BACKGROUND", AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.94)
    hpBg:SetAllPoints(hp)
    b.hp = hp

    local mp = CreateFrame("StatusBar", nil, b)
    mp:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local mpBg = AkameUI:CreateSolidTexture(mp, "BACKGROUND", 0.03, 0.03, 0.05, 0.95)
    mpBg:SetAllPoints(mp)
    b.mp = mp

    local ov = CreateFrame("Frame", nil, hp)
    ov:SetAllPoints(hp)
    ov:SetFrameLevel(hp:GetFrameLevel() + 2)

    local roleIcon = ov:CreateTexture(nil, "OVERLAY")
    roleIcon:SetSize(12, 12)
    roleIcon:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -4)
    roleIcon:Hide()
    b.roleIcon = roleIcon

    local nameFS = ov:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(nameFS, isRaid and 10 or 10.5, "OUTLINE", true)
    nameFS:SetPoint("LEFT", ov, "LEFT", isRaid and 4 or 18, isRaid and 4 or 0)
    nameFS:SetPoint("RIGHT", ov, "RIGHT", -4, isRaid and 4 or 0)
    nameFS:SetJustifyH(isRaid and "CENTER" or "LEFT")
    nameFS:SetWordWrap(false)
    b.nameFS = nameFS

    local statusFS = ov:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(statusFS, isRaid and 9 or 9.5, "OUTLINE", false)
    if isRaid then
        statusFS:SetPoint("BOTTOM", ov, "BOTTOM", 0, 2)
    else
        statusFS:SetPoint("RIGHT", ov, "RIGHT", -5, 0)
    end
    b.statusFS = statusFS

    local debuffTex = ov:CreateTexture(nil, "OVERLAY")
    debuffTex:SetSize(14, 14)
    debuffTex:SetPoint("TOPRIGHT", b, "TOPRIGHT", -3, -3)
    AkameUI:SkinIcon(debuffTex)
    debuffTex:Hide()
    b.debuffTex = debuffTex

    b:SetScript("OnEnter", UnitFrame_OnEnter)
    b:SetScript("OnLeave", UnitFrame_OnLeave)
    return b
end

local function LayoutButtonBars(b, w, h, showPower)
    b:SetSize(w, h)
    local mpH = showPower and 4 or 0
    b.hp:ClearAllPoints()
    b.hp:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.hp:SetPoint("TOPRIGHT", b, "TOPRIGHT", -1, -1)
    b.hp:SetHeight(math.max(10, h - 2 - (mpH > 0 and (mpH + 1) or 0)))
    b.hp:SetStatusBarTexture(AkameUI:GetStatusBarTexture())

    if mpH > 0 then
        b.mp:ClearAllPoints()
        b.mp:SetPoint("TOPLEFT", b.hp, "BOTTOMLEFT", 0, -1)
        b.mp:SetPoint("TOPRIGHT", b.hp, "BOTTOMRIGHT", 0, -1)
        b.mp:SetHeight(mpH)
        b.mp:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
        b.mp:Show()
    else
        b.mp:Hide()
    end
end

local function UpdateMemberButton(b, mockData)
    local db = AkameUI.db.groupframes
    if mockData then
        b.hp:SetMinMaxValues(0, mockData.max)
        b.hp:SetValue(mockData.hp)
        local c = RAID_CLASS_COLORS[mockData.class] or { r = 0.2, g = 0.8, b = 0.4 }
        b.hp:SetStatusBarColor(c.r, c.g, c.b)
        b.mp:SetMinMaxValues(0, 100)
        b.mp:SetValue(85)
        b.mp:SetStatusBarColor(0.20, 0.55, 0.96)
        b.nameFS:SetText(mockData.name)
        local pct = math.floor((mockData.hp / mockData.max) * 100 + 0.5)
        b.statusFS:SetText(pct < 100 and (pct .. "%") or "")
        local rTex = db.showRoleIcons and GetRoleTex(mockData.role)
        if rTex then b.roleIcon:SetTexture(rTex); b.roleIcon:Show() else b.roleIcon:Hide() end
        if mockData.debuff and db.showDispellable then
            local dc = DISPEL_COLORS[mockData.debuff]
            b:SetBackdropBorderColor(dc[1], dc[2], dc[3], 1)
            b.debuffTex:SetTexture("Interface\\Icons\\Spell_Frost_FrostNova")
            b.debuffTex:Show()
        else
            b:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
            b.debuffTex:Hide()
        end
        b:SetAlpha(1)
        return
    end

    local u = b.unit
    if not UnitExists(u) then return end

    local cur, max = UnitHealth(u) or 0, UnitHealthMax(u) or 1
    if max <= 0 then max = 1 end
    b.hp:SetMinMaxValues(0, max)
    b.hp:SetValue(cur)

    local _, cls = UnitClass(u)
    local c = cls and RAID_CLASS_COLORS[cls]
    if c then
        b.hp:SetStatusBarColor(c.r, c.g, c.b)
    else
        b.hp:SetStatusBarColor(0.20, 0.78, 0.38)
    end

    if db.showPower then
        local pType, pToken = UnitPowerType(u)
        local pInfo = (pToken and PowerBarColor[pToken]) or PowerBarColor[pType]
        local mpCur, mpMax = UnitPower(u) or 0, UnitPowerMax(u) or 1
        if mpMax <= 0 then mpMax = 1 end
        b.mp:SetMinMaxValues(0, mpMax)
        b.mp:SetValue(mpCur)
        if pInfo then b.mp:SetStatusBarColor(pInfo.r, pInfo.g, pInfo.b) end
    end

    local uname = UnitName(u) or ""
    b.nameFS:SetText(b.isRaid and uname:sub(1, 8) or uname)

    if not UnitIsConnected(u) then
        b.statusFS:SetText("|cff9ca3afOff|r")
    elseif UnitIsDeadOrGhost(u) then
        b.statusFS:SetText("|cffef4444Muerto|r")
    else
        local pct = math.floor((cur / max) * 100 + 0.5)
        b.statusFS:SetText(pct < 100 and (pct .. "%") or "")
    end

    -- Rol en WotLK 3.3.5a (UnitGroupRolesAssigned devuelve isTank, isHealer, isDPS booleans en 3.3.5a!)
    if db.showRoleIcons and UnitGroupRolesAssigned then
        local isTank, isHealer, isDPS = UnitGroupRolesAssigned(u)
        local role = (isTank == true or isTank == "TANK") and "TANK"
            or (isHealer == true or isHealer == "HEALER") and "HEALER"
            or (isDPS == true or isDPS == "DAMAGER") and "DAMAGER"
            or nil
        local rTex = GetRoleTex(role)
        if rTex then b.roleIcon:SetTexture(rTex); b.roleIcon:Show() else b.roleIcon:Hide() end
    else
        b.roleIcon:Hide()
    end

    -- Debuffs disipables + Amenaza
    local foundDispel, foundIcon = nil, nil
    if db.showDispellable then
        for i = 1, 16 do
            local dName, _, dIcon, _, dType = UnitDebuff(u, i)
            if not dName then break end
            if dType and DISPEL_COLORS[dType] then
                foundDispel = DISPEL_COLORS[dType]
                foundIcon = dIcon
                break
            end
        end
    end

    local threat = UnitThreatSituation(u)
    if foundDispel then
        b:SetBackdropBorderColor(foundDispel[1], foundDispel[2], foundDispel[3], 1)
        b.debuffTex:SetTexture(foundIcon)
        b.debuffTex:Show()
    elseif threat and threat >= 2 then
        b:SetBackdropBorderColor(0.95, 0.18, 0.18, 1)
        b.debuffTex:Hide()
    else
        b:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        b.debuffTex:Hide()
    end

    local inRange, checkedRange = UnitInRange(u)
    local outOfRange = (inRange == false) or (not inRange and checkedRange and checkedRange ~= 0)
    if not UnitIsUnit(u, "player") and UnitIsConnected(u) and outOfRange then
        b:SetAlpha(db.rangeAlpha or 0.42)
    else
        b:SetAlpha(1.0)
    end
end

function GF:Apply()
    local db = AkameUI.db and AkameUI.db.groupframes
    if not db or not db.enabled or not partyHolder or not raidHolder then return end
    local isPrev = unlockPreview or db.previewMode
    local inRaid = GetNumRaidMembers() > 0

    AkameUI.CombatQueue:Defer("gf_apply", function()
        local pw, ph = db.partyWidth or 168, db.partyHeight or 38
        partyHolder:SetSize(pw, (ph + 6) * 4)
        for i = 1, 4 do
            local b = partyButtons[i]
            LayoutButtonBars(b, pw, ph, db.showPower)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", partyHolder, "TOPLEFT", 0, -(i - 1) * (ph + 6))
            if not db.partyEnabled or (inRaid and not isPrev) then
                UnregisterUnitWatch(b)
                b:Hide()
            elseif isPrev then
                UnregisterUnitWatch(b)
                b:Show()
                UpdateMemberButton(b, MOCK_PARTY[i])
            else
                RegisterUnitWatch(b)
                if UnitExists(b.unit) then b:Show(); UpdateMemberButton(b, nil) else b:Hide() end
            end
        end

        local rw, rh, cols = db.raidWidth or 82, db.raidHeight or 38, math.max(1, db.raidCols or 5)
        local rows = math.ceil(40 / cols)
        raidHolder:SetSize(cols * (rw + 4), rows * (rh + 4))
        for i = 1, 40 do
            local b = raidButtons[i]
            LayoutButtonBars(b, rw, rh, db.showPower)
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", raidHolder, "TOPLEFT", col * (rw + 4), -row * (rh + 4))
            if not db.raidEnabled then
                UnregisterUnitWatch(b)
                b:Hide()
            elseif isPrev then
                UnregisterUnitWatch(b)
                if i <= 10 then
                    b:Show()
                    UpdateMemberButton(b, MOCK_PARTY[((i - 1) % 4) + 1])
                else
                    b:Hide()
                end
            elseif inRaid then
                RegisterUnitWatch(b)
                if UnitExists(b.unit) then b:Show(); UpdateMemberButton(b, nil) else b:Hide() end
            else
                UnregisterUnitWatch(b)
                b:Hide()
            end
        end
    end)
end

function GF:Init()
    local db = AkameUI.db.groupframes
    partyHolder = CreateFrame("Frame", "AkameUF_PartyHeader", UIParent)
    partyHolder:SetSize(db.partyWidth, (db.partyHeight + 6) * 4)
    for i = 1, 4 do
        partyButtons[i] = CreateMemberButton("AkameUF_Party" .. i, partyHolder, "party" .. i, false)
    end

    raidHolder = CreateFrame("Frame", "AkameUF_RaidHeader", UIParent)
    raidHolder:SetSize((db.raidWidth + 4) * 5, (db.raidHeight + 4) * 4)
    for i = 1, 40 do
        raidButtons[i] = CreateMemberButton("AkameUF_Raid" .. i, raidHolder, "raid" .. i, true)
    end

    local function OnGroupPreview(state)
        unlockPreview = state and true or false
        GF:Apply()
    end

    AkameUI:RegisterMover({ key = "Party", label = "Grupo (Party 1-4)", frame = partyHolder, width = 168, height = 170, defaultPoint = "TOPLEFT", defaultX = 24, defaultY = -165, tab = "groupframes", onPreview = OnGroupPreview })
    AkameUI:RegisterMover({ key = "Raid",  label = "Banda (Raid 10-40)", frame = raidHolder, width = 426, height = 90,  defaultPoint = "TOPLEFT", defaultX = 24, defaultY = -360, tab = "groupframes" })

    local elapsedAcc = 0
    local ev = CreateFrame("Frame")
    ev:SetScript("OnUpdate", function(_, elapsed)
        elapsedAcc = elapsedAcc + elapsed
        if elapsedAcc >= 0.30 then
            elapsedAcc = 0
            if unlockPreview or (AkameUI.db.groupframes and AkameUI.db.groupframes.previewMode) then return end
            if GetNumRaidMembers() > 0 then
                for i = 1, 40 do
                    if raidButtons[i]:IsShown() then UpdateMemberButton(raidButtons[i], nil) end
                end
            elseif GetNumPartyMembers() > 0 then
                for i = 1, 4 do
                    if partyButtons[i]:IsShown() then UpdateMemberButton(partyButtons[i], nil) end
                end
            end
        end
    end)

    for _, e in ipairs({
        "PLAYER_ENTERING_WORLD", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE",
        "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA", "UNIT_THREAT_SITUATION_UPDATE",
    }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_ENTERING_WORLD" or event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
            GF:Apply()
        elseif unit and not unlockPreview and not (AkameUI.db.groupframes and AkameUI.db.groupframes.previewMode) then
            local rIdx = unit:match("^raid(%d+)$")
            if rIdx then
                local rb = raidButtons[tonumber(rIdx)]
                if rb and rb:IsShown() then UpdateMemberButton(rb, nil) end
            else
                local pIdx = unit:match("^party(%d)$")
                if pIdx then
                    local pb = partyButtons[tonumber(pIdx)]
                    if pb and pb:IsShown() then UpdateMemberButton(pb, nil) end
                end
            end
        end
    end)

    GF.UpdateRoster = GF.Apply
    self:Apply()
end

AkameUI:RegisterModule("GroupFrames", GF)
