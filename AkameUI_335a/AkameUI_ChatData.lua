-------------------------------------------------------------------------------
-- AkameUI_ChatData.lua (v3.1.1 - Ellesmere Chat, Tabs, URLs & Info DataBar)
-- Panel de Chat Obsidiana (Pestanas Obsidiana/Carmesi, URLs clicables con
-- SetItemRef + dominios limpios, Copiar Historial limpio, Nombres por Clase,
-- Canales Cortos estilo Ellesmere, Scroll con Rueda) + XP/Rep + Info DataBar.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local CD = {}
local chatBg, copyWin, urlPopup, chatMover
local xpBar, infoBar
local origAddMsg = {}
local tabHooksInstalled = false
local hyperlinkHooksInstalled = false

-------------------------------------------------------------------------------
-- 1. Popup de Copia Instantánea de URLs & Ventana de Historial Limpio
-------------------------------------------------------------------------------
local function CleanChatMarkup(line)
    if type(line) ~= "string" then return "" end
    -- Convertir nuestros links |Hurl:...|h[...]|h en la URL limpia lista para copiar
    line = line:gsub("|Hurl:([^|]+)|h.-|h", "%1")
    -- Extraer texto visible de otros hipervínculos WoW (items, misiones, jugadores, canales)
    line = line:gsub("|H[^|]+|h(.-)|h", "%1")
    -- Eliminar texturas inline y códigos de color |cffXXXXXX / |r
    line = line:gsub("|T[^|]+|t", "")
    line = line:gsub("|c%x%x%x%x%x%x%x%x", "")
    line = line:gsub("|r", "")
    return line
end

local function ShowURLPopup(url)
    url = tostring(url or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if url == "" then return end

    if not urlPopup then
        urlPopup = CreateFrame("Frame", "AkameUI_URLCopyPopup", UIParent)
        urlPopup:SetSize(420, 82)
        urlPopup:SetPoint("CENTER", 0, 115)
        urlPopup:SetFrameStrata("FULLSCREEN_DIALOG")
        urlPopup:SetToplevel(true)
        urlPopup:EnableMouse(true)
        AkameUI:CreateBackdrop(urlPopup, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        table.insert(UISpecialFrames, "AkameUI_URLCopyPopup")

        local hdr = AkameUI:CreateSolidTexture(urlPopup, "ARTWORK", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.9)
        hdr:SetPoint("TOPLEFT", 1, -1)
        hdr:SetPoint("TOPRIGHT", -1, -1)
        hdr:SetHeight(2)

        local lbl = urlPopup:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lbl, 10.5, "OUTLINE", true)
        lbl:SetPoint("TOPLEFT", 12, -11)
        lbl:SetText("|cff" .. AkameUI.Colors.accentHex .. "COPIAR ENLACE|r — Pulsa |cff38bdf8Ctrl+C|r (ESC o Enter para cerrar)")
        urlPopup.lbl = lbl

        local close = CreateFrame("Button", nil, urlPopup)
        close:SetSize(18, 18)
        close:SetPoint("TOPRIGHT", -8, -8)
        AkameUI:CreateBackdrop(close, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        local x = close:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(x, 9.5, "", true)
        x:SetPoint("CENTER", 0, 0)
        x:SetText("X")
        close:SetScript("OnClick", function() urlPopup:Hide() end)

        local eb = CreateFrame("EditBox", "AkameUI_URLCopyEditBox", urlPopup)
        eb:SetSize(396, 26)
        eb:SetPoint("BOTTOM", 0, 12)
        eb:SetAutoFocus(false)
        eb:EnableMouse(true)
        eb:SetMaxLetters(0)
        eb:SetTextInsets(8, 8, 2, 2)
        AkameUI:SetFont(eb, 11.5, "", false)
        AkameUI:CreateBackdrop(eb, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        eb:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
            urlPopup:Hide()
        end)
        eb:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            urlPopup:Hide()
        end)
        eb:SetScript("OnEditFocusGained", function(self)
            self:HighlightText()
        end)
        eb:SetScript("OnMouseUp", function(self)
            self:SetFocus()
            self:HighlightText()
        end)
        eb:SetScript("OnTextChanged", function(self, userInput)
            if userInput and urlPopup._currentURL and self:GetText() ~= urlPopup._currentURL then
                self:SetText(urlPopup._currentURL)
                self:HighlightText()
            end
        end)
        urlPopup.eb = eb

        -- Re-enfocar 1 tick después para evitar que el MouseUp sobre ChatFrame1 quite el foco
        local focusDelay = 0
        urlPopup:SetScript("OnUpdate", function(self, elapsed)
            if not self._needRefocus then return end
            focusDelay = focusDelay + (elapsed or 0.016)
            if focusDelay >= 0.03 then
                self._needRefocus = false
                focusDelay = 0
                if self.eb then
                    self.eb:SetFocus()
                    self.eb:HighlightText()
                end
            end
        end)
    end

    urlPopup._currentURL = url
    if urlPopup.lbl then
        urlPopup.lbl:SetText("|cff" .. AkameUI.Colors.accentHex .. "COPIAR ENLACE|r — Pulsa |cff38bdf8Ctrl+C|r (ESC o Enter para cerrar)")
    end
    urlPopup.eb:SetText(url)
    urlPopup._needRefocus = true
    urlPopup:Show()
    urlPopup.eb:SetFocus()
    urlPopup.eb:HighlightText()
end

AkameUI.ShowURLPopup = ShowURLPopup

local function OpenCopyChatHistory(cf)
    cf = cf or SELECTED_CHAT_FRAME or ChatFrame1
    if not cf then return end

    if not copyWin then
        copyWin = CreateFrame("Frame", "AkameUI_CopyChatWindow", UIParent)
        copyWin:SetSize(540, 350)
        copyWin:SetPoint("CENTER")
        copyWin:SetFrameStrata("FULLSCREEN_DIALOG")
        copyWin:SetToplevel(true)
        copyWin:EnableMouse(true)
        AkameUI:CreateBackdrop(copyWin, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
        table.insert(UISpecialFrames, "AkameUI_CopyChatWindow")

        local t = copyWin:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(t, 11.5, "OUTLINE", true)
        t:SetPoint("TOPLEFT", 12, -10)
        t:SetText("|cff" .. AkameUI.Colors.accentHex .. "HISTORIAL DE CHAT LIMPIO|r — Selecciona texto/links y pulsa Ctrl+C")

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

        local eb = CreateFrame("EditBox", "AkameUI_CopyChatEditBox", sf)
        eb:SetMultiLine(true)
        eb:SetMaxLetters(0)
        eb:SetWidth(490)
        eb:SetHeight(300)
        eb:SetAutoFocus(false)
        eb:EnableMouse(true)
        AkameUI:SetFont(eb, 10.5, "", false)
        eb:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
            copyWin:Hide()
        end)
        sf:SetScrollChild(eb)
        copyWin.sf = sf
        copyWin.eb = eb
    end

    local lines = {}
    local num = cf:GetNumMessages() or 0
    local startIdx = math.max(1, num - 120)
    for i = startIdx, num do
        local line = cf:GetMessageInfo(i)
        if line and line ~= "" then
            table.insert(lines, CleanChatMarkup(line))
        end
    end
    copyWin.eb:SetHeight(math.max(300, (#lines + 3) * 14))
    copyWin.eb:SetText(table.concat(lines, "\n"))
    copyWin:Show()
    copyWin.eb:SetFocus()
    copyWin.eb:HighlightText()
end

-------------------------------------------------------------------------------
-- 2. Detección Segura de URLs + Formato Moderno de Canales y Nombres
-------------------------------------------------------------------------------
local VALID_TLDS = {
    com = true, net = true, org = true, gg = true, io = true,
    app = true, ar = true, es = true, cl = true, mx = true,
    uy = true, pe = true, co = true, tv = true, me = true,
    dev = true, xyz = true, info = true, pro = true, sh = true,
}

local function TrimTrailingPunct(u)
    local trail = ""
    while #u > 1 do
        local last = u:sub(-1)
        if last == "." or last == "," or last == ";" or last == ")" or last == "]" or last == "!" or last == "?" then
            trail = last .. trail
            u = u:sub(1, -2)
        else
            break
        end
    end
    return u, trail
end

local function FormatURLsInText(text)
    if type(text) ~= "string" or text:find("|Hurl:", 1, true) then return text end

    local masked = {}
    local function Mask(tok)
        masked[#masked + 1] = tok
        return "\001" .. #masked .. "\002"
    end
    local function WrapURL(targetUrl, label)
        return Mask("|Hurl:" .. targetUrl .. "|h|cff38bdf8[" .. label .. "]|r|h")
    end

    -- Proteger hipervínculos WoW existentes (|H...|h...|h) y texturas (|T...|t)
    text = text:gsub("(|H[^|]+|h.-|h)", Mask)
    text = text:gsub("(|T[^|]+|t)", Mask)

    -- 1. Enlaces con protocolo http:// o https://
    text = text:gsub("(https?://[%w%._%-/%?%&=#:~%+%%@]+)", function(raw)
        local clean, trail = TrimTrailingPunct(raw)
        return WrapURL(clean, clean) .. trail
    end)

    -- 2. Enlaces www.dominio.tld/...
    text = text:gsub("(www%.[%w%-%.]+%.[%a][%a]+[%w%._%-/%?%&=#:~%+%%@]*)", function(raw)
        local clean, trail = TrimTrailingPunct(raw)
        return WrapURL("https://" .. clean, clean) .. trail
    end)

    -- 3. Dominios limpios sin protocolo (ej: akamestudio.com, ui.akamestudio.com, akame.com.ar, discord.gg/xxx)
    -- Nota Lua 5.1: no usar '?' sobre grupos '(...)', capturar el resto opcional directo con '*'
    text = text:gsub("([%w][%w%-%.]*%.([%a]+))([/%?:%w%._%-%%&=~+#@]*)", function(host, tld, rest)
        if not tld or not VALID_TLDS[tld:lower()] then
            return nil
        end
        rest = rest or ""
        local full, trail = TrimTrailingPunct(host .. rest)
        local cleanRest = full:sub(#host + 1)
        if cleanRest ~= "" then
            local c1 = cleanRest:sub(1, 1)
            if c1 ~= "/" and c1 ~= "?" and c1 ~= ":" then
                return nil
            end
        end
        return WrapURL("https://" .. full, full) .. trail
    end)

    -- 4. IP:puerto (ej: 192.168.1.10:8080/panel)
    text = text:gsub("(%d+%.%d+%.%d+%.%d+:%d+[%w%._%-/%?%&=#]*)", function(raw)
        local clean, trail = TrimTrailingPunct(raw)
        return WrapURL("http://" .. clean, clean) .. trail
    end)

    -- Restaurar tokens protegidos
    text = text:gsub("\001(%d+)\002", function(idx)
        return masked[tonumber(idx)] or ""
    end)
    return text
end

local function ShortenChannelName(num, rawName)
    local low = (rawName or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if low:find("^general") then return num .. ".Gen"
    elseif low:find("^comercio") or low:find("^trade") then return num .. ".Com"
    elseif low:find("^defensa local") or low:find("^localdefense") then return num .. ".Def"
    elseif low:find("^defensa") or low:find("^worlddefense") then return num .. ".DefM"
    elseif low:find("^buscargrupo") or low:find("^lookingforgroup") then return num .. ".LFG"
    elseif low:find("^mundo") or low:find("^world") then return num .. ".Mundo"
    end
    local short = (rawName or ""):gsub("%s+$", "")
    if #short > 8 then short = short:sub(1, 8) end
    return num .. "." .. short
end

local function FormatChatLine(text)
    if type(text) ~= "string" then return text end
    local db = AkameUI.db and AkameUI.db.chat
    if not db then return text end

    if db.shortChannels then
        text = text:gsub("|Hchannel:PARTY|h%[.-%]|h", "|Hchannel:PARTY|h|cff60a5fa[G]|r|h")
        text = text:gsub("|Hchannel:PARTY_LEADER|h%[.-%]|h", "|Hchannel:PARTY_LEADER|h|cff93c5fd[GL]|r|h")
        text = text:gsub("|Hchannel:GUILD|h%[.-%]|h", "|Hchannel:GUILD|h|cff4ade80[H]|r|h")
        text = text:gsub("|Hchannel:OFFICER|h%[.-%]|h", "|Hchannel:OFFICER|h|cff34d399[Of]|r|h")
        text = text:gsub("|Hchannel:RAID|h%[.-%]|h", "|Hchannel:RAID|h|cfffb923c[B]|r|h")
        text = text:gsub("|Hchannel:RAID_LEADER|h%[.-%]|h", "|Hchannel:RAID_LEADER|h|cfffdba74[BL]|r|h")
        text = text:gsub("|Hchannel:RAID_WARNING|h%[.-%]|h", "|Hchannel:RAID_WARNING|h|cffef4444[AB]|r|h")
        text = text:gsub("|Hchannel:BATTLEGROUND|h%[.-%]|h", "|Hchannel:BATTLEGROUND|h|cfff59e0b[BG]|r|h")
        text = text:gsub("|Hchannel:BATTLEGROUND_LEADER|h%[.-%]|h", "|Hchannel:BATTLEGROUND_LEADER|h|cfffbbf24[BGL]|r|h")

        -- Canales numerados: |Hchannel:channel:1|h[1. General: Camposanto]|h o |Hchannel:1|h[1. General - Zone]|h
        text = text:gsub("(|Hchannel:[^|]+|h)%[(%d+)%.%s*([^%]:%-]+).-](|h)", function(openTag, num, chName, closeTag)
            return openTag .. "|cff94a3b8[" .. ShortenChannelName(num, chName) .. "]|r" .. closeTag
        end)

        -- Avisos de unión a canal: "Te has unido al canal: [1. General: Camposanto]"
        text = text:gsub("Te has unido al canal:%s*%[(%d+)%.%s*([^%]:%-]+).-]", function(num, chName)
            return "|cff64748b[+Canal]|r |cff94a3b8[" .. ShortenChannelName(num, chName) .. "]|r"
        end)
    end

    -- Nombres de jugador modernos estilo EllesmereUI (sin corchetes toscos ni "dice:")
    if db.cleanPlayerNames ~= false then
        text = text:gsub("(|Hplayer:[^|]+|h)%[([^%]]+)%](|h)", "%1%2%3")
        text = text:gsub("(|Hplayer:[^|]+|h.-|h)%s+dice:%s*", "%1: ")
        text = text:gsub("(|Hplayer:[^|]+|h.-|h)%s+says:%s*", "%1: ")
        text = text:gsub("(|Hplayer:[^|]+|h.-|h)%s+grita:%s*", "%1 |cffef4444[Grita]|r: ")
        text = text:gsub("(|Hplayer:[^|]+|h.-|h)%s+yells:%s*", "%1 |cffef4444[Grita]|r: ")
    end

    -- Apellido de Cuenta (AkameSurnames) inyectado limpiamente junto al nombre del jugador
    local sMap = _G.AkameSurnames
    if sMap and text:find("|Hplayer:", 1, true) then
        text = text:gsub("(|Hplayer:([^:|]+)[^|]*|h)(.-)(|h)", function(openTag, rawPlayer, display, closeTag)
            local baseName = rawPlayer:match("^([^%-]+)") or rawPlayer
            local sn = sMap[baseName]
            if sn and sn ~= "" and not display:find(sn, 1, true) then
                if display:sub(-2) == "|r" then
                    return openTag .. display:sub(1, -3) .. " " .. sn .. "|r" .. closeTag
                elseif display:sub(-1) == "]" then
                    return openTag .. display:sub(1, -2) .. " " .. sn .. "]" .. closeTag
                else
                    return openTag .. display .. " " .. sn .. closeTag
                end
            end
            return openTag .. display .. closeTag
        end)
    end

    if db.clickableURLs then
        text = FormatURLsInText(text)
    end

    if db.timestamps then
        text = "|cff6b7280[" .. date("%H:%M") .. "]|r " .. text
    end
    return text
end

CD.FormatChatLine = FormatChatLine

-------------------------------------------------------------------------------
-- 3. Estilizado Obsidiana/Carmesí de Pestañas de Chat (ChatFrame1Tab..10Tab)
-------------------------------------------------------------------------------
local TAB_BLIZZ_REGIONS = {
    "Left", "Middle", "Right",
    "SelectedLeft", "SelectedMiddle", "SelectedRight",
    "HighlightLeft", "HighlightMiddle", "HighlightRight",
    "ActiveLeft", "ActiveMiddle", "ActiveRight",
    "Glow",
}

local function UpdateChatTabAppearance(tab)
    if not tab or not tab._akamePill then return end
    local cf = _G["ChatFrame" .. (tab:GetID() or 1)]
    local isSelected = (cf and SELECTED_CHAT_FRAME == cf) or (not SELECTED_CHAT_FRAME and (tab:GetID() or 1) == 1)
    local pill = tab._akamePill
    local fs = tab._akameText or (tab.GetFontString and tab:GetFontString())

    if isSelected then
        pill:SetBackdropColor(0.082, 0.086, 0.122, 0.96)
        pill:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        pill.accentLine:SetVertexColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        pill.accentLine:Show()
        if fs then fs:SetTextColor(0.97, 0.97, 0.99, 1) end
        tab:SetAlpha(1)
    else
        pill:SetBackdropColor(0.039, 0.039, 0.055, 0.82)
        if tab._akameHovered then
            pill:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.9)
            if fs then fs:SetTextColor(1, 1, 1, 1) end
            tab:SetAlpha(1)
        else
            pill:SetBackdropBorderColor(0.13, 0.14, 0.18, 0.88)
            if fs then fs:SetTextColor(0.60, 0.63, 0.70, 1) end
            tab:SetAlpha(0.90)
        end
        pill.accentLine:Hide()
    end
end

local function UpdateAllChatTabs()
    local maxWin = NUM_CHAT_WINDOWS or 10
    for i = 1, maxWin do
        local tab = _G["ChatFrame" .. i .. "Tab"]
        if tab and tab._akamePill then
            UpdateChatTabAppearance(tab)
        end
    end
end

local function SkinChatTab(i)
    local tabName = "ChatFrame" .. i .. "Tab"
    local tab = _G[tabName]
    if not tab then return end

    for _, sfx in ipairs(TAB_BLIZZ_REGIONS) do
        local tex = _G[tabName .. sfx]
        if tex then
            if tex.SetTexture then tex:SetTexture(nil) end
            if tex.SetAlpha then tex:SetAlpha(0) end
            if tex.Hide then tex:Hide() end
        end
    end

    for _, getter in ipairs({ "GetNormalTexture", "GetHighlightTexture", "GetPushedTexture", "GetDisabledTexture" }) do
        if tab[getter] then
            local t = tab[getter](tab)
            if t then
                if t.SetTexture then t:SetTexture(nil) end
                if t.SetAlpha then t:SetAlpha(0) end
            end
        end
    end

    local fs = _G[tabName .. "Text"] or (tab.GetFontString and tab:GetFontString())
    if fs then
        AkameUI:SetFont(fs, 10, "OUTLINE", true)
        tab._akameText = fs
    end

    if not tab._akamePill then
        local pill = CreateFrame("Frame", nil, tab)
        pill:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 2, 2)
        pill:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -2, 2)
        pill:SetHeight(18)
        pill:SetFrameLevel(math.max(1, tab:GetFrameLevel()))
        AkameUI:CreateBackdrop(pill, AkameUI.Colors.panel, AkameUI.Colors.border, 1)

        local line = AkameUI:CreateSolidTexture(pill, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        line:SetPoint("BOTTOMLEFT", pill, "BOTTOMLEFT", 1, 1)
        line:SetPoint("BOTTOMRIGHT", pill, "BOTTOMRIGHT", -1, 1)
        line:SetHeight(2)
        pill.accentLine = line

        tab._akamePill = pill

        if fs then
            fs:ClearAllPoints()
            fs:SetPoint("CENTER", pill, "CENTER", 0, 0)
        end

        tab:HookScript("OnEnter", function(self)
            self._akameHovered = true
            UpdateChatTabAppearance(self)
        end)
        tab:HookScript("OnLeave", function(self)
            self._akameHovered = false
            UpdateChatTabAppearance(self)
        end)
        tab:HookScript("OnClick", function()
            UpdateAllChatTabs()
        end)
    end

    UpdateChatTabAppearance(tab)
end

local function EnableClassColorsAllChannels()
    local db = AkameUI.db and AkameUI.db.chat
    if not (db and db.classColorNames and ToggleChatColorNamesByClassGroup) then return end
    for _, grp in ipairs({
        "SAY", "EMOTE", "YELL", "GUILD", "OFFICER", "WHISPER", "WHISPER_INFORM",
        "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
        "BATTLEGROUND", "BATTLEGROUND_LEADER", "ACHIEVEMENT", "GUILD_ACHIEVEMENT",
        "CHANNEL1", "CHANNEL2", "CHANNEL3", "CHANNEL4", "CHANNEL5",
        "CHANNEL6", "CHANNEL7", "CHANNEL8", "CHANNEL9", "CHANNEL10",
    }) do
        pcall(ToggleChatColorNamesByClassGroup, true, grp)
    end
end

local function HandleHyperlinkClick(chatFrame, link, text, button)
    if type(link) == "string" and link:sub(1, 4) == "url:" then
        ShowURLPopup(link:sub(5))
        return true
    end
    return false
end

local function InstallHyperlinkHooks()
    if hyperlinkHooksInstalled then return end
    hyperlinkHooksInstalled = true

    -- 1. Pre-hook SetItemRef (manejador canónico de links en WoW 3.3.5a; evita error Unknown link type en ItemRefTooltip)
    local origSetItemRef = _G.SetItemRef
    _G.SetItemRef = function(link, text, button, chatFrame)
        if HandleHyperlinkClick(chatFrame, link, text, button) then
            return
        end
        if origSetItemRef then
            return origSetItemRef(link, text, button, chatFrame)
        end
    end

    -- 2. Pre-hook ChatFrame_OnHyperlinkShow
    local origHyperlinkShow = _G.ChatFrame_OnHyperlinkShow
    _G.ChatFrame_OnHyperlinkShow = function(chatFrame, link, text, button)
        if HandleHyperlinkClick(chatFrame, link, text, button) then
            return
        end
        if origHyperlinkShow then
            return origHyperlinkShow(chatFrame, link, text, button)
        elseif _G.SetItemRef then
            return _G.SetItemRef(link, text, button, chatFrame)
        end
    end
end

local function SkinChatFrames()
    local db = AkameUI.db and AkameUI.db.chat
    if not db or not db.enabled then return end

    InstallHyperlinkHooks()

    -- Mantener pestañas siempre legibles (evitar que Blizzard las oculte con alpha 0.2/0)
    _G.CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA = 1.0
    _G.CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA = 0.90
    _G.CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA = 1.0
    _G.CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA = 1.0

    if not tabHooksInstalled then
        tabHooksInstalled = true
        if FCFTab_UpdateColors then
            hooksecurefunc("FCFTab_UpdateColors", function(tab)
                if tab and AkameUI.db and AkameUI.db.chat and AkameUI.db.chat.enabled then
                    UpdateChatTabAppearance(tab)
                end
            end)
        end
        if FCFTab_UpdateAlpha then
            hooksecurefunc("FCFTab_UpdateAlpha", function(cf)
                if cf and AkameUI.db and AkameUI.db.chat and AkameUI.db.chat.enabled then
                    local tab = _G[(cf:GetName() or "") .. "Tab"]
                    if tab then UpdateChatTabAppearance(tab) end
                end
            end)
        end
        if FCF_Tab_OnClick then
            hooksecurefunc("FCF_Tab_OnClick", function()
                if AkameUI.db and AkameUI.db.chat and AkameUI.db.chat.enabled then
                    UpdateAllChatTabs()
                end
            end)
        end
        if FCF_OpenNewWindow then
            hooksecurefunc("FCF_OpenNewWindow", function()
                if AkameUI.db and AkameUI.db.chat and AkameUI.db.chat.enabled then
                    SkinChatFrames()
                end
            end)
        end
    end

    if ChatFrameMenuButton then ChatFrameMenuButton:Hide(); ChatFrameMenuButton:SetAlpha(0) end
    if FriendsMicroButton then FriendsMicroButton:Hide(); FriendsMicroButton:SetAlpha(0) end
    if CombatLogQuickButtonFrame_CustomTexture then
        CombatLogQuickButtonFrame_CustomTexture:SetTexture(nil)
        CombatLogQuickButtonFrame_CustomTexture:SetAlpha(0)
    end

    local maxWin = NUM_CHAT_WINDOWS or 10
    for i = 1, maxWin do
        local cf = _G["ChatFrame" .. i]
        if cf then
            cf:SetClampedToScreen(false)
            if cf.SetHyperlinksEnabled then cf:SetHyperlinksEnabled(true) end

            -- Aplicar fuente limpia Ellesmere al texto del chat
            if cf.SetFont then
                local fSize = db.fontSize or 12
                cf:SetFont(AkameUI.Media.FONT_REGULAR, fSize, "")
            end
            if cf.SetShadowColor then cf:SetShadowColor(0, 0, 0, 0.95) end
            if cf.SetShadowOffset then cf:SetShadowOffset(1, -1) end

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

            -- Garantizar captura directa de clics en hipervínculos |Hurl:...|
            cf:SetScript("OnHyperlinkClick", function(self, link, text, button)
                if HandleHyperlinkClick(self, link, text, button) then
                    return
                end
                if _G.ChatFrame_OnHyperlinkShow then
                    _G.ChatFrame_OnHyperlinkShow(self, link, text, button)
                elseif _G.SetItemRef then
                    _G.SetItemRef(link, text, button, self)
                end
            end)

            for _, sfx in ipairs({
                "ButtonFrameUpButton", "ButtonFrameDownButton", "ButtonFrameBottomButton",
                "ButtonFrameMinimizeButton", "ButtonFrame",
                "UpButton", "DownButton", "BottomButton",
                "Background", "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture",
                "LeftTexture", "RightTexture", "BottomTexture", "TopTexture",
            }) do
                local b = _G["ChatFrame" .. i .. sfx]
                if b then
                    if b.SetTexture then b:SetTexture(nil) end
                    if b.SetAlpha then b:SetAlpha(0) end
                    if b.Hide then b:Hide() end
                end
            end

            if not origAddMsg[i] and i ~= 2 then
                origAddMsg[i] = cf.AddMessage
                cf.AddMessage = function(self, msg, ...)
                    return origAddMsg[i](self, FormatChatLine(msg), ...)
                end
            end

            SkinChatTab(i)
        end
    end

    if not chatBg and ChatFrame1 then
        chatBg = CreateFrame("Frame", "AkameUI_ChatPanel", ChatFrame1)
        chatBg:SetPoint("TOPLEFT", ChatFrame1, "TOPLEFT", -6, 6)
        chatBg:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", 6, -6)
        chatBg:SetFrameLevel(math.max(0, ChatFrame1:GetFrameLevel() - 1))

        local copyBtn = CreateFrame("Button", nil, chatBg)
        copyBtn:SetSize(50, 18)
        copyBtn:SetPoint("BOTTOMRIGHT", chatBg, "TOPRIGHT", 0, 2)
        copyBtn:SetFrameLevel(ChatFrame1:GetFrameLevel() + 4)
        AkameUI:CreateBackdrop(copyBtn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
        local cfs = copyBtn:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(cfs, 9.5, "OUTLINE", true)
        cfs:SetPoint("CENTER", 0, 0)
        cfs:SetText("Copiar")
        copyBtn:SetAlpha(0.75)
        copyBtn:SetScript("OnEnter", function(self)
            self:SetAlpha(1)
            self:SetBackdropBorderColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        end)
        copyBtn:SetScript("OnLeave", function(self)
            self:SetAlpha(0.75)
            self:SetBackdropBorderColor(AkameUI.Colors.border[1], AkameUI.Colors.border[2], AkameUI.Colors.border[3], 1)
        end)
        copyBtn:SetScript("OnClick", function() OpenCopyChatHistory(SELECTED_CHAT_FRAME or ChatFrame1) end)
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
            AkameUI:SetFont(eb, 12, "", false)
            AkameUI:CreateBackdrop(eb, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
            eb:SetAlpha(0)
            eb:HookScript("OnEditFocusGained", function(self) self:SetAlpha(1) end)
            eb:HookScript("OnEditFocusLost", function(self) self:SetAlpha(0) end)
            eb:HookScript("OnHide", function(self) self:SetAlpha(0) end)
            if ChatEdit_DeactivateChat then
                hooksecurefunc("ChatEdit_DeactivateChat", function(box)
                    if box == eb then box:SetAlpha(0) end
                end)
            end
        end
    end

    EnableClassColorsAllChannels()
    UpdateAllChatTabs()
end

-------------------------------------------------------------------------------
-- 4. XP / Reputation DataBar & Bottom Info DataBar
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
    InstallHyperlinkHooks()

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

    if ChatFrame1 and not chatMover then
        local cw = math.max(300, math.floor((ChatFrame1:GetWidth() or 390) + 12))
        local ch = math.max(120, math.floor((ChatFrame1:GetHeight() or 150) + 12))
        chatMover = CreateFrame("Frame", "AkameUI_ChatMover", UIParent)
        chatMover:SetSize(cw, ch)

        local function ReanchorChatToMover()
            if not ChatFrame1 or not chatMover then return end
            ChatFrame1:SetMovable(true)
            ChatFrame1:SetClampedToScreen(false)
            if ChatFrame1.SetUserPlaced then pcall(ChatFrame1.SetUserPlaced, ChatFrame1, true) end
            ChatFrame1:ClearAllPoints()
            ChatFrame1:SetPoint("TOPLEFT", chatMover, "TOPLEFT", 6, -6)
            ChatFrame1:SetPoint("BOTTOMRIGHT", chatMover, "BOTTOMRIGHT", -6, 6)
            if FCF_SavePositionAndDimensions then
                pcall(FCF_SavePositionAndDimensions, ChatFrame1)
            end
        end

        AkameUI:RegisterMover({
            key = "ChatPanel",
            label = "Panel de Chat",
            frame = chatMover,
            width = cw,
            height = ch,
            defaultPoint = "BOTTOMLEFT",
            defaultX = 16,
            defaultY = 26,
            tab = "chat",
            onMove = ReanchorChatToMover,
        })
    end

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
    ev:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
    ev:RegisterEvent("CHANNEL_UI_UPDATE")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then
            SkinChatFrames()
            ShowFriends()
            if IsInGuild() then GuildRoster() end
        elseif event == "CHAT_MSG_CHANNEL_NOTICE" or event == "CHANNEL_UI_UPDATE" then
            EnableClassColorsAllChannels()
            UpdateAllChatTabs()
            return
        end
        UpdateXPBar()
        UpdateInfoBar()
    end)

    self:Apply()
end

AkameUI:RegisterModule("ChatData", CD)
