-------------------------------------------------------------------------------
-- AkameUI_Nameplates.lua (v3.0.0 - Full Ellesmere Nameplates for WoW 3.3.5a)
-- Placas personalizables por tipo de enemigo (Hostil, Caster/Mana, Elite/Jefe,
-- Neutral, Amistoso, Jugador por Clase, Agro Tank/DPS, Execute <20%) + Barra de
-- Casteo con diferenciacion visual de CORTE DE CAST vs INMUNE (Escudo) + Debuffs.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local NP = {}
local plates = {}
local knownCasterNames = {}
local activeCastByMobName = {}
local lastChildCount = 0

-------------------------------------------------------------------------------
-- Detector de Mobs de Misión (Matar / Drop) para WotLK 3.3.5a (esMX + enUS)
-------------------------------------------------------------------------------
local activeQuestTitles = {}
local activeQuestObjectives = {} -- [questTitle] = { { kind, rem, normDesc, rawDesc }, ... }
local questKillByNormName = {}
local questMobTooltipCache = {} -- [mobName] = { questTitle, kind, rem, objIdx } or false
local questScanTip = nil

local function StripColorCodes(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return s:gsub("^%s+", ""):gsub("%s+$", "")
end

local function NormalizeMobKey(s)
    if type(s) ~= "string" then return "" end
    s = StripColorCodes(s):lower()
    -- Quitar prefijo de guión y contador al inicio (ej. "- 1/5 Zombi descerebrado" o "1/5 Zombi descerebrado")
    s = s:gsub("^%-?%s*%d+%s*/%s*%d+%s+", "")
    -- Quitar contador al final (ej. "Zombi descerebrado: 1/5")
    s = s:gsub(":%s*%d+%s*/%s*%d+.*$", "")
    s = s:gsub("%s+muert[oa]s?$", "")
    s = s:gsub("%s+asesinad[oa]s?$", "")
    s = s:gsub("%s+derrotad[oa]s?$", "")
    s = s:gsub("%s+slain$", "")
    s = s:gsub("%s+killed$", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s
end

local function ScanActiveQuestLog()
    wipe(activeQuestTitles)
    wipe(activeQuestObjectives)
    wipe(questKillByNormName)

    local numEntries = GetNumQuestLogEntries and GetNumQuestLogEntries() or 0
    for q = 1, numEntries do
        local title, _, _, _, isHeader, _, isComplete = GetQuestLogTitle(q)
        if title and not isHeader and isComplete ~= 1 then
            activeQuestTitles[title] = true
            local objs = {}
            local numObj = GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(q) or 0
            for o = 1, numObj do
                local desc, objType, finished = GetQuestLogLeaderBoard(o, q)
                if desc and not finished then
                    local cur, req = desc:match("(%d+)%s*/%s*(%d+)")
                    cur, req = tonumber(cur) or 0, tonumber(req) or 1
                    local rem = math.max(0, req - cur)
                    if rem > 0 then
                        local isKill = (objType == "monster" or objType == "event" or objType == "slay")
                        local key = NormalizeMobKey(desc)
                        objs[o] = { kind = isKill and "kill" or "drop", rem = rem, cur = cur, req = req, norm = key }
                        if isKill and key ~= "" then
                            questKillByNormName[key] = objs[o]
                            if key:sub(-1) == "s" and #key > 4 then
                                questKillByNormName[key:sub(1, -2)] = objs[o]
                            end
                        end
                    end
                end
            end
            activeQuestObjectives[title] = objs
        end
    end

    -- Actualizar en vivo las entradas ya cacheadas SIN borrarlas (evita parpadeo al matar/lootear)
    for mobName, entry in pairs(questMobTooltipCache) do
        if type(entry) == "table" and entry.questTitle then
            local objs = activeQuestObjectives[entry.questTitle]
            local updated = nil
            if objs then
                if entry.objIdx and objs[entry.objIdx] then
                    updated = objs[entry.objIdx]
                else
                    for _, oInfo in pairs(objs) do
                        if oInfo.kind == entry.kind then
                            updated = oInfo
                            break
                        end
                    end
                end
            end
            if updated and updated.rem > 0 then
                entry.rem = updated.rem
                entry.cur = updated.cur
                entry.req = updated.req
            else
                questMobTooltipCache[mobName] = nil
            end
        elseif entry == false then
            -- Limpiar negativos antiguos al cambiar misiones activas
            questMobTooltipCache[mobName] = nil
        end
    end
end

local function ScanUnitQuestTooltip(unit)
    if not unit or not UnitExists(unit) or UnitIsPlayer(unit) then return end
    local uName = UnitName(unit)
    if not uName or uName == "" then return end

    if not questScanTip then
        questScanTip = CreateFrame("GameTooltip", "AkameUI_NPQuestScanTip", UIParent, "GameTooltipTemplate")
    end
    questScanTip:SetOwner(UIParent, "ANCHOR_NONE")
    questScanTip:ClearLines()
    questScanTip:SetUnit(unit)

    local currentQuest = nil
    local best = nil
    local nLines = questScanTip:NumLines() or 0
    if nLines < 2 then return end
    for i = 2, nLines do
        local fs = _G["AkameUI_NPQuestScanTipTextLeft" .. i]
        local raw = fs and fs:GetText()
        local txt = StripColorCodes(raw or "")
        if txt ~= "" then
            if activeQuestTitles[txt] then
                currentQuest = txt
            elseif currentQuest then
                local cur, req = txt:match("(%d+)%s*/%s*(%d+)")
                if cur and req then
                    cur, req = tonumber(cur), tonumber(req)
                    local rem = req - cur
                    if rem > 0 then
                        local normLine = NormalizeMobKey(txt)
                        local normUnit = NormalizeMobKey(uName)
                        local isKill = txt:lower():find("muert", 1, true) or txt:lower():find("slain", 1, true) or txt:lower():find("killed", 1, true) or (normUnit ~= "" and normLine:find(normUnit, 1, true))
                        local matchedIdx = nil
                        local objs = activeQuestObjectives[currentQuest]
                        if objs then
                            for idx, oInfo in pairs(objs) do
                                if oInfo.norm == normLine or (oInfo.cur == cur and oInfo.req == req) then
                                    matchedIdx = idx
                                    isKill = (oInfo.kind == "kill")
                                    break
                                end
                            end
                        end
                        best = {
                            questTitle = currentQuest,
                            objIdx = matchedIdx,
                            kind = isKill and "kill" or "drop",
                            rem = rem,
                            cur = cur,
                            req = req,
                        }
                        break
                    end
                end
            end
        end
    end
    if best then
        questMobTooltipCache[uName] = best
    else
        questMobTooltipCache[uName] = nil
    end
end

local function GetQuestInfoForMob(rawName)
    if not rawName or rawName == "" then return nil end
    local cached = questMobTooltipCache[rawName]
    if type(cached) == "table" and cached.rem and cached.rem > 0 then
        return cached
    end
    local norm = NormalizeMobKey(rawName)
    if questKillByNormName[norm] then
        return questKillByNormName[norm]
    end
    -- Coincidencia parcial segura para variantes (ej. "Esqueleto armadóseo" vs "Esqueletos armadóseos")
    for k, info in pairs(questKillByNormName) do
        if #k >= 5 and (norm:find(k, 1, true) or k:find(norm, 1, true)) then
            return info
        end
    end
    return nil
end

-------------------------------------------------------------------------------
-- Detección de Rol Tank en WotLK 3.3.5a (Furia Justa / Oso / Actitud Def. / Escarcha)
-------------------------------------------------------------------------------
local function IsPlayerTanking()
    local mode = AkameUI.db.nameplates.threatMode
    if mode == "tank" then return true end
    if mode == "dps" then return false end
    local _, cls = UnitClass("player")
    local form = GetShapeshiftForm() or 0
    if cls == "WARRIOR" and form == 2 then return true end
    if cls == "DRUID" and form == 1 then return true end
    if cls == "DEATHKNIGHT" and form == 2 then return true end
    if cls == "PALADIN" then
        for i = 1, 40 do
            local name, _, icon = UnitBuff("player", i)
            if not name then break end
            if icon and icon:find("SealOfFury", 1, true) then return true end
        end
    end
    return false
end

-------------------------------------------------------------------------------
-- Clasificación Inteligente de Color de Nameplate en 3.3.5a
-------------------------------------------------------------------------------
local function MatchClassFromRGB(r, g, b)
    for _, c in pairs(RAID_CLASS_COLORS) do
        if math.abs(r - c.r) < 0.05 and math.abs(g - c.g) < 0.05 and math.abs(b - c.b) < 0.05 then
            return c.r, c.g, c.b
        end
    end
    return nil
end

local function ComputePlateColor(plate)
    local db = AkameUI.db.nameplates
    local cols = db.colors
    local r, g, b = plate.origR or 1, plate.origG or 0, plate.origB or 0
    local name = plate.rawName or ""

    -- 1. Tapped (gris reclamado por otro)
    if r > 0.45 and r < 0.58 and g > 0.45 and g < 0.58 and b > 0.45 and b < 0.58 then
        return cols.tapped[1], cols.tapped[2], cols.tapped[3]
    end

    -- 2. Amistoso NPC (verde puro) o Jugador aliado (azul puro)
    if (g > 0.85 and r < 0.20 and b < 0.20) or (b > 0.85 and r < 0.20 and g < 0.20) then
        return cols.friendly[1], cols.friendly[2], cols.friendly[3]
    end

    -- 3. Neutral (amarillo puro)
    if r > 0.85 and g > 0.80 and b < 0.20 then
        return cols.neutral[1], cols.neutral[2], cols.neutral[3]
    end

    -- 4. Jugador Enemigo con Color de Clase
    if db.classColorPlayers and not (r > 0.90 and g < 0.12 and b < 0.12) then
        local cr, cg, cb = MatchClassFromRGB(r, g, b)
        if cr then return cr, cg, cb end
    end

    -- 5. Fase Execute (<20% HP) en enemigos
    local cur, max = plate.healthBar:GetValue(), select(2, plate.healthBar:GetMinMaxValues())
    local pct = (max and max > 0) and ((cur / max) * 100) or 100
    if db.executeEnabled and pct > 0 and pct <= (db.executePct or 20) then
        return cols.execute[1], cols.execute[2], cols.execute[3]
    end

    -- 6. Threat / Agro en combate (usando threatGlow nativo de Blizzard 3.3.5a)
    if db.threatMode ~= "off" and UnitAffectingCombat("player") and plate.threatGlow then
        local isTank = IsPlayerTanking()
        if plate.threatGlow:IsShown() then
            local tr, tg = plate.threatGlow:GetVertexColor()
            if tr and tr > 0.8 and tg and tg < 0.25 then
                -- Tiene el agro directo
                local tc = isTank and cols.tankAggro or cols.tankNoAggro
                return tc[1], tc[2], tc[3]
            elseif tr and tr > 0.8 and tg and tg >= 0.25 then
                -- Transición / ganando o perdiendo agro
                return cols.tankLosing[1], cols.tankLosing[2], cols.tankLosing[3]
            end
        elseif isTank and plate.isInCombatMob then
            return cols.tankNoAggro[1], cols.tankNoAggro[2], cols.tankNoAggro[3]
        end
    end

    -- 7. Caster / Mob con Maná o Casteando (Prioridad de Corte)
    if db.detectCasters and (plate.castBar:IsShown() or knownCasterNames[name]) then
        return cols.caster[1], cols.caster[2], cols.caster[3]
    end

    -- 8. Élite o Jefe
    if (plate.eliteIcon and plate.eliteIcon:IsShown()) or (plate.bossIcon and plate.bossIcon:IsShown()) then
        return cols.elite[1], cols.elite[2], cols.elite[3]
    end

    -- 9. Hostil estándar
    return cols.hostile[1], cols.hostile[2], cols.hostile[3]
end

-------------------------------------------------------------------------------
-- Debuffs sobre la placa del Objetivo actual
-------------------------------------------------------------------------------
local function UpdatePlateDebuffs(plate, isTarget)
    plate.debuffs = plate.debuffs or {}
    if not isTarget or not AkameUI.db.nameplates.showDebuffs or not UnitExists("target") then
        for i = 1, #plate.debuffs do plate.debuffs[i]:Hide() end
        return
    end

    local shown = 0
    for i = 1, 16 do
        if shown >= 5 then break end
        local name, _, icon, count, _, dur, exp, caster = UnitDebuff("target", i)
        if not name then break end
        if caster == "player" or caster == "pet" then
            shown = shown + 1
            local d = plate.debuffs[shown]
            if not d then
                d = CreateFrame("Frame", nil, plate.container)
                d:SetSize(18, 18)
                AkameUI:CreateBackdrop(d, AkameUI.Colors.bg, AkameUI.Colors.accent, 1)
                local ic = d:CreateTexture(nil, "ARTWORK")
                ic:SetPoint("TOPLEFT", 1, -1)
                ic:SetPoint("BOTTOMRIGHT", -1, 1)
                AkameUI:SkinIcon(ic)
                d.icon = ic
                local tfs = d:CreateFontString(nil, "OVERLAY")
                AkameUI:SetFont(tfs, 8.5, "OUTLINE", true)
                tfs:SetPoint("CENTER", 0, 0)
                d.timeFS = tfs
                plate.debuffs[shown] = d
            end
            d:ClearAllPoints()
            d:SetPoint("BOTTOMLEFT", plate.container, "TOPLEFT", (shown - 1) * 20, 14)
            d.icon:SetTexture(icon)
            local rem = (exp and dur and dur > 0) and math.max(0, exp - GetTime()) or 0
            d.timeFS:SetText(rem > 0 and AkameUI:FormatTime(rem) or ((count and count > 1) and tostring(count) or ""))
            d:Show()
        end
    end
    for i = shown + 1, #plate.debuffs do plate.debuffs[i]:Hide() end
end

-------------------------------------------------------------------------------
-- Construcción y Actualización de cada Nameplate 3.3.5a
-------------------------------------------------------------------------------
local function StyleCastbarOnPlate(plate)
    local origCB = plate.castBar
    if not origCB or not origCB:IsShown() then
        if plate.castWrap then plate.castWrap:Hide() end
        return
    end

    local db = AkameUI.db.nameplates
    local cols = db.colors
    knownCasterNames[plate.rawName or ""] = true

    origCB:SetStatusBarTexture("")
    origCB:SetAlpha(0)

    local cb = plate.customCastBar
    plate.castWrap:SetSize(plate.container:GetWidth(), db.castHeight or 11)
    plate.castWrap:Show()

    cb:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local minV, maxV = origCB:GetMinMaxValues()
    local curV = origCB:GetValue() or 0
    if not maxV or maxV <= 0 then maxV = 1 end
    cb:SetMinMaxValues(minV or 0, maxV)
    cb:SetValue(curV)

    local spTex = plate.spellIcon and plate.spellIcon:GetTexture()
    if spTex and spTex ~= "" then
        plate.customSpellIcon:SetTexture(spTex)
        plate.customSpellIcon:Show()
    else
        plate.customSpellIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        plate.customSpellIcon:Show()
    end

    local uninterruptible = plate.castShield and plate.castShield:IsShown()

    -- Resolver nombre del hechizo (desde target/focus/mouseover o CombatLog)
    local spellLabel = activeCastByMobName[plate.rawName or ""]
    if plate.isTarget and UnitExists("target") then
        local tSpell, _, _, _, _, _, _, _, tNotInt = UnitCastingInfo("target")
        if not tSpell then
            tSpell, _, _, _, _, _, _, tNotInt = UnitChannelInfo("target")
        end
        if tSpell then
            spellLabel = tSpell
            if tNotInt ~= nil then uninterruptible = tNotInt and true or false end
        end
    end

    local rem = math.max(0, maxV - curV)
    plate.castTimeFS:SetText(rem > 0 and string.format("%.1fs", rem) or "")

    if uninterruptible then
        local uc = cols.castUninterruptible
        cb:SetStatusBarColor(uc[1], uc[2], uc[3])
        plate.castWrap:SetBackdropBorderColor(0.45, 0.45, 0.50, 1)
        plate.customShield:Show()
        plate.castNameFS:SetText("|cffcbd5e1" .. (spellLabel or "Casteando") .. " [INMUNE]|r")
    else
        local ic = cols.castInterruptible
        cb:SetStatusBarColor(ic[1], ic[2], ic[3])
        plate.castWrap:SetBackdropBorderColor(ic[1], ic[2], ic[3], 1)
        plate.customShield:Hide()
        plate.castNameFS:SetText("|cfffff3c4" .. (spellLabel or "Casteando") .. "|r |cfff59e0b[CORTAR]|r")
    end
end

local function SuppressBlizzardPlateArt(p)
    -- En WotLK 3.3.5a, SetTexCoord(0,0,0,0) oculta texturas de C++ sin romper :IsShown() ni :GetVertexColor(),
    -- y SetWidth(0.001) + SetAlpha(0) oculta FontStrings sin llamar :SetTexture() (que daba error en FontString).
    for _, tex in ipairs({ p.threatGlow, p.healthBorder, p.castBorder, p.castShield, p.bossIcon, p.eliteIcon, p.spellIcon }) do
        if tex and tex.SetTexCoord then
            tex:SetTexCoord(0, 0, 0, 0)
        end
    end
    if p.spellIcon and p.spellIcon.SetWidth then p.spellIcon:SetWidth(0.001) end
    if p.highlightTex and p.highlightTex.SetTexture then
        p.highlightTex:SetTexture(nil)
        p.highlightTex:SetAlpha(0)
    end
    if p.origName then
        if p.origName.SetWidth then p.origName:SetWidth(0.001) end
        if p.origName.SetAlpha then p.origName:SetAlpha(0) end
    end
    if p.origLevel then
        if p.origLevel.SetWidth then p.origLevel:SetWidth(0.001) end
        if p.origLevel.SetAlpha then p.origLevel:SetAlpha(0) end
    end
    if p.healthBar then
        p.healthBar:SetStatusBarTexture("")
        p.healthBar:SetAlpha(0)
    end
    if p.castBar then
        p.castBar:SetStatusBarTexture("")
        p.castBar:SetAlpha(0)
    end
    if p.frame and p.frame.extended then
        p.frame.extended:SetAlpha(0)
        p.frame.extended:Hide()
    end
end

local function UpdatePlate(frame)
    local plate = plates[frame]
    if not plate or not AkameUI.db or not AkameUI.db.nameplates.enabled then return end
    local db = AkameUI.db.nameplates

    SuppressBlizzardPlateArt(plate)
    plate.origR, plate.origG, plate.origB = plate.healthBar:GetStatusBarColor()

    plate.rawName = (plate.origName and plate.origName:GetText()) or ""
    local lvl = (plate.origLevel and plate.origLevel:GetText()) or ""
    local isBoss = plate.bossIcon and plate.bossIcon:IsShown()
    local isElite = plate.eliteIcon and plate.eliteIcon:IsShown()

    local hasTarget = UnitExists("target")
    local isTarget = hasTarget and (frame:GetAlpha() == 1) and (UnitName("target") == plate.rawName)
    plate.isTarget = isTarget

    local scale = isTarget and (db.targetScale or 1.15) or 1.0
    local w = math.floor((db.width or 136) * scale + 0.5)
    local h = math.floor((db.height or 13) * scale + 0.5)
    plate.container:SetSize(w, h)
    plate.container:SetAlpha((not hasTarget or isTarget) and 1.0 or (db.nonTargetAlpha or 0.78))

    if isTarget then
        plate.container:SetBackdropBorderColor(1, 1, 1, 1)
        if db.showTargetArrows then
            plate.arrowL:Show(); plate.arrowR:Show()
        else
            plate.arrowL:Hide(); plate.arrowR:Hide()
        end
        if UnitPowerType("target") == 0 and (UnitPowerMax("target", 0) or 0) > 0 and not UnitIsPlayer("target") then
            knownCasterNames[plate.rawName] = true
        end
    else
        plate.container:SetBackdropBorderColor(0.08, 0.08, 0.12, 1)
        plate.arrowL:Hide(); plate.arrowR:Hide()
    end

    local cur, max = plate.healthBar:GetValue(), select(2, plate.healthBar:GetMinMaxValues())
    if not max or max <= 0 then max = 1 end
    plate.customHP:SetMinMaxValues(0, max)
    plate.customHP:SetValue(cur)
    plate.customHP:SetStatusBarTexture(AkameUI:GetStatusBarTexture())

    plate.isInCombatMob = (cur < max)
    local cr, cg, cb = ComputePlateColor(plate)
    plate.customHP:SetStatusBarColor(cr, cg, cb)

    -- Indicador de Mob de Misión (Matar / Drop) en la placa
    if plate.questBadge then
        local qInfo = (db.showQuestIcon ~= false) and GetQuestInfoForMob(plate.rawName) or nil
        if qInfo and qInfo.rem and qInfo.rem > 0 then
            if qInfo.kind == "drop" then
                plate.questIcon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
                plate.questBadge:SetBackdropBorderColor(0.22, 0.74, 0.97, 1)
                plate.questCountFS:SetTextColor(0.45, 0.88, 1.0)
            else
                plate.questIcon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
                plate.questBadge:SetBackdropBorderColor(0.98, 0.78, 0.14, 1)
                plate.questCountFS:SetTextColor(1.0, 0.86, 0.25)
            end
            plate.questCountFS:SetText(tostring(qInfo.rem))
            plate.questBadge:Show()
            if not isTarget then
                plate.container:SetBackdropBorderColor(0.95, 0.76, 0.16, 0.95)
            end
        else
            plate.questBadge:Hide()
        end
    end

    local prefix = ""
    if db.showLevel then
        if isBoss then
            prefix = "|cfff59e0b?? Jefe|r "
        elseif lvl ~= "" then
            prefix = "|cffcbd5e1" .. lvl .. (isElite and "+|r " or "|r ")
        end
    end
    plate.nameFS:SetText(prefix .. plate.rawName)

    if db.showPercent then
        plate.hpFS:SetText(math.floor((cur / max) * 100 + 0.5) .. "%")
    else
        plate.hpFS:SetText("")
    end

    StyleCastbarOnPlate(plate)
    UpdatePlateDebuffs(plate, isTarget)
end

local function HookNameplate(frame)
    if plates[frame] then return end
    local healthBar, castBar = frame:GetChildren()
    if not healthBar or not castBar then return end

    local threatGlow, healthBorder, castBorder, castShield, spellIcon, highlightTex, nameText, levelText, bossIcon, raidIcon, eliteIcon = frame:GetRegions()
    if not nameText or not healthBorder then return end

    local p = {
        frame = frame,
        healthBar = healthBar,
        castBar = castBar,
        threatGlow = threatGlow,
        healthBorder = healthBorder,
        castBorder = castBorder,
        castShield = castShield,
        spellIcon = spellIcon,
        highlightTex = highlightTex,
        origName = nameText,
        origLevel = levelText,
        bossIcon = bossIcon,
        raidIcon = raidIcon,
        eliteIcon = eliteIcon,
    }

    -- Capturar el color original de reacción/clase cada vez que Blizzard lo cambie
    p.origR, p.origG, p.origB = healthBar:GetStatusBarColor()
    hooksecurefunc(healthBar, "SetStatusBarColor", function(_, r, g, b)
        p.origR, p.origG, p.origB = r, g, b
    end)

    SuppressBlizzardPlateArt(p)

    local c = CreateFrame("Frame", nil, frame)
    c:SetPoint("CENTER", frame, "CENTER", 0, 0)
    c:SetSize(136, 13)
    c:SetFrameLevel(math.max(1, frame:GetFrameLevel() + 2))
    AkameUI:CreateBackdrop(c, AkameUI.Colors.bg, { 0.08, 0.08, 0.12, 1 }, 1)
    p.container = c

    local hp = CreateFrame("StatusBar", nil, c)
    hp:SetPoint("TOPLEFT", 1, -1)
    hp:SetPoint("BOTTOMRIGHT", -1, 1)
    hp:SetFrameLevel(c:GetFrameLevel() + 1)
    hp:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local hpBg = AkameUI:CreateSolidTexture(hp, "BACKGROUND", 0.05, 0.05, 0.08, 0.92)
    hpBg:SetAllPoints(hp)
    p.customHP = hp

    local nameFS = hp:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(nameFS, 10, "OUTLINE", true)
    nameFS:SetPoint("BOTTOMLEFT", c, "TOPLEFT", 0, 2)
    nameFS:SetPoint("BOTTOMRIGHT", c, "TOPRIGHT", -2, 2)
    nameFS:SetJustifyH("LEFT")
    nameFS:SetWordWrap(false)
    p.nameFS = nameFS

    local hpFS = hp:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(hpFS, 9, "OUTLINE", false)
    hpFS:SetPoint("RIGHT", hp, "RIGHT", -3, 0)
    p.hpFS = hpFS

    local arrowL = c:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(arrowL, 12, "OUTLINE", true)
    arrowL:SetPoint("RIGHT", c, "LEFT", -3, 0)
    arrowL:SetText("|cff" .. AkameUI.Colors.accentHex .. ">|r")
    arrowL:Hide()
    p.arrowL = arrowL

    local arrowR = c:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(arrowR, 12, "OUTLINE", true)
    arrowR:SetPoint("LEFT", c, "RIGHT", 3, 0)
    arrowR:SetText("|cff" .. AkameUI.Colors.accentHex .. "<|r")
    arrowR:Hide()
    p.arrowR = arrowR

    -- Badge de Misión (Matar: '!' dorado / Drop: bolsa celeste + cantidad restante)
    local qBadge = CreateFrame("Frame", nil, c)
    qBadge:SetSize(28, 16)
    qBadge:SetPoint("RIGHT", c, "LEFT", -12, 0)
    qBadge:SetFrameLevel(c:GetFrameLevel() + 2)
    AkameUI:CreateBackdrop(qBadge, AkameUI.Colors.bg, { 0.98, 0.78, 0.14, 1 }, 1)
    local qIcon = qBadge:CreateTexture(nil, "ARTWORK")
    qIcon:SetSize(13, 13)
    qIcon:SetPoint("LEFT", qBadge, "LEFT", 2, 0)
    AkameUI:SkinIcon(qIcon)
    local qCnt = qBadge:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(qCnt, 9.5, "OUTLINE", true)
    qCnt:SetPoint("RIGHT", qBadge, "RIGHT", -2, 0)
    qBadge:Hide()
    p.questBadge = qBadge
    p.questIcon = qIcon
    p.questCountFS = qCnt

    if raidIcon then
        raidIcon:ClearAllPoints()
        raidIcon:SetSize(18, 18)
        raidIcon:SetPoint("RIGHT", c, "LEFT", -14, 0)
    end

    -- Contenedor independiente para la Castbar debajo de la placa (sin reparentar castBar C++)
    local cw = CreateFrame("Frame", nil, c)
    cw:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, -2)
    cw:SetPoint("TOPRIGHT", c, "BOTTOMRIGHT", 0, -2)
    cw:SetHeight(11)
    cw:SetFrameLevel(c:GetFrameLevel() + 1)
    AkameUI:CreateBackdrop(cw, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    cw:Hide()
    p.castWrap = cw

    local customSpellIcon = cw:CreateTexture(nil, "ARTWORK")
    customSpellIcon:SetPoint("TOPLEFT", cw, "TOPLEFT", 1, -1)
    customSpellIcon:SetSize(11, 9)
    AkameUI:SkinIcon(customSpellIcon)
    p.customSpellIcon = customSpellIcon

    local customCB = CreateFrame("StatusBar", nil, cw)
    customCB:SetPoint("TOPLEFT", cw, "TOPLEFT", 13, -1)
    customCB:SetPoint("BOTTOMRIGHT", cw, "BOTTOMRIGHT", -1, 1)
    customCB:SetFrameLevel(cw:GetFrameLevel() + 1)
    customCB:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local cbBg = AkameUI:CreateSolidTexture(customCB, "BACKGROUND", 0.04, 0.04, 0.06, 0.92)
    cbBg:SetAllPoints(customCB)
    p.customCastBar = customCB

    local cShield = cw:CreateTexture(nil, "OVERLAY")
    cShield:SetTexture(AkameUI.Media.CAST_SHIELD)
    cShield:SetSize(12, 12)
    cShield:SetPoint("RIGHT", cw, "LEFT", -2, 0)
    cShield:Hide()
    p.customShield = cShield

    local castNameFS = customCB:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(castNameFS, 8.5, "OUTLINE", true)
    castNameFS:SetPoint("LEFT", customCB, "LEFT", 3, 0)
    castNameFS:SetJustifyH("LEFT")
    p.castNameFS = castNameFS

    local castTimeFS = customCB:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(castTimeFS, 8.5, "OUTLINE", false)
    castTimeFS:SetPoint("RIGHT", customCB, "RIGHT", -2, 0)
    p.castTimeFS = castTimeFS

    plates[frame] = p
    frame:HookScript("OnShow", UpdatePlate)
    UpdatePlate(frame)
end

local function IsBlizzardNameplate(frame)
    if frame:GetName() then return false end
    local _, r2 = frame:GetRegions()
    if not r2 or r2:GetObjectType() ~= "Texture" then return false end
    local tex = tostring(r2:GetTexture() or ""):lower()
    return tex:find("nameplate%-border") ~= nil
end

local function ScanWorldFramePlates()
    local num = WorldFrame:GetNumChildren()
    lastChildCount = num
    for i = 1, num do
        local child = select(i, WorldFrame:GetChildren())
        if child and not plates[child] and IsBlizzardNameplate(child) then
            local ok, err = pcall(HookNameplate, child)
            if not ok then
                AkameUI:PrintError("Nameplate hook: " .. tostring(err))
            end
        end
    end
end

function NP:Apply()
    ScanWorldFramePlates()
    for frame in pairs(plates) do
        if frame:IsShown() then UpdatePlate(frame) end
    end
end

function NP:Init()
    local scanner = CreateFrame("Frame", nil, WorldFrame)
    local scanAcc = 0
    local deepAcc = 0
    scanner:SetScript("OnUpdate", function(_, elapsed)
        if not (AkameUI.db and AkameUI.db.nameplates and AkameUI.db.nameplates.enabled) then return end
        local num = WorldFrame:GetNumChildren()
        deepAcc = deepAcc + elapsed
        if num ~= lastChildCount or deepAcc >= 1.0 then
            deepAcc = 0
            ScanWorldFramePlates()
        end
        scanAcc = scanAcc + elapsed
        if scanAcc >= 0.06 then
            scanAcc = 0
            for frame in pairs(plates) do
                if frame:IsShown() then UpdatePlate(frame) end
            end
        end
    end)

    scanner:RegisterEvent("PLAYER_LOGIN")
    scanner:RegisterEvent("PLAYER_ENTERING_WORLD")
    scanner:RegisterEvent("PLAYER_TARGET_CHANGED")
    scanner:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    scanner:RegisterEvent("QUEST_LOG_UPDATE")
    scanner:RegisterEvent("UNIT_QUEST_LOG_CHANGED")
    scanner:RegisterEvent("BAG_UPDATE")
    scanner:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    scanner:SetScript("OnEvent", function(_, event, _, subEvent, _, srcName, srcFlags, _, _, _, _, spellName)
        if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
            if AkameUI.db and AkameUI.db.nameplates and AkameUI.db.nameplates.enabled and IsAddOnLoaded and IsAddOnLoaded("TidyPlates") then
                if _G.TidyPlatesCore and _G.TidyPlatesCore.SetScript then
                    _G.TidyPlatesCore:SetScript("OnUpdate", nil)
                    _G.TidyPlatesCore:UnregisterAllEvents()
                end
                pcall(DisableAddOn, "TidyPlates")
                pcall(DisableAddOn, "TidyPlates_ThreatPlates")
                if StaticPopup_Hide then
                    pcall(StaticPopup_Hide, "TidyPlates_ThreatPlates")
                    pcall(StaticPopup_Hide, "TIDYPLATES_THREATPLATES")
                end
            end
            ScanActiveQuestLog()
            ScanWorldFramePlates()
            return
        elseif event == "QUEST_LOG_UPDATE" or event == "UNIT_QUEST_LOG_CHANGED" or event == "BAG_UPDATE" then
            ScanActiveQuestLog()
            if UnitExists("target") then ScanUnitQuestTooltip("target") end
            NP:Apply()
            return
        elseif event == "UPDATE_MOUSEOVER_UNIT" then
            ScanUnitQuestTooltip("mouseover")
            local mName = UnitName("mouseover")
            if mName and questMobTooltipCache[mName] then
                NP:Apply()
            end
            return
        elseif event == "PLAYER_TARGET_CHANGED" then
            ScanUnitQuestTooltip("target")
            NP:Apply()
            return
        end
        if not srcName then return end
        if subEvent == "SPELL_CAST_START" and spellName then
            knownCasterNames[srcName] = true
            activeCastByMobName[srcName] = spellName
        elseif subEvent == "SPELL_CAST_SUCCESS" and srcFlags and bit.band(srcFlags, 0x00000040) ~= 0 then
            knownCasterNames[srcName] = true
        end
    end)
end

AkameUI:RegisterModule("Nameplates", NP)
