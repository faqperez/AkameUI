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
    local cb = plate.castBar
    if not cb or not cb:IsShown() then
        if plate.castWrap then plate.castWrap:Hide() end
        return
    end

    local db = AkameUI.db.nameplates
    local cols = db.colors
    knownCasterNames[plate.rawName or ""] = true

    plate.castWrap:SetSize(db.width, db.castHeight)
    plate.castWrap:Show()

    cb:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local uninterruptible = plate.castShield and plate.castShield:IsShown()

    -- Resolver nombre del hechizo (desde target/focus/mouseover o CombatLog)
    local spellLabel = activeCastByMobName[plate.rawName or ""]
    if plate.isTarget and UnitExists("target") then
        spellLabel = UnitCastingInfo("target") or UnitChannelInfo("target") or spellLabel
    end

    local cur, max = cb:GetValue(), select(2, cb:GetMinMaxValues())
    local rem = (max and cur) and math.max(0, max - cur) or 0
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

local function UpdatePlate(frame)
    local plate = plates[frame]
    if not plate or not AkameUI.db or not AkameUI.db.nameplates.enabled then return end
    local db = AkameUI.db.nameplates

    plate.rawName = plate.origName:GetText() or ""
    local lvl = plate.origLevel:GetText() or ""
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
        castShield = castShield,
        spellIcon = spellIcon,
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

    -- Ocultar arte viejo de Blizzard manteniendo healthBar funcional en 0 alpha
    for _, reg in ipairs({ threatGlow, healthBorder, castBorder, highlightTex, nameText, levelText, bossIcon, eliteIcon }) do
        if reg then
            reg:SetTexture(nil)
            reg:SetAlpha(0)
            reg:Hide()
        end
    end
    if castShield then castShield:SetAlpha(0) end
    healthBar:SetStatusBarTexture("")
    healthBar:SetAlpha(0)

    local c = CreateFrame("Frame", nil, frame)
    c:SetPoint("CENTER", frame, "CENTER", 0, 0)
    c:SetSize(136, 13)
    AkameUI:CreateBackdrop(c, AkameUI.Colors.bg, { 0.08, 0.08, 0.12, 1 }, 1)
    p.container = c

    local hp = CreateFrame("StatusBar", nil, c)
    hp:SetPoint("TOPLEFT", 1, -1)
    hp:SetPoint("BOTTOMRIGHT", -1, 1)
    hp:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local hpBg = AkameUI:CreateSolidTexture(hp, "BACKGROUND", 0.05, 0.05, 0.08, 0.92)
    hpBg:SetAllPoints(hp)
    p.customHP = hp

    local nameFS = hp:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(nameFS, 10, "OUTLINE", true)
    nameFS:SetPoint("BOTTOMLEFT", c, "TOPLEFT", 0, 2)
    nameFS:SetPoint("BOTTOMRIGHT", c, "TOPRIGHT", -24, 2)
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

    if raidIcon then
        raidIcon:ClearAllPoints()
        raidIcon:SetSize(18, 18)
        raidIcon:SetPoint("RIGHT", c, "LEFT", -14, 0)
    end

    -- Contenedor limpio para la Castbar debajo de la placa
    local cw = CreateFrame("Frame", nil, c)
    cw:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, -2)
    cw:SetPoint("TOPRIGHT", c, "BOTTOMRIGHT", 0, -2)
    cw:SetHeight(11)
    AkameUI:CreateBackdrop(cw, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
    cw:Hide()
    p.castWrap = cw

    castBar:SetParent(cw)
    castBar:ClearAllPoints()
    castBar:SetPoint("TOPLEFT", cw, "TOPLEFT", 13, -1)
    castBar:SetPoint("BOTTOMRIGHT", cw, "BOTTOMRIGHT", -1, 1)

    if spellIcon then
        spellIcon:SetParent(cw)
        spellIcon:ClearAllPoints()
        spellIcon:SetPoint("TOPLEFT", cw, "TOPLEFT", 1, -1)
        spellIcon:SetSize(11, 9)
        AkameUI:SkinIcon(spellIcon)
    end

    local cShield = cw:CreateTexture(nil, "OVERLAY")
    cShield:SetTexture(AkameUI.Media.CAST_SHIELD)
    cShield:SetSize(12, 12)
    cShield:SetPoint("RIGHT", cw, "LEFT", -2, 0)
    cShield:Hide()
    p.customShield = cShield

    local castNameFS = castBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(castNameFS, 8.5, "OUTLINE", true)
    castNameFS:SetPoint("LEFT", castBar, "LEFT", 3, 0)
    castNameFS:SetJustifyH("LEFT")
    p.castNameFS = castNameFS

    local castTimeFS = castBar:CreateFontString(nil, "OVERLAY")
    AkameUI:SetFont(castTimeFS, 8.5, "OUTLINE", false)
    castTimeFS:SetPoint("RIGHT", castBar, "RIGHT", -2, 0)
    p.castTimeFS = castTimeFS

    plates[frame] = p
    frame:HookScript("OnShow", UpdatePlate)
    UpdatePlate(frame)
end

local function IsBlizzardNameplate(frame)
    if frame:GetName() then return false end
    local _, r2 = frame:GetRegions()
    if not r2 or r2:GetObjectType() ~= "Texture" then return false end
    return r2:GetTexture() == "Interface\\Tooltips\\Nameplate-Border"
end

function NP:Apply()
    for frame in pairs(plates) do
        if frame:IsShown() then UpdatePlate(frame) end
    end
end

function NP:Init()
    local scanner = CreateFrame("Frame")
    local scanAcc = 0
    scanner:SetScript("OnUpdate", function(_, elapsed)
        if not (AkameUI.db and AkameUI.db.nameplates and AkameUI.db.nameplates.enabled) then return end
        local num = WorldFrame:GetNumChildren()
        if num ~= lastChildCount then
            lastChildCount = num
            for i = 1, num do
                local child = select(i, WorldFrame:GetChildren())
                if child and not plates[child] and IsBlizzardNameplate(child) then
                    HookNameplate(child)
                end
            end
        end
        scanAcc = scanAcc + elapsed
        if scanAcc >= 0.08 then
            scanAcc = 0
            for frame in pairs(plates) do
                if frame:IsShown() then UpdatePlate(frame) end
            end
        end
    end)

    scanner:RegisterEvent("PLAYER_LOGIN")
    scanner:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    scanner:SetScript("OnEvent", function(_, event, _, subEvent, _, srcName, srcFlags, _, _, _, _, spellName)
        if event == "PLAYER_LOGIN" then
            if AkameUI.db and AkameUI.db.nameplates and AkameUI.db.nameplates.enabled and IsAddOnLoaded and IsAddOnLoaded("TidyPlates") then
                if _G.TidyPlatesCore and _G.TidyPlatesCore.SetScript then
                    _G.TidyPlatesCore:SetScript("OnUpdate", nil)
                    _G.TidyPlatesCore:UnregisterAllEvents()
                end
                pcall(DisableAddOn, "TidyPlates")
                pcall(DisableAddOn, "TidyPlates_ThreatPlates")
            end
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
