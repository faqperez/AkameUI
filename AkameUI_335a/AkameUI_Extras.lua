-------------------------------------------------------------------------------
-- AkameUI_Extras.lua (v3.1.0 - EllesmereUI Complete Parity Pack for WoW 3.3.5a)
-- 1. Blizzard Skins+ (GameMenuFrame, StaticPopups, DropDownLists, LFD Ready)
-- 2. Quickdraw Radial Ring (/quickdraw o /qd) alrededor del cursor
-- 3. Dungeon / Heroic / Raid Timer (adaptacion WotLK de EllesmereUIMythicTimer)
-- 4. Social Friends & Guild Quick Popover + Mail Contacts Autocomplete
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local EX = {}
local qdFrame, timerFrame, socialFrame, mailBtn, mailMenu
local qdButtons = {}
local socialRows = {}
local mailRows = {}
local timerPreview = false
local instState = {
    active = false,
    name = "",
    diff = "",
    startTime = 0,
    kills = 0,
    bosses = 0,
    deaths = 0,
}

-------------------------------------------------------------------------------
-- 1. Blizzard Skins+ (Obsidian & Crimson Reskin de Ventanas del Sistema)
-------------------------------------------------------------------------------
local function SkinSystemButton(btn)
    if not btn or btn._akameSkinned then return end
    btn._akameSkinned = true
    if btn.SetNormalTexture then btn:SetNormalTexture("") end
    if btn.SetPushedTexture then btn:SetPushedTexture("") end
    if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
    for _, reg in ipairs({ btn:GetRegions() }) do
        if reg and reg:GetObjectType() == "Texture" then
            reg:SetAlpha(0)
        end
    end
    AkameUI:CreateBackdrop(btn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    btn:HookScript("OnEnter", function(self)
        self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
    end)
    btn:HookScript("OnLeave", function(self)
        self:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
    end)
end

local function ApplyBlizzardSkins()
    if not (AkameUI.db and AkameUI.db.extras and AkameUI.db.extras.skinBlizzard) then return end

    if GameMenuFrame and not GameMenuFrame._akameSkinned then
        GameMenuFrame._akameSkinned = true
        for _, reg in ipairs({ GameMenuFrame:GetRegions() }) do
            if reg and reg:GetObjectType() == "Texture" then reg:SetAlpha(0) end
        end
        if GameMenuFrameHeader then GameMenuFrameHeader:SetAlpha(0) end
        AkameUI:CreateBackdrop(GameMenuFrame, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        for _, child in ipairs({ GameMenuFrame:GetChildren() }) do
            if child and child:GetObjectType() == "Button" then
                SkinSystemButton(child)
            end
        end
    end

    for i = 1, 4 do
        local sp = _G["StaticPopup" .. i]
        if sp and not sp._akameSkinned then
            sp._akameSkinned = true
            AkameUI:CreateBackdrop(sp, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
            for b = 1, 3 do
                SkinSystemButton(_G["StaticPopup" .. i .. "Button" .. b])
            end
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

    if LFDDungeonReadyDialog and not LFDDungeonReadyDialog._akameSkinned then
        LFDDungeonReadyDialog._akameSkinned = true
        AkameUI:CreateBackdrop(LFDDungeonReadyDialog, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        SkinSystemButton(LFDDungeonReadyDialogEnterDungeonButton)
        SkinSystemButton(LFDDungeonReadyDialogLeaveQueueButton)
    end
end

-------------------------------------------------------------------------------
-- 2. Quickdraw Radial Ring (/quickdraw o /qd - Anillo Rapido de Acciones)
-------------------------------------------------------------------------------
local QUICKDRAW_ITEMS = {
    { label = "Opciones", icon = "Interface\\Icons\\Trade_Engineering",      fn = function() AkameUI:ToggleOptions() end },
    { label = "Mover UI", icon = "Interface\\Icons\\INV_Misc_Gear_01",       fn = function() AkameUI:ToggleEditMode() end },
    { label = "Atajos",   icon = "Interface\\Icons\\INV_Misc_Key_14",        fn = function() AkameUI:ToggleQuickKeybind() end },
    { label = "DPS/Agro", icon = "Interface\\Icons\\Ability_Warrior_Rampage", fn = function() AkameUI:ToggleMeter() end },
    { label = "Bolsas",   icon = "Interface\\Icons\\INV_Misc_Bag_08",        fn = function() ToggleAllBags() end },
    { label = "Social",   icon = "Interface\\Icons\\INV_Drink_05",           fn = function() AkameUI:ToggleSocialPopup() end },
    { label = "Calavera", icon = "Interface\\Icons\\Ability_Creature_Cursed_02", fn = function() if UnitExists("target") and SetRaidTarget then SetRaidTarget("target", 8) end end },
    { label = "Cruz {X}", icon = "Interface\\Icons\\Spell_Holy_SealOfValor", fn = function() if UnitExists("target") and SetRaidTarget then SetRaidTarget("target", 7) end end },
}

local function EnsureQuickdraw()
    if qdFrame then return qdFrame end
    qdFrame = CreateFrame("Frame", "AkameUI_QuickdrawRing", UIParent)
    qdFrame:SetSize(220, 220)
    qdFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    table.insert(UISpecialFrames, "AkameUI_QuickdrawRing")

    local centerBtn = CreateFrame("Button", nil, qdFrame)
    centerBtn:SetSize(44, 44)
    centerBtn:SetPoint("CENTER", 0, 0)
    AkameUI:CreateBackdrop(centerBtn, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
    local cIcon = centerBtn:CreateTexture(nil, "ARTWORK")
    cIcon:SetPoint("TOPLEFT", 3, -3)
    cIcon:SetPoint("BOTTOMRIGHT", -3, 3)
    cIcon:SetTexture(AkameUI.Media.LOGO_ICON)
    centerBtn:SetScript("OnClick", function() qdFrame:Hide() end)

    local radius = 76
    local total = #QUICKDRAW_ITEMS
    for i, item in ipairs(QUICKDRAW_ITEMS) do
        local angle = ((i - 1) / total) * (math.pi * 2) - (math.pi / 2)
        local ox = math.cos(angle) * radius
        local oy = -math.sin(angle) * radius

        local b = CreateFrame("Button", nil, qdFrame)
        b:SetSize(42, 42)
        b:SetPoint("CENTER", qdFrame, "CENTER", ox, oy)
        AkameUI:CreateBackdrop(b, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

        local ic = b:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 2, -2)
        ic:SetPoint("BOTTOMRIGHT", -2, 2)
        ic:SetTexture(item.icon)
        AkameUI:SkinIcon(ic)

        local lbl = b:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 8.5, "OUTLINE", true)
        lbl:SetPoint("TOP", b, "BOTTOM", 0, -1)
        lbl:SetText(item.label)

        b:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        end)
        b:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        end)
        b:SetScript("OnClick", function()
            qdFrame:Hide()
            item.fn()
        end)
        qdButtons[i] = b
    end

    qdFrame:Hide()
    return qdFrame
end

function AkameUI:ToggleQuickdraw()
    if not (self.db and self.db.extras and self.db.extras.quickdraw) then
        self:Print("Quickdraw esta desactivado en /eui > QoL.")
        return
    end
    local f = EnsureQuickdraw()
    if f:IsShown() then
        f:Hide()
    else
        local cx, cy = GetCursorPosition()
        local sc = UIParent:GetEffectiveScale()
        f:ClearAllPoints()
        f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx / sc, cy / sc)
        f:Show()
    end
end

SLASH_AKAMEQUICKDRAW1 = "/quickdraw"
SLASH_AKAMEQUICKDRAW2 = "/qd"
SlashCmdList["AKAMEQUICKDRAW"] = function()
    AkameUI:ToggleQuickdraw()
end

-------------------------------------------------------------------------------
-- 3. WotLK Dungeon / Heroic / Raid Timer (adaptacion de EllesmereUIMythicTimer)
-------------------------------------------------------------------------------
local function FormatMMSS(sec)
    sec = math.max(0, math.floor(sec or 0))
    local m = math.floor(sec / 60)
    local s = sec % 60
    return string.format("%02d:%02d", m, s)
end

local function UpdateInstanceTimerUI()
    if not timerFrame then return end
    local db = AkameUI.db and AkameUI.db.extras
    if not db or not db.instanceTimer then
        timerFrame:Hide()
        return
    end

    if timerPreview then
        timerFrame.titleFS:SetText("|cff" .. AkameUI.Colors.accentHex .. "[5H]|r Fortaleza de Utgarde")
        timerFrame.timeFS:SetText("12:34")
        timerFrame.statsFS:SetText("Jefes: |cff22c55e2|r  Bajas: |cffffffff48|r  Muertes: |cffff55550|r")
        timerFrame:Show()
        return
    end

    if not instState.active then
        timerFrame:Hide()
        return
    end

    local elapsed = GetTime() - instState.startTime
    timerFrame.titleFS:SetText("|cff" .. AkameUI.Colors.accentHex .. "[" .. instState.diff .. "]|r " .. instState.name)
    timerFrame.timeFS:SetText(FormatMMSS(elapsed))
    timerFrame.statsFS:SetText(string.format("Jefes: |cff22c55e%d|r  Bajas: |cffffffff%d|r  Muertes: |cffff5555%d|r", instState.bosses, instState.kills, instState.deaths))
    timerFrame:Show()
end

local function CheckInstanceState()
    if not IsInInstance then return end
    local inInst, instType = IsInInstance()
    if inInst and (instType == "party" or instType == "raid") then
        local name, _, diffIndex = GetInstanceInfo and GetInstanceInfo()
        name = name or GetRealZoneText() or "Mazmorra"
        local diffTag = (instType == "raid") and ((diffIndex == 3 or diffIndex == 4) and "Raid H" or "Raid") or ((diffIndex == 2) and "5H" or "5N")
        if not instState.active or instState.name ~= name then
            instState.active = true
            instState.name = name
            instState.diff = diffTag
            instState.startTime = GetTime()
            instState.kills = 0
            instState.bosses = 0
            instState.deaths = 0
        end
    else
        instState.active = false
    end
    UpdateInstanceTimerUI()
end

-------------------------------------------------------------------------------
-- 4. Social Friends & Guild Quick Popover + Mail Contacts
-------------------------------------------------------------------------------
local function CollectOnlineContacts()
    local list = {}
    local seen = {}
    local nFriends = GetNumFriends and GetNumFriends() or 0
    for i = 1, nFriends do
        local name, lvl, cls, area, connected = GetFriendInfo and GetFriendInfo(i)
        if name and connected and not seen[name] then
            seen[name] = true
            table.insert(list, { name = name, lvl = lvl or 80, class = cls or "", zone = area or "", tag = "Amigo" })
        end
    end
    if IsInGuild and IsInGuild() then
        local nGuild = GetNumGuildMembers and GetNumGuildMembers(true) or 0
        local me = UnitName("player")
        for i = 1, nGuild do
            local name, _, _, lvl, cls, zone, _, _, online = GetGuildRosterInfo(i)
            if name and online and name ~= me and not seen[name] then
                seen[name] = true
                table.insert(list, { name = name, lvl = lvl or 80, class = cls or "", zone = zone or "", tag = "Herm." })
            end
        end
    end
    return list
end

function AkameUI:ToggleSocialPopup()
    if not socialFrame then
        socialFrame = CreateFrame("Frame", "AkameUI_SocialPopover", UIParent)
        socialFrame:SetSize(290, 220)
        socialFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 28)
        socialFrame:SetFrameStrata("DIALOG")
        self:CreateBackdrop(socialFrame, self.Colors.bg, self.Colors.accent, 1)
        table.insert(UISpecialFrames, "AkameUI_SocialPopover")

        local hdr = socialFrame:CreateFontString(nil, "OVERLAY")
        self:SetFont(hdr, 10.5, "OUTLINE", true)
        hdr:SetPoint("TOPLEFT", 10, -8)
        hdr:SetText("|cff" .. self.Colors.accentHex .. "CONTACTOS EN LINEA|r |cff9ca3af(Clic: Susurrar | Alt+Clic: Invitar)|r")

        local close = CreateFrame("Button", nil, socialFrame)
        close:SetSize(18, 18)
        close:SetPoint("TOPRIGHT", -6, -6)
        self:CreateBackdrop(close, self.Colors.panel, self.Colors.border, 1)
        local xfs = close:CreateFontString(nil, "OVERLAY")
        self:SetFont(xfs, 9.5, "", true)
        xfs:SetPoint("CENTER", 0, 0)
        xfs:SetText("X")
        close:SetScript("OnClick", function() socialFrame:Hide() end)
        socialFrame:Hide()
    end

    if socialFrame:IsShown() then
        socialFrame:Hide()
        return
    end

    if ShowFriends then ShowFriends() end
    if IsInGuild and IsInGuild() and GuildRoster then GuildRoster() end

    local contacts = CollectOnlineContacts()
    local maxRows = math.min(10, math.max(1, #contacts))
    socialFrame:SetSize(300, 34 + maxRows * 20)

    if #contacts == 0 then
        local r = socialRows[1]
        if not r then
            r = CreateFrame("Button", nil, socialFrame)
            r:SetSize(280, 18)
            local fs = r:CreateFontString(nil, "OVERLAY")
            self:SetFont(fs, 9.5, "", false)
            fs:SetPoint("LEFT", 6, 0)
            r.fs = fs
            socialRows[1] = r
        end
        r:SetPoint("TOPLEFT", 10, -28)
        r.fs:SetText("|cff9ca3afNo hay amigos ni miembros de hermandad conectados.|r")
        r:SetScript("OnClick", function() ToggleFriendsFrame() end)
        r:Show()
        for i = 2, #socialRows do socialRows[i]:Hide() end
    else
        for i = 1, math.min(10, #contacts) do
            local c = contacts[i]
            local r = socialRows[i]
            if not r then
                r = CreateFrame("Button", nil, socialFrame)
                r:SetSize(280, 18)
                self:CreateBackdrop(r, self.Colors.panel, self.Colors.border, 1)
                local fs = r:CreateFontString(nil, "OVERLAY")
                self:SetFont(fs, 9.5, "", false)
                fs:SetPoint("LEFT", 6, 0)
                r.fs = fs
                socialRows[i] = r
            end
            r:SetPoint("TOPLEFT", 10, -28 - (i - 1) * 20)
            r.fs:SetText(string.format("|cff22c55e[%s]|r |cffffffff%s|r |cff9ca3af(Nv.%s - %s)|r", c.tag, c.name, tostring(c.lvl), c.zone))
            r:SetScript("OnClick", function()
                if IsAltKeyDown() and InviteUnit then
                    InviteUnit(c.name)
                elseif ChatFrame_OpenChat then
                    ChatFrame_OpenChat("/w " .. c.name .. " ")
                end
                socialFrame:Hide()
            end)
            r:Show()
        end
        for i = math.min(10, #contacts) + 1, #socialRows do socialRows[i]:Hide() end
    end

    socialFrame:Show()
end

local function SetupMailContacts()
    if mailBtn or not SendMailNameEditBox or not SendMailFrame then return end
    if not (AkameUI.db and AkameUI.db.extras and AkameUI.db.extras.mailContacts) then return end

    mailBtn = CreateFrame("Button", "AkameUI_MailContactsBtn", SendMailFrame)
    mailBtn:SetSize(64, 18)
    mailBtn:SetPoint("LEFT", SendMailNameEditBox, "RIGHT", 4, 0)
    AkameUI:CreateBackdrop(mailBtn, AkameUI.Colors.panel, AkameUI.Colors.accent, 1)
    local bfs = mailBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(bfs, 9, "", true)
    bfs:SetPoint("CENTER", 0, 0)
    bfs:SetText("Contactos")

    mailMenu = CreateFrame("Frame", "AkameUI_MailContactsMenu", mailBtn)
    mailMenu:SetPoint("TOPLEFT", mailBtn, "BOTTOMLEFT", 0, -2)
    mailMenu:SetFrameStrata("TOOLTIP")
    AkameUI:CreateBackdrop(mailMenu, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
    mailMenu:Hide()

    mailBtn:SetScript("OnClick", function()
        if mailMenu:IsShown() then mailMenu:Hide(); return end
        local names = {}
        local realm = GetRealmName() or "Akame"
        local me = UnitName("player")
        if AkameUI.db and AkameUI.db.goldLedger and AkameUI.db.goldLedger[realm] then
            for altName in pairs(AkameUI.db.goldLedger[realm]) do
                if altName ~= me then table.insert(names, { n = altName, t = "Alt" }) end
            end
        end
        for _, c in ipairs(CollectOnlineContacts()) do
            if #names < 8 then table.insert(names, { n = c.name, t = c.tag }) end
        end
        if #names == 0 then
            AkameUI:Print("Aun no hay alts registrados ni contactos conectados.")
            return
        end
        mailMenu:SetSize(160, 10 + #names * 19)
        for i, item in ipairs(names) do
            local r = mailRows[i]
            if not r then
                r = CreateFrame("Button", nil, mailMenu)
                r:SetSize(150, 17)
                AkameUI:CreateBackdrop(r, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
                local fs = r:CreateFontString(nil, "OVERLAY")
                AkameUI:SetFont(fs, 9, "", false)
                fs:SetPoint("LEFT", 6, 0)
                r.fs = fs
                mailRows[i] = r
            end
            r:SetPoint("TOPLEFT", 5, -5 - (i - 1) * 19)
            r.fs:SetText("|cff9ca3af[" .. item.t .. "]|r " .. item.n)
            r:SetScript("OnClick", function()
                SendMailNameEditBox:SetText(item.n)
                mailMenu:Hide()
            end)
            r:Show()
        end
        for i = #names + 1, #mailRows do mailRows[i]:Hide() end
        mailMenu:Show()
    end)
end

function EX:Apply()
    ApplyBlizzardSkins()
    UpdateInstanceTimerUI()
end

function EX:Init()
    timerFrame = CreateFrame("Frame", "AkameUI_InstanceTimer", UIParent)
    timerFrame:SetSize(220, 44)
    AkameUI:CreateBackdrop(timerFrame, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    local acc = AkameUI:CreateSolidTexture(timerFrame, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.9)
    acc:SetPoint("TOPLEFT", 1, -1)
    acc:SetPoint("TOPRIGHT", -1, -1)
    acc:SetHeight(1)

    local titleFS = timerFrame:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(titleFS, 9.5, "OUTLINE", true)
    titleFS:SetPoint("TOPLEFT", 8, -5)
    timerFrame.titleFS = titleFS

    local timeFS = timerFrame:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(timeFS, 11, "OUTLINE", true)
    timeFS:SetPoint("TOPRIGHT", -8, -4)
    timeFS:SetTextColor(1, 0.85, 0.25)
    timerFrame.timeFS = timeFS

    local statsFS = timerFrame:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(statsFS, 9, "OUTLINE", false)
    statsFS:SetPoint("BOTTOMLEFT", 8, 6)
    timerFrame.statsFS = statsFS
    timerFrame:Hide()

    AkameUI:RegisterMover({
        key = "InstanceTimer",
        label = "Timer de Mazmorra / Raid",
        frame = timerFrame,
        width = 220,
        height = 44,
        defaultPoint = "TOPRIGHT",
        defaultX = -20,
        defaultY = -205,
        tab = "qol",
        onPreview = function(on)
            timerPreview = on and true or false
            UpdateInstanceTimerUI()
        end,
    })

    local tAcc = 0
    timerFrame:SetScript("OnUpdate", function(_, elapsed)
        if not instState.active or timerPreview then return end
        tAcc = tAcc + elapsed
        if tAcc >= 0.5 then
            tAcc = 0
            UpdateInstanceTimerUI()
        end
    end)

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:RegisterEvent("MAIL_SHOW")
    ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    ev:SetScript("OnEvent", function(_, event, _, subEvent, _, _, _, _, dstName, dstFlags)
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
            ApplyBlizzardSkins()
            CheckInstanceState()
        elseif event == "MAIL_SHOW" then
            SetupMailContacts()
        elseif event == "COMBAT_LOG_EVENT_UNFILTERED" and instState.active and subEvent == "UNIT_DIED" then
            if dstFlags and bit.band(dstFlags, 0x00000400) ~= 0 then -- COMBATLOG_OBJECT_TYPE_PLAYER
                instState.deaths = instState.deaths + 1
            else
                instState.kills = instState.kills + 1
                if dstName and UnitExists("boss1") and UnitName("boss1") == dstName then
                    instState.bosses = instState.bosses + 1
                end
            end
        end
    end)

    self:Apply()
end

AkameUI:RegisterModule("Extras", EX)
