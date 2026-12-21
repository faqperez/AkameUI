-------------------------------------------------------------------------------
-- AkameUI_ChatData.lua (v3.0.0 - Ellesmere Chat, XP/Rep Bar & Info DataBar)
-- Panel de Chat Obsidiana (URLs clicables, Copiar Historial, Nombres por Clase,
-- Canales Cortos, Scroll con Rueda) + Barra XP/Reputacion + Info DataBar.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local CD = {}
local chatBg, copyWin, urlPopup
local xpBar, infoBar
local origAddMsg = {}

local function ShowURLPopup(url)
    if not urlPopup then
        urlPopup = CreateFrame("Frame", "AkameUI_URLCopyPopup", UIParent)
        urlPopup:SetSize(380, 68)
        urlPopup:SetPoint("CENTER", 0, 120)
        urlPopup:SetFrameStrata("DIALOG")
        AkameUI:CreateBackdrop(urlPopup, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        table.insert(UISpecialFrames, "AkameUI_URLCopyPopup")

        local lbl = urlPopup:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10.5, "OUTLINE", true)
        lbl:SetPoint("TOPLEFT", 12, -10)
        lbl:SetText("Pulsa Ctrl+C para copiar el enlace (ESC para cerrar):")

        local eb = CreateFrame("EditBox", nil, urlPopup)
        eb:SetSize(356, 22)
        eb:SetPoint("BOTTOM", 0, 10)
        eb:SetTextInsets(6, 6, 2, 2)
        AkameUI:SetFont(eb, 11, "", false)
        AkameUI:CreateBackdrop(eb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        eb:SetScript("OnEscapePressed", function() urlPopup:Hide() end)
        urlPopup.eb = eb
    end
    urlPopup.eb:SetText(url or "")
    urlPopup:Show()
    urlPopup.eb:SetFocus()
    urlPopup.eb:HighlightText()
end

local function OpenCopyChatHistory(cf)
    if not copyWin then
        copyWin = CreateFrame("Frame", "AkameUI_CopyChatWindow", UIParent)
        copyWin:SetSize(520, 340)
        copyWin:SetPoint("CENTER")
        copyWin:SetFrameStrata("DIALOG")
        AkameUI:CreateBackdrop(copyWin, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        table.insert(UISpecialFrames, "AkameUI_CopyChatWindow")

        local t = copyWin:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(t, 12, "OUTLINE", true)
        t:SetPoint("TOPLEFT", 12, -10)
        t:SetText("|cff" .. AkameUI.Colors.accentHex .. "HISTORIAL DE CHAT|r — Selecciona y pulsa Ctrl+C")

        local close = CreateFrame("Button", nil, copyWin)
        close:SetSize(20, 20)
        close:SetPoint("TOPRIGHT", -8, -8)
        AkameUI:CreateBackdrop(close, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        local x = close:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(x, 10, "", true)
        x:SetPoint("CENTER", 0, 0)
        x:SetText("X")
        close:SetScript("OnClick", function() copyWin:Hide() end)

        local sf = CreateFrame("ScrollFrame", "AkameUI_CopyChatScroll", copyWin, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 12, -34)
        sf:SetPoint("BOTTOMRIGHT", -30, 12)

        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetWidth(470)
        eb:SetAutoFocus(false)
        AkameUI:SetFont(eb, 10.5, "", false)
        eb:SetScript("OnEscapePressed", function() copyWin:Hide() end)
        sf:SetScrollChild(eb)
        copyWin.eb = eb
    end

    local lines = {}
    local num = cf:GetNumMessages() or 0
    local startIdx = math.max(1, num - 120)
    for i = startIdx, num do
        local line = cf:GetMessageInfo(i)
        if line then table.insert(lines, line) end
    end
    copyWin.eb:SetText(table.concat(lines, "\n"))
    copyWin:Show()
    copyWin.eb:SetFocus()
    copyWin.eb:HighlightText()
end

local function FormatChatLine(text)
    if type(text) ~= "string" then return text end
    local db = AkameUI.db.chat
    if db.shortChannels then
        text = text:gsub("|Hchannel:PARTY|h%[.-%]|h", "|Hchannel:PARTY|h[G]|h")
        text = text:gsub("|Hchannel:GUILD|h%[.-%]|h", "|Hchannel:GUILD|h[H]|h")
        text = text:gsub("|Hchannel:RAID|h%[.-%]|h", "|Hchannel:RAID|h[B]|h")
        text = text:gsub("|Hchannel:RAID_WARNING|h%[.-%]|h", "|Hchannel:RAID_WARNING|h[AB]|h")
        text = text:gsub("|Hchannel:BATTLEGROUND|h%[.-%]|h", "|Hchannel:BATTLEGROUND|h[BG]|h")
    end
    if db.clickableURLs and not text:find("|Hurl:", 1, true) then
        text = text:gsub("(https?://[%w%._%-/%?%&=#:]+)", "|Hurl:%1|h|cff38bdf8[%1]|r|h")
        text = text:gsub("(discord%.gg/[%w%-_]+)", "|Hurl:https://%1|h|cff38bdf8[%1]|r|h")
    end
    if db.timestamps then
        text = "|cff6b7280[" .. date("%H:%M") .. "]|r " .. text
    end
    return text
end

local function SkinChatFrames()
    local db = AkameUI.db.chat
    if not db.enabled then return end

    if ChatFrameMenuButton then ChatFrameMenuButton:Hide(); ChatFrameMenuButton:SetAlpha(0) end
    if FriendsMicroButton then FriendsMicroButton:Hide(); FriendsMicroButton:SetAlpha(0) end

    for i = 1, NUM_CHAT_WINDOWS or 7 do
        local cf = _G["ChatFrame" .. i]
        if cf then
            cf:SetClampedToScreen(false)
            cf:EnableMouseWheel(true)
            cf:SetScript("OnMouseWheel", function(self, delta)
                if delta > 0 then
                    if IsControlKeyDown() then self:ScrollToTop()
                    elseif IsShiftKeyDown() then self:PageUp()
                    else self:ScrollUp() end
                else
                    if IsControlKeyDown() then self:ScrollToBottom()
                    elseif IsShiftKeyDown() then self:PageDown()
                    else self:ScrollDown() end
                end
            end)

            for _, sfx in ipairs({ "ButtonFrameUpButton", "ButtonFrameDownButton", "ButtonFrameBottomButton", "ButtonFrameMinimizeButton", "ButtonFrame" }) do
                local b = _G["ChatFrame" .. i .. sfx]
                if b then b:Hide(); b:SetAlpha(0) end
            end

            if not origAddMsg[i] and i ~= 2 then
                origAddMsg[i] = cf.AddMessage
                cf.AddMessage = function(self, msg, ...)
                    return origAddMsg[i](self, FormatChatLine(msg), ...)
                end
            end
        end
    end

    if not chatBg and ChatFrame1 then
        chatBg = CreateFrame("Frame", "AkameUI_ChatPanel", ChatFrame1)
        chatBg:SetPoint("TOPLEFT", ChatFrame1, "TOPLEFT", -6, 6)
        chatBg:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", 6, -6)
        chatBg:SetFrameLevel(math.max(0, ChatFrame1:GetFrameLevel() - 1))

        local copyBtn = CreateFrame("Button", nil, chatBg)
        copyBtn:SetSize(48, 16)
        copyBtn:SetPoint("BOTTOMRIGHT", chatBg, "TOPRIGHT", 0, 2)
        copyBtn:SetFrameLevel(ChatFrame1:GetFrameLevel() + 4)
        AkameUI:CreateBackdrop(copyBtn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        local cfs = copyBtn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(cfs, 9, "", true)
        cfs:SetPoint("CENTER", 0, 0)
        cfs:SetText("Copiar")
        copyBtn:SetAlpha(0.35)
        copyBtn:SetScript("OnEnter", function(self) self:SetAlpha(1) end)
        copyBtn:SetScript("OnLeave", function(self) self:SetAlpha(0.35) end)
        copyBtn:SetScript("OnClick", function() OpenCopyChatHistory(ChatFrame1) end)
        chatBg.copyBtn = copyBtn
    end

    if chatBg then
        AkameUI:CreateBackdrop(chatBg, { 0.04, 0.04, 0.06, db.backdropAlpha or 0.82 }, AkameUI.Colors.border, 1)
        if db.copyButton then chatBg.copyBtn:Show() else chatBg.copyBtn:Hide() end
    end

    local eb = ChatFrame1EditBox or ChatFrameEditBox
    if eb then
        for _, regName in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do
            local r = _G[(eb:GetName() or "ChatFrame1EditBox") .. regName]
            if r then r:SetAlpha(0) end
        end
        if not eb._akameSkinned then
            eb._akameSkinned = true
            eb:SetAltArrowKeyMode(false)
            AkameUI:CreateBackdrop(eb, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
            eb:SetAlpha(0)
            eb:HookScript("OnEditFocusGained", function(self) self:SetAlpha(1) end)
            eb:HookScript("OnEditFocusLost", function(self) self:SetAlpha(0) end)
            eb:HookScript("OnHide", function(self) self:SetAlpha(0) end)
        end
    end

    if db.classColorNames and ToggleChatColorNamesByClassGroup then
        for _, grp in ipairs({ "SAY", "EMOTE", "YELL", "GUILD", "OFFICER", "WHISPER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "CHANNEL1", "CHANNEL2", "CHANNEL3", "CHANNEL4", "CHANNEL5" }) do
            pcall(ToggleChatColorNamesByClassGroup, true, grp)
        end
    end
end

-------------------------------------------------------------------------------
-- XP / Reputation DataBar & Bottom Info DataBar
-------------------------------------------------------------------------------
local function UpdateXPBar()
    if not xpBar then return end
    local db = AkameUI.db.databars
    if not db.enabled or not db.xpRepEnabled then
        xpBar:Hide()
        return
    end

    xpBar:SetSize(db.xpWidth or 456, db.xpHeight or 10)
    xpBar.fill:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    xpBar:Show()

    local lvl = UnitLevel("player") or 1
    local repName, repStanding, repMin, repMax, repVal = GetWatchedFactionInfo()
    if lvl < MAX_PLAYER_LEVEL then
        local cur, max = UnitXP("player") or 0, UnitXPMax("player") or 1
        if max <= 0 then max = 1 end
        local rested = GetXPExhaustion() or 0
        xpBar.fill:SetMinMaxValues(0, max)
        xpBar.fill:SetValue(cur)
        xpBar.fill:SetStatusBarColor(rested > 0 and 0.25 or 0.58, rested > 0 and 0.62 or 0.28, 0.96)
        local pct = math.floor((cur / max) * 100 + 0.5)
        xpBar.text:SetText(string.format("Nv.%d XP: %s / %s (%d%%)", lvl, AkameUI:FormatNumber(cur), AkameUI:FormatNumber(max), pct))
    elseif repName then
        local cur = repVal - repMin
        local max = math.max(1, repMax - repMin)
        xpBar.fill:SetMinMaxValues(0, max)
        xpBar.fill:SetValue(cur)
        local rc = FACTION_BAR_COLORS[repStanding] or { r = 0.2, g = 0.8, b = 0.4 }
        xpBar.fill:SetStatusBarColor(rc.r, rc.g, rc.b)
        xpBar.text:SetText(string.format("%s: %d / %d", repName, cur, max))
    else
        xpBar:Hide()
    end
end

local function ComputeMinDurability()
    local minPct = 100
    for slot = 1, 18 do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 then
            local p = math.floor((cur / max) * 100)
            if p < minPct then minPct = p end
        end
    end
    return minPct
end

local function UpdateInfoBar()
    if not infoBar then return end
    local db = AkameUI.db.databars
    if not db.enabled or not db.infoBarEnabled then
        infoBar:Hide()
        return
    end
    infoBar:SetSize(db.infoWidth or 456, 18)
    infoBar:Show()

    local hex = AkameUI.Colors.accentHex
    local parts = {}
    if db.showFPS then
        table.insert(parts, string.format("|cff%sFPS|r %d", hex, math.floor((GetFramerate() or 0) + 0.5)))
    end
    if db.showMS then
        local _, _, lag = GetNetStats()
        table.insert(parts, string.format("|cff%sMS|r %d", hex, lag or 0))
    end
    if db.showDurability then
        local dur = ComputeMinDurability()
        local dCol = dur < 25 and "ef4444" or (dur < 50 and "f59e0b" or "ffffff")
        table.insert(parts, string.format("|cff%sDur|r |cff%s%d%%|r", hex, dCol, dur))
    end
    if db.showBags then
        local free = 0
        for b = 0, 4 do free = free + (GetContainerNumFreeSlots(b) or 0) end
        table.insert(parts, string.format("|cff%sBolsas|r %d", hex, free))
    end
    if db.showFriends then
        local _, online = GetNumFriends()
        table.insert(parts, string.format("|cff%sAmigos|r %d", hex, online or 0))
    end
    if db.showGuild and IsInGuild() then
        local total = GetNumGuildMembers() or 0
        local on = 0
        for i = 1, total do
            local _, _, _, _, _, _, _, _, isOnline = GetGuildRosterInfo(i)
            if isOnline then on = on + 1 end
        end
        table.insert(parts, string.format("|cff%sClan|r %d", hex, on))
    end
    if db.showGold then
        local g = math.floor((GetMoney() or 0) / 10000)
        table.insert(parts, string.format("|cffffd700%dg|r", g))
    end
    infoBar.text:SetText(table.concat(parts, "   |cff4b5563·|r   "))
end

function CD:Apply()
    SkinChatFrames()
    UpdateXPBar()
    UpdateInfoBar()
end

function CD:Init()
    -- Interceptar clics en enlaces |Hurl:...|
    local origHyperlink = ChatFrame_OnHyperlinkShow
    _G.ChatFrame_OnHyperlinkShow = function(chatFrame, link, text, button)
        local url = type(link) == "string" and link:match("^url:(.+)$")
        if url then
            ShowURLPopup(url)
            return
        end
        if origHyperlink then
            return origHyperlink(chatFrame, link, text, button)
        end
    end

    xpBar = CreateFrame("Frame", "AkameUI_XPDataBar", UIParent)
    xpBar:SetSize(456, 10)
    AkameUI:CreateBackdrop(xpBar, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    local fill = CreateFrame("StatusBar", nil, xpBar)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    fill:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    xpBar.fill = fill
    local xpt = fill:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(xpt, 8.5, "OUTLINE", true)
    xpt:SetPoint("CENTER", 0, 0)
    xpBar.text = xpt

    infoBar = CreateFrame("Button", "AkameUI_InfoDataBar", UIParent)
    infoBar:SetSize(456, 18)
    AkameUI:CreateBackdrop(infoBar, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    local itxt = infoBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(itxt, 9.5, "OUTLINE", false)
    itxt:SetPoint("CENTER", 0, 0)
    infoBar.text = itxt
    infoBar:RegisterForClicks("AnyUp")
    infoBar:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then
            if AkameUI.ToggleSocialPopup and AkameUI.db.extras and AkameUI.db.extras.socialPopup then
                AkameUI:ToggleSocialPopup()
            else
                ToggleFriendsFrame()
            end
        else
            ToggleAllBags()
        end
    end)

    AkameUI:RegisterMover({ key = "XPBar",   label = "Barra XP / Reputacion", frame = xpBar,   width = 456, height = 12, defaultPoint = "TOP",    defaultX = 0, defaultY = -4, tab = "chat" })
    AkameUI:RegisterMover({ key = "InfoBar", label = "Barra Info (FPS/MS/Oro)", frame = infoBar, width = 456, height = 18, defaultPoint = "BOTTOM", defaultX = 0, defaultY =  3, tab = "chat" })

    local acc = 0
    local ev = CreateFrame("Frame")
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc >= 1.5 then
            acc = 0
            UpdateInfoBar()
        end
    end)
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_XP_UPDATE")
    ev:RegisterEvent("PLAYER_LEVEL_UP")
    ev:RegisterEvent("UPDATE_FACTION")
    ev:RegisterEvent("UPDATE_EXHAUSTION")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then
            SkinChatFrames()
            ShowFriends()
            if IsInGuild() then GuildRoster() end
        end
        UpdateXPBar()
        UpdateInfoBar()
    end)

    self:Apply()
end

AkameUI:RegisterModule("ChatData", CD)
