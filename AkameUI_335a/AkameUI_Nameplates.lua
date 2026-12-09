-------------------------------------------------------------------------------
-- AkameUI_Nameplates.lua
-- Lightweight EllesmereUI Nameplate skinner for WoW 3.3.5a (Interface 30300).
-- Scans WorldFrame:GetChildren() every 0.15s via OnUpdate, detects new
-- Blizzard nameplates, and applies fork flat statusbar texture, 1px obsidian
-- border, dark bar track, and EUI_Highway.ttf typography.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local NP = {}
local scannerFrame = nil
local styledPlates = {}
local lastNumChildren = 0

-------------------------------------------------------------------------------
-- Detect WoW 3.3.5a Blizzard Nameplate
-------------------------------------------------------------------------------
local function IsNameplate(frame)
    if not frame or frame:GetName() then return false end
    local _, border = frame:GetRegions()
    if border and border.GetObjectType and border:GetObjectType() == "Texture" then
        if border:GetTexture() == "Interface\\Tooltips\\Nameplate-Border" then
            return true
        end
    end
    return false
end

-------------------------------------------------------------------------------
-- Apply EllesmereUI skin to a single nameplate
-------------------------------------------------------------------------------
local function SkinNameplate(frame)
    if not frame then return end
    local db = AkameUI.db and AkameUI.db.nameplates
    if not db or not db.enabled then return end

    local healthBar, castBar = frame:GetChildren()
    if not healthBar or not healthBar.SetStatusBarTexture then return end

    local threatGlow, healthBorder, castBorder, castNoInterrupt,
          spellIcon, highlight, nameText, levelText,
          bossIcon, raidIcon, eliteIcon = frame:GetRegions()

    local texPath = AkameUI:GetStatusBarTexture()
    local w = db.width or 112
    local h = db.height or 10

    -- Hide classic Blizzard chrome
    if threatGlow then threatGlow:SetTexCoord(0, 0, 0, 0); threatGlow:SetAlpha(0) end
    if healthBorder then healthBorder:SetTexture(""); healthBorder:Hide() end
    if castBorder then castBorder:SetTexture(""); castBorder:Hide() end
    if castNoInterrupt then castNoInterrupt:SetTexture(""); castNoInterrupt:Hide() end
    if highlight then
        highlight:SetTexture(AkameUI.Media.SOLID)
        highlight:SetVertexColor(1, 1, 1, 0.18)
        highlight:SetAllPoints(healthBar)
    end

    -- Health Bar
    healthBar:SetStatusBarTexture(texPath)
    local hpTex = healthBar:GetStatusBarTexture()
    if hpTex then
        hpTex:SetHorizTile(false)
        hpTex:SetVertTile(false)
    end
    healthBar:ClearAllPoints()
    healthBar:SetPoint("CENTER", frame, "CENTER", 0, -4)
    healthBar:SetWidth(w)
    healthBar:SetHeight(h)

    if not healthBar._akameBg then
        local bg = AkameUI:CreateSolidTexture(healthBar, "BACKGROUND",
            AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.92)
        bg:SetAllPoints(healthBar)
        healthBar._akameBg = bg
    end
    AkameUI:CreatePixelBorder(healthBar, AkameUI.Colors.borderDark, 1, 1)

    -- Cast Bar (if present)
    if castBar and castBar.SetStatusBarTexture then
        castBar:SetStatusBarTexture(texPath)
        castBar:ClearAllPoints()
        castBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 0, -4)
        castBar:SetPoint("TOPRIGHT", healthBar, "BOTTOMRIGHT", 0, -4)
        castBar:SetHeight(math.max(6, h - 2))

        if not castBar._akameBg then
            local cbg = AkameUI:CreateSolidTexture(castBar, "BACKGROUND",
                AkameUI.Colors.barBg[1], AkameUI.Colors.barBg[2], AkameUI.Colors.barBg[3], 0.92)
            cbg:SetAllPoints(castBar)
            castBar._akameBg = cbg
        end
        AkameUI:CreatePixelBorder(castBar, AkameUI.Colors.borderDark, 1, 1)

        if spellIcon then
            spellIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            spellIcon:ClearAllPoints()
            spellIcon:SetPoint("RIGHT", castBar, "LEFT", -3, 0)
            spellIcon:SetWidth(h + 6)
            spellIcon:SetHeight(h + 6)
        end
    end

    -- Name & Level Typography (EUI_Highway.ttf)
    if nameText then
        AkameUI:SetFont(nameText, 10, "OUTLINE", false)
        nameText:ClearAllPoints()
        nameText:SetPoint("BOTTOMLEFT", healthBar, "TOPLEFT", -2, 3)
        nameText:SetPoint("BOTTOMRIGHT", healthBar, "TOPRIGHT", -16, 3)
        nameText:SetJustifyH("LEFT")
    end

    if levelText then
        AkameUI:SetFont(levelText, 9, "OUTLINE", false)
        levelText:ClearAllPoints()
        levelText:SetPoint("BOTTOMRIGHT", healthBar, "TOPRIGHT", 2, 3)
        levelText:SetJustifyH("RIGHT")
    end

    if bossIcon then
        bossIcon:ClearAllPoints()
        bossIcon:SetPoint("BOTTOMRIGHT", healthBar, "TOPRIGHT", 2, 2)
        bossIcon:SetWidth(14)
        bossIcon:SetHeight(14)
    end

    if eliteIcon then
        eliteIcon:SetAlpha(0)
        eliteIcon:Hide()
    end

    if raidIcon then
        raidIcon:ClearAllPoints()
        raidIcon:SetPoint("RIGHT", healthBar, "LEFT", -4, 0)
        raidIcon:SetWidth(16)
        raidIcon:SetHeight(16)
    end

    if not frame._akameHooked then
        frame._akameHooked = true
        frame:HookScript("OnShow", function(self)
            if AkameUI.db and AkameUI.db.nameplates.enabled then
                SkinNameplate(self)
            end
        end)
    end

    frame._akameStyled = true
    styledPlates[frame] = true
end

-------------------------------------------------------------------------------
-- WorldFrame scanner (throttled every 0.15s)
-------------------------------------------------------------------------------
local function ScanWorldFrame(...)
    local count = select("#", ...)
    for i = 1, count do
        local child = select(i, ...)
        if child and not child._akameStyled and IsNameplate(child) then
            SkinNameplate(child)
        end
    end
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function NP:Apply()
    if not AkameUI.db then return end
    if AkameUI.db.nameplates.enabled then
        if scannerFrame then scannerFrame:Show() end
        for plate in pairs(styledPlates) do
            SkinNameplate(plate)
        end
        ScanWorldFrame(WorldFrame:GetChildren())
    else
        if scannerFrame then scannerFrame:Hide() end
    end
end

function NP:Init()
    if not scannerFrame then
        scannerFrame = CreateFrame("Frame")
        local elapsedAcc = 0
        scannerFrame:SetScript("OnUpdate", function(_, elapsed)
            elapsedAcc = elapsedAcc + elapsed
            if elapsedAcc < 0.15 then return end
            elapsedAcc = 0

            if not AkameUI.db or not AkameUI.db.nameplates.enabled then return end

            local num = WorldFrame:GetNumChildren()
            if num ~= lastNumChildren then
                lastNumChildren = num
                ScanWorldFrame(WorldFrame:GetChildren())
            end
        end)
    end

    self:Apply()
end

AkameUI:RegisterModule("Nameplates", NP)
