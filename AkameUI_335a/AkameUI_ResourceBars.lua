-------------------------------------------------------------------------------
-- AkameUI_ResourceBars.lua (v3.0.0 - Ellesmere Resource & Class Power 3.3.5a)
-- Barra central de Poder (Mana/Ira/Energia/Poder Runico) con colores editables,
-- chispa regla 5s, Mana de Druida en Forma, Puntos de Combo, Runas de DK,
-- Sello/Furia/Sentencia de Paladin, Totems de Chaman, Swing Timer y GCD.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local RB = {}
local holder, powerBar, druidBar, swingBar, gcdBar
local segments = {}
local fiveSecEnd = 0
local lastMana = 0
local swingStart, swingDur = 0, 2.0
local isPreview = false

local RUNE_COLORS = {
    [1] = { 0.92, 0.18, 0.22 }, -- Blood
    [2] = { 0.18, 0.85, 0.35 }, -- Unholy
    [3] = { 0.22, 0.78, 0.98 }, -- Frost
    [4] = { 0.72, 0.28, 0.96 }, -- Death
}

local TOTEM_COLORS = {
    [1] = { 0.94, 0.32, 0.16 }, -- Fire
    [2] = { 0.78, 0.58, 0.22 }, -- Earth
    [3] = { 0.20, 0.62, 0.98 }, -- Water
    [4] = { 0.58, 0.86, 0.98 }, -- Air
}

local function GetPowerRGB(pToken, pType)
    local db = AkameUI.db.resourcebars
    local c = db.powerColors and pToken and db.powerColors[pToken]
    if c then return c[1], c[2], c[3] end
    local info = (pToken and PowerBarColor[pToken]) or PowerBarColor[pType]
    if info then return info.r, info.g, info.b end
    return 0.18, 0.52, 0.96
end

local function FormatPowerText(cur, max, fmt)
    if fmt == "none" then return "" end
    local pct = max > 0 and math.floor((cur / max) * 100 + 0.5) or 0
    if fmt == "cur" then
        return AkameUI:FormatNumber(cur)
    elseif fmt == "curmax" then
        return AkameUI:FormatNumber(cur) .. " / " .. AkameUI:FormatNumber(max)
    elseif fmt == "pct" then
        return pct .. "%"
    end
    return AkameUI:FormatNumber(cur) .. " |cff9ca3af(" .. pct .. "%)|r"
end

local function EnsureSegments(count, totalW, h)
    local gap = 3
    local segW = (totalW - gap * (count - 1)) / count
    for i = 1, count do
        local s = segments[i]
        if not s then
            s = CreateFrame("StatusBar", nil, holder)
            AkameUI:CreateBackdrop(s, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
            s:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
            local bg = AkameUI:CreateSolidTexture(s, "BACKGROUND", 0.05, 0.05, 0.08, 0.92)
            bg:SetAllPoints(s)
            local fs = s:CreateFontString(nil, "OVERLAY")
            AkameUI:SetFont(fs, 8.5, "OUTLINE", true)
            fs:SetPoint("CENTER", 0, 0)
            s.fs = fs
            segments[i] = s
        end
        s:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
        s:SetSize(segW, h)
        s:ClearAllPoints()
        s:SetPoint("BOTTOMLEFT", powerBar, "TOPLEFT", (i - 1) * (segW + gap), 3)
        s:Show()
    end
    for i = count + 1, #segments do
        segments[i]:Hide()
    end
end

local function HideAllSegments()
    for i = 1, #segments do segments[i]:Hide() end
end

local function HasPlayerBuffSubstr(patterns)
    for i = 1, 40 do
        local name, _, _, _, _, dur, exp = UnitBuff("player", i)
        if not name then break end
        local low = name:lower()
        for _, pat in ipairs(patterns) do
            if low:find(pat, 1, true) then
                return true, name, dur or 0, exp or 0
            end
        end
    end
    return false
end

local function UpdateClassResources()
    local db = AkameUI.db.resourcebars
    if not db.classResourceEnabled then
        HideAllSegments()
        return
    end

    local _, cls = UnitClass("player")
    local w = db.width or 250

    if cls == "ROGUE" or (cls == "DRUID" and UnitPowerType("player") == 3) then
        EnsureSegments(5, w, 9)
        local cp = isPreview and 4 or (GetComboPoints("player", "target") or 0)
        for i = 1, 5 do
            local s = segments[i]
            s:SetMinMaxValues(0, 1)
            s.fs:SetText("")
            if i <= cp then
                s:SetValue(1)
                if i == 5 then
                    s:SetStatusBarColor(0.95, 0.16, 0.20)
                elseif i >= 3 then
                    s:SetStatusBarColor(0.96, 0.58, 0.12)
                else
                    s:SetStatusBarColor(0.96, 0.82, 0.18)
                end
            else
                s:SetValue(0)
            end
        end
    elseif cls == "DEATHKNIGHT" then
        EnsureSegments(6, w, 10)
        for i = 1, 6 do
            local s = segments[i]
            local rType = GetRuneType and GetRuneType(i) or ((i <= 2 and 1) or (i <= 4 and 2) or 3)
            local rc = RUNE_COLORS[rType] or RUNE_COLORS[1]
            s:SetStatusBarColor(rc[1], rc[2], rc[3])
            local start, dur, ready = GetRuneCooldown(i)
            if isPreview or ready or not start or dur <= 0 then
                s:SetMinMaxValues(0, 1)
                s:SetValue(1)
                s.fs:SetText("")
            else
                local elapsed = GetTime() - start
                s:SetMinMaxValues(0, dur)
                s:SetValue(math.max(0, math.min(dur, elapsed)))
                local rem = math.max(0, dur - elapsed)
                s.fs:SetText(rem > 0 and string.format("%.0f", rem) or "")
            end
        end
    elseif cls == "PALADIN" then
        local knowsSeal = isPreview or AkameUI:PlayerKnowsAnySpell({ 21084, 20154, 20165, 20166, 20164, 53736, 31801, 20375 })
        local knowsAura = isPreview or ((GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) > 0)
        local knowsJudge, judgeRec = AkameUI:PlayerKnowsAnySpell({ 20271, 53408, 53407 })
        if isPreview then knowsJudge = true end

        local activeSlots = {}
        if knowsSeal then table.insert(activeSlots, "seal") end
        if knowsAura then table.insert(activeSlots, "aura") end
        if knowsJudge then table.insert(activeSlots, "judge") end

        if #activeSlots == 0 then
            HideAllSegments()
            return
        end

        EnsureSegments(#activeSlots, w, 11)
        for idx, kind in ipairs(activeSlots) do
            local seg = segments[idx]
            seg:SetMinMaxValues(0, 1)
            if kind == "seal" then
                local hasSeal, _, _, sExp = HasPlayerBuffSubstr({ "sello", "seal" })
                if isPreview or hasSeal then
                    seg:SetValue(1)
                    seg:SetStatusBarColor(0.96, 0.76, 0.16)
                    local rem = (sExp and sExp > GetTime()) and (sExp - GetTime()) or 0
                    seg.fs:SetText("Sello" .. (rem > 0 and (" " .. AkameUI:FormatTime(rem)) or ""))
                else
                    seg:SetValue(1)
                    seg:SetStatusBarColor(0.45, 0.12, 0.12)
                    seg.fs:SetText("|cffff6666Sin Sello|r")
                end
            elseif kind == "aura" then
                local auraIdx = GetShapeshiftForm() or 0
                if isPreview or auraIdx > 0 then
                    seg:SetValue(1)
                    seg:SetStatusBarColor(0.22, 0.74, 0.96)
                    seg.fs:SetText("Aura OK")
                else
                    seg:SetValue(1)
                    seg:SetStatusBarColor(0.45, 0.12, 0.12)
                    seg.fs:SetText("|cffff6666Sin Aura|r")
                end
            elseif kind == "judge" then
                local jName = (judgeRec and judgeRec.name) or 20271
                local jStart, jDur = GetSpellCooldown(jName)
                if not isPreview and jStart and jStart > 0 and jDur and jDur > 1.6 then
                    local rem = math.max(0, (jStart + jDur) - GetTime())
                    seg:SetMinMaxValues(0, jDur)
                    seg:SetValue(jDur - rem)
                    seg:SetStatusBarColor(0.65, 0.50, 0.15)
                    seg.fs:SetText(string.format("Sent. %.1fs", rem))
                else
                    seg:SetValue(1)
                    seg:SetStatusBarColor(0.18, 0.82, 0.42)
                    seg.fs:SetText("Sentencia")
                end
            end
        end
    elseif cls == "SHAMAN" then
        EnsureSegments(4, w, 10)
        for i = 1, 4 do
            local s = segments[i]
            local tc = TOTEM_COLORS[i]
            s:SetStatusBarColor(tc[1], tc[2], tc[3])
            local _, name, start, dur = GetTotemInfo(i)
            if isPreview then
                s:SetMinMaxValues(0, 1); s:SetValue(0.75); s.fs:SetText("T" .. i)
            elseif name and name ~= "" and dur and dur > 0 then
                local rem = math.max(0, (start + dur) - GetTime())
                s:SetMinMaxValues(0, dur)
                s:SetValue(rem)
                s.fs:SetText(AkameUI:FormatTime(rem))
            else
                s:SetMinMaxValues(0, 1); s:SetValue(0); s.fs:SetText("")
            end
        end
    else
        HideAllSegments()
    end
end

local function UpdatePrimaryBar()
    if not holder then return end
    local db = AkameUI.db.resourcebars
    if not db.enabled then holder:Hide(); return end
    holder:Show()

    if not db.primaryEnabled then
        powerBar:Hide()
    else
        powerBar:Show()
        local pType, pToken = UnitPowerType("player")
        local cur = isPreview and 12450 or (UnitPower("player") or 0)
        local max = isPreview and 16200 or (UnitPowerMax("player") or 1)
        if max <= 0 then max = 1 end
        powerBar:SetMinMaxValues(0, max)
        powerBar:SetValue(cur)
        local r, g, b = GetPowerRGB(pToken, pType)
        powerBar:SetStatusBarColor(r, g, b)
        powerBar.text:SetText(FormatPowerText(cur, max, db.textFormat or "both"))
    end

    -- Druid Mana bar while shapeshifted into Bear/Cat
    local _, cls = UnitClass("player")
    if cls == "DRUID" and db.druidManaEnabled and (isPreview or UnitPowerType("player") ~= 0) then
        local mCur = isPreview and 8400 or (UnitPower("player", 0) or 0)
        local mMax = isPreview and 11000 or (UnitPowerMax("player", 0) or 1)
        if mMax <= 0 then mMax = 1 end
        druidBar:SetMinMaxValues(0, mMax)
        druidBar:SetValue(mCur)
        local r, g, b = GetPowerRGB("MANA", 0)
        druidBar:SetStatusBarColor(r, g, b)
        druidBar.text:SetText(math.floor((mCur / mMax) * 100 + 0.5) .. "% Mana")
        druidBar:Show()
    else
        druidBar:Hide()
    end

    UpdateClassResources()
end

function RB:Apply()
    if not holder then return end
    local db = AkameUI.db.resourcebars
    if not db.enabled then holder:Hide(); return end

    local w, h = db.width or 250, db.height or 15
    holder:SetSize(w, h + 18)
    powerBar:SetSize(w, h)
    powerBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    if powerBar.ticks then
        for i, tk in ipairs(powerBar.ticks) do
            if db.showTicks ~= false then
                tk:ClearAllPoints()
                tk:SetPoint("TOP", powerBar, "TOPLEFT", (w * i) / 4, -1)
                tk:SetPoint("BOTTOM", powerBar, "BOTTOMLEFT", (w * i) / 4, 1)
                tk:Show()
            else
                tk:Hide()
            end
        end
    end
    druidBar:SetSize(w, 8)
    druidBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    swingBar:SetSize(w, 5)
    swingBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    gcdBar:SetSize(w, 3)
    gcdBar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())

    UpdatePrimaryBar()
end

function RB:Init()
    local db = AkameUI.db.resourcebars
    holder = CreateFrame("Frame", "AkameUI_ResourceHolder", UIParent)
    holder:SetSize(db.width, db.height + 18)

    powerBar = CreateFrame("StatusBar", "AkameUI_PrimaryPowerBar", holder)
    powerBar:SetPoint("BOTTOM", holder, "BOTTOM", 0, 0)
    AkameUI:CreateBackdrop(powerBar, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    local pbg = AkameUI:CreateSolidTexture(powerBar, "BACKGROUND", AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.95)
    pbg:SetAllPoints(powerBar)

    local ptxt = powerBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(ptxt, 10.5, "OUTLINE", true)
    ptxt:SetPoint("CENTER", 0, 0)
    powerBar.text = ptxt

    local spark = powerBar:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(AkameUI.Media.CAST_SPARK)
    spark:SetBlendMode("ADD")
    spark:SetSize(12, 24)
    spark:Hide()
    powerBar.spark = spark

    -- Hash lines / marcas de umbral 25%, 50%, 75% estilo EllesmereUI ResourceBars
    powerBar.ticks = {}
    for i = 1, 3 do
        local tk = AkameUI:CreateSolidTexture(powerBar, "OVERLAY", 1, 1, 1, 0.22)
        tk:SetWidth(1)
        powerBar.ticks[i] = tk
    end

    druidBar = CreateFrame("StatusBar", nil, holder)
    druidBar:SetPoint("TOP", powerBar, "BOTTOM", 0, -2)
    AkameUI:CreateBackdrop(druidBar, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    local dtxt = druidBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(dtxt, 8.5, "OUTLINE", false)
    dtxt:SetPoint("CENTER", 0, 0)
    druidBar.text = dtxt
    druidBar:Hide()

    swingBar = CreateFrame("StatusBar", nil, holder)
    swingBar:SetPoint("TOP", powerBar, "BOTTOM", 0, -2)
    AkameUI:CreateBackdrop(swingBar, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    swingBar:SetStatusBarColor(0.88, 0.88, 0.94)
    swingBar:Hide()

    gcdBar = CreateFrame("StatusBar", nil, holder)
    gcdBar:SetPoint("BOTTOM", powerBar, "TOP", 0, 1)
    gcdBar:SetStatusBarColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3])
    gcdBar:Hide()

    AkameUI:RegisterMover({
        key = "ResourceBar",
        label = "Recursos y Poder",
        frame = holder,
        width = 250,
        height = 30,
        defaultPoint = "CENTER",
        defaultX = 0,
        defaultY = -165,
        tab = "resourcebars",
        onPreview = function(on)
            isPreview = on and true or false
            RB:Apply()
        end,
    })

    holder:SetScript("OnUpdate", function(_, _)
        local now = GetTime()
        local rdb = AkameUI.db.resourcebars
        if not rdb or not rdb.enabled then return end

        -- 5s Mana Regen Spark
        if rdb.showFiveSecSpark and fiveSecEnd > now and UnitPowerType("player") == 0 then
            local prog = 1 - ((fiveSecEnd - now) / 5.0)
            powerBar.spark:ClearAllPoints()
            powerBar.spark:SetPoint("CENTER", powerBar, "LEFT", prog * powerBar:GetWidth(), 0)
            powerBar.spark:Show()
        else
            powerBar.spark:Hide()
        end

        -- Weapon Swing Timer
        if rdb.swingTimerEnabled and swingStart > 0 and (now - swingStart) < swingDur then
            swingBar:SetMinMaxValues(0, swingDur)
            swingBar:SetValue(now - swingStart)
            swingBar:Show()
        else
            swingBar:Hide()
        end

        -- GCD Bar
        if rdb.gcdBarEnabled then
            local gs, gd = GetSpellCooldown(61304)
            if gs and gs > 0 and gd and gd > 0 and gd <= 1.6 and (gs + gd) > now then
                gcdBar:SetMinMaxValues(0, gd)
                gcdBar:SetValue(now - gs)
                gcdBar:Show()
            else
                gcdBar:Hide()
            end
        else
            gcdBar:Hide()
        end

        -- Animar Runas / Totems / Paladin CD
        local _, cls = UnitClass("player")
        if cls == "DEATHKNIGHT" or cls == "SHAMAN" or cls == "PALADIN" then
            UpdateClassResources()
        end
    end)

    local ev = CreateFrame("Frame")
    for _, e in ipairs({
        "PLAYER_ENTERING_WORLD", "UNIT_MANA", "UNIT_ENERGY", "UNIT_RAGE",
        "UNIT_RUNIC_POWER", "UNIT_DISPLAYPOWER", "UNIT_COMBO_POINTS",
        "PLAYER_TARGET_CHANGED", "RUNE_POWER_UPDATE", "RUNE_TYPE_UPDATE",
        "PLAYER_TOTEM_UPDATE", "UNIT_AURA", "UPDATE_SHAPESHIFT_FORM",
        "COMBAT_LOG_EVENT_UNFILTERED",
    }) do
        ev:RegisterEvent(e)
    end

    ev:SetScript("OnEvent", function(_, event, arg1, arg2, _, srcGUID)
        if event == "COMBAT_LOG_EVENT_UNFILTERED" then
            if srcGUID == UnitGUID("player") and (arg2 == "SWING_DAMAGE" or arg2 == "SWING_MISSED") then
                swingStart = GetTime()
                swingDur = UnitAttackSpeed("player") or 2.0
            end
            return
        end
        if event == "UNIT_MANA" and arg1 == "player" then
            local cur = UnitPower("player", 0) or 0
            if cur < lastMana and UnitPowerType("player") == 0 then
                fiveSecEnd = GetTime() + 5.0
            end
            lastMana = cur
        end
        UpdatePrimaryBar()
    end)

    self:Apply()
end

AkameUI:RegisterModule("ResourceBars", RB)
