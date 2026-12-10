-------------------------------------------------------------------------------
-- AkameUI_Meters.lua (v3.0.0 - Ellesmere Damage / DPS / HPS / Threat Meter)
-- Medidor integrado ligero estilo EllesmereUI: DPS, Dano, Sanacion y Amenaza.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local MT = {}
local win
local bars = {}
local actors = {}
local combatStart = 0
local inFight = false
local isPreview = false

local MODES = { "dps", "damage", "hps", "threat" }
local MODE_LABELS = {
    dps    = "MEDIDOR: DPS",
    damage = "MEDIDOR: DANO TOTAL",
    hps    = "MEDIDOR: SANACION (HPS)",
    threat = "MEDIDOR: AMENAZA (%)",
}

local function ResetMeterData()
    wipe(actors)
    combatStart = GetTime()
end

local function RecordValue(name, classFile, dmg, heal)
    if not name or name == "" then return end
    if not actors[name] then
        actors[name] = { name = name, class = classFile, damage = 0, heal = 0 }
    end
    actors[name].damage = actors[name].damage + (dmg or 0)
    actors[name].heal   = actors[name].heal + (heal or 0)
    if classFile and not actors[name].class then
        actors[name].class = classFile
    end
end

local function LookupGroupClass(name)
    if name == UnitName("player") then return select(2, UnitClass("player")) end
    if UnitExists("pet") and name == UnitName("pet") then return select(2, UnitClass("player")) end
    for i = 1, GetNumRaidMembers() do
        if UnitName("raid" .. i) == name then return select(2, UnitClass("raid" .. i)) end
    end
    for i = 1, GetNumPartyMembers() do
        if UnitName("party" .. i) == name then return select(2, UnitClass("party" .. i)) end
    end
    return nil
end

local function EnsureMeterBar(idx, w)
    local b = bars[idx]
    if not b then
        b = CreateFrame("StatusBar", nil, win)
        b:SetHeight(16)
        b:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
        local bg = AkameUI:CreateSolidTexture(b, "BACKGROUND", 0.06, 0.06, 0.09, 0.92)
        bg:SetAllPoints(b)

        local lfs = b:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(lfs, 9.5, "OUTLINE", true)
        lfs:SetPoint("LEFT", 4, 0)
        b.leftFS = lfs

        local rfs = b:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(rfs, 9.5, "OUTLINE", false)
        rfs:SetPoint("RIGHT", -4, 0)
        b.rightFS = rfs

        bars[idx] = b
    end
    b:SetWidth(w - 8)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", win, "TOPLEFT", 4, -24 - (idx - 1) * 18)
    b:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    return b
end

local function RenderMeter()
    if not win then return end
    local db = AkameUI.db.meters
    if not db.enabled or (not db.visible and not isPreview) then
        win:Hide()
        return
    end
    win:SetSize(db.width or 230, db.height or 175)
    win:Show()

    local mode = db.mode or "dps"
    win.titleFS:SetText(MODE_LABELS[mode] or "MEDIDOR")

    local rows = {}
    local dur = math.max(1, (inFight and (GetTime() - combatStart)) or math.max(1, GetTime() - combatStart))

    if isPreview then
        rows = {
            { name = UnitName("player") or "Vermupala", class = select(2, UnitClass("player")) or "PALADIN", val = 6420, label = "6.4k" },
            { name = "Jaina",       class = "MAGE",        val = 5810, label = "5.8k" },
            { name = "Shadowrogue", class = "ROGUE",       val = 5190, label = "5.2k" },
            { name = "Arthasdk",    class = "DEATHKNIGHT", val = 4320, label = "4.3k" },
        }
    elseif mode == "threat" then
        if UnitExists("target") then
            local units = { "player", "pet" }
            for i = 1, GetNumPartyMembers() do table.insert(units, "party" .. i) end
            for i = 1, GetNumRaidMembers() do table.insert(units, "raid" .. i) end
            local seen = {}
            for _, u in ipairs(units) do
                if UnitExists(u) then
                    local uname = UnitName(u)
                    if uname and not seen[uname] then
                        seen[uname] = true
                        local _, _, threatPct = UnitDetailedThreatSituation(u, "target")
                        if threatPct and threatPct > 0 then
                            table.insert(rows, {
                                name = uname,
                                class = select(2, UnitClass(u)),
                                val = threatPct,
                                label = string.format("%.0f%%", threatPct),
                            })
                        end
                    end
                end
            end
        end
    else
        for _, a in pairs(actors) do
            local raw = (mode == "hps") and a.heal or a.damage
            if raw > 0 then
                local v = (mode == "damage") and raw or (raw / dur)
                table.insert(rows, {
                    name = a.name,
                    class = a.class,
                    val = v,
                    label = AkameUI:FormatNumber(v),
                })
            end
        end
    end

    table.sort(rows, function(a, b) return a.val > b.val end)
    local top = rows[1] and rows[1].val or 1
    if top <= 0 then top = 1 end

    local maxRows = math.min(8, math.floor(((db.height or 175) - 28) / 18))
    for i = 1, maxRows do
        local item = rows[i]
        if item then
            local b = EnsureMeterBar(i, db.width or 230)
            b:SetMinMaxValues(0, top)
            b:SetValue(item.val)
            local c = item.class and RAID_CLASS_COLORS[item.class] or { r = 0.85, g = 0.20, b = 0.22 }
            b:SetStatusBarColor(c.r, c.g, c.b)
            b.leftFS:SetText(string.format("%d. %s", i, item.name))
            b.rightFS:SetText(item.label)
            b:Show()
        elseif bars[i] then
            bars[i]:Hide()
        end
    end
    for i = maxRows + 1, #bars do bars[i]:Hide() end
end

function AkameUI:ToggleMeter()
    if not self.db or not self.db.meters then return end
    self.db.meters.visible = not self.db.meters.visible
    RenderMeter()
end

function MT:Apply()
    RenderMeter()
end

function MT:Init()
    local db = AkameUI.db.meters
    combatStart = GetTime()

    win = CreateFrame("Frame", "AkameUI_MeterFrame", UIParent)
    win:SetSize(db.width, db.height)
    AkameUI:CreateBackdrop(win, AkameUI.Colors.bg, AkameUI.Colors.border, 1)

    local accent = AkameUI:CreateSolidTexture(win, "OVERLAY", AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 0.9)
    accent:SetPoint("TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", -1, -1)
    accent:SetHeight(1)

    local modeBtn = CreateFrame("Button", nil, win)
    modeBtn:SetSize(150, 18)
    modeBtn:SetPoint("TOPLEFT", 6, -3)
    local tfs = modeBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(tfs, 9.5, "OUTLINE", true)
    tfs:SetPoint("LEFT", 0, 0)
    win.titleFS = tfs
    modeBtn:SetScript("OnClick", function()
        local cur = AkameUI.db.meters.mode or "dps"
        for i, m in ipairs(MODES) do
            if m == cur then
                AkameUI.db.meters.mode = MODES[(i % #MODES) + 1]
                break
            end
        end
        RenderMeter()
    end)

    local rstBtn = CreateFrame("Button", nil, win)
    rstBtn:SetSize(38, 15)
    rstBtn:SetPoint("TOPRIGHT", -6, -4)
    AkameUI:CreateBackdrop(rstBtn, AkameUI.Colors.panel, AkameUI.Colors.border, 1)
    local rfs = rstBtn:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(rfs, 8.5, "", true)
    rfs:SetPoint("CENTER", 0, 0)
    rfs:SetText("Reset")
    rstBtn:SetScript("OnClick", function()
        ResetMeterData()
        RenderMeter()
    end)

    AkameUI:RegisterMover({
        key = "Meter",
        label = "Medidor DPS / Amenaza",
        frame = win,
        width = 230,
        height = 175,
        defaultPoint = "BOTTOMRIGHT",
        defaultX = -16,
        defaultY = 46,
        tab = "meters",
        onPreview = function(on)
            isPreview = on and true or false
            RenderMeter()
        end,
    })

    local acc = 0
    local ev = CreateFrame("Frame")
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc >= 0.35 then
            acc = 0
            if win:IsShown() then RenderMeter() end
        end
    end)

    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    ev:SetScript("OnEvent", function(_, event, _, subEvent, _, srcName, srcFlags, _, _, _, arg9, _, _, arg12)
        if event == "PLAYER_REGEN_DISABLED" then
            inFight = true
            if AkameUI.db.meters.autoResetCombat then ResetMeterData() end
        elseif event == "PLAYER_REGEN_ENABLED" then
            inFight = false
        elseif event == "COMBAT_LOG_EVENT_UNFILTERED" and srcName and srcFlags then
            -- Solo registrar miembros aliados/jugador/mascota (AFFILIATION_MINE/PARTY/RAID = 0x7)
            if bit.band(srcFlags, 0x00000007) == 0 then return end
            if subEvent == "SWING_DAMAGE" then
                RecordValue(srcName, LookupGroupClass(srcName), tonumber(arg9) or 0, 0)
            elseif subEvent == "RANGE_DAMAGE" or subEvent == "SPELL_DAMAGE" or subEvent == "SPELL_PERIODIC_DAMAGE" then
                RecordValue(srcName, LookupGroupClass(srcName), tonumber(arg12) or 0, 0)
            elseif subEvent == "SPELL_HEAL" or subEvent == "SPELL_PERIODIC_HEAL" then
                RecordValue(srcName, LookupGroupClass(srcName), 0, tonumber(arg12) or 0)
            end
        end
    end)

    self:Apply()
end

AkameUI:RegisterModule("Meters", MT)
