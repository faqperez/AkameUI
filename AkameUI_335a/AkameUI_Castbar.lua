-------------------------------------------------------------------------------
-- AkameUI_Castbar.lua
-- Modern flat EllesmereUI castbar for WoW 3.3.5a (Interface 30300).
-- Styles CastingBarFrame (Player) and TargetFrameSpellBar (Target) using the
-- fork's statusbar texture, cast_spark.tga, 1px obsidian border, crimson
-- accent, left-side spell icon and live cast timer.
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local CB = {}
local hooked = false

-------------------------------------------------------------------------------
-- Apply flat EllesmereUI skin to a Blizzard CastingBar
-------------------------------------------------------------------------------
local function StyleCastbar(bar, isPlayer)
    if not bar then return end
    local db = AkameUI.db.castbar
    if not db.enabled then return end

    local name = bar:GetName()
    local border       = _G[name .. "Border"]
    local borderShield = _G[name .. "BorderShield"]
    local flash        = _G[name .. "Flash"]
    local spark        = _G[name .. "Spark"]
    local icon         = _G[name .. "Icon"]
    local text         = _G[name .. "Text"]

    -- Statusbar texture from the fork
    bar:SetStatusBarTexture(AkameUI:GetStatusBarTexture())
    local barTex = bar:GetStatusBarTexture()
    if barTex then
        barTex:SetHorizTile(false)
        barTex:SetVertTile(false)
    end

    -- Hide classic Blizzard chrome
    if border then border:SetAlpha(0); border:Hide() end
    if borderShield then borderShield:SetAlpha(0); borderShield:Hide() end
    if flash then flash:SetTexture(""); flash:SetAlpha(0) end

    -- Spark from the fork (cast_spark.tga)
    if spark then
        spark:SetTexture(AkameUI.Media.CAST_SPARK)
        spark:SetBlendMode("ADD")
        spark:SetWidth(18)
    end

    -- Size & position for Player Castbar
    if isPlayer then
        local w = db.width or 260
        local h = db.height or 22
        local scale = db.scale or 1.0
        local posY = db.posY or -175

        bar:SetWidth(w)
        bar:SetHeight(h)
        bar:SetScale(scale)
        local savedPos = AkameUI.db.positions and AkameUI.db.positions["Castbar"]
        bar:ClearAllPoints()
        if savedPos and savedPos.point then
            bar:SetPoint(savedPos.point, UIParent, savedPos.point, savedPos.x or 0, savedPos.y or 0)
        else
            bar:SetPoint("CENTER", UIParent, "CENTER", 0, posY)
        end

        if spark then
            spark:SetHeight(h * 1.9)
        end
    else
        bar:SetWidth(185)
        bar:SetHeight(16)
        if spark then
            spark:SetHeight(30)
        end
    end

    -- Obsidian dark backdrop + crisp 1px border
    if not bar._akameBg then
        local bg = AkameUI:CreateSolidTexture(bar, "BACKGROUND",
            AkameUI.Colors.bg[1], AkameUI.Colors.bg[2], AkameUI.Colors.bg[3], 0.94)
        bg:SetAllPoints(bar)
        bar._akameBg = bg
    end
    AkameUI:CreatePixelBorder(bar, AkameUI.Colors.border, 1, 1)

    -- Left-side Spell Icon with 1px obsidian border
    if icon then
        local iconSize = isPlayer and (db.height or 22) or 16
        if not bar._akameIconFrame then
            local iconFrame = CreateFrame("Frame", nil, bar)
            AkameUI:CreateBackdrop(iconFrame, AkameUI.Colors.bg, AkameUI.Colors.border, 1)
            bar._akameIconFrame = iconFrame
        end
        local iconFrame = bar._akameIconFrame
        iconFrame:ClearAllPoints()
        iconFrame:SetPoint("RIGHT", bar, "LEFT", -5, 0)
        iconFrame:SetWidth(iconSize + 2)
        iconFrame:SetHeight(iconSize + 2)

        icon:SetParent(iconFrame)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        if isPlayer and not db.showIcon then
            iconFrame:Hide()
            icon:Hide()
        else
            iconFrame:Show()
            icon:Show()
        end
    end

    -- Clean Spell Name text (left-aligned)
    if text then
        AkameUI:SetFont(text, isPlayer and 11 or 9, "OUTLINE", true)
        text:SetTextColor(AkameUI.Colors.text[1], AkameUI.Colors.text[2], AkameUI.Colors.text[3], 1)
        text:ClearAllPoints()
        text:SetPoint("LEFT", bar, "LEFT", 7, 0)
        text:SetPoint("RIGHT", bar, "RIGHT", -56, 0)
        text:SetJustifyH("LEFT")
    end

    -- Live Cast Timer text (right-aligned)
    if not bar._akameTimer then
        local timer = bar:CreateFontString(nil, "OVERLAY")
        AkameUI:SetFont(timer, isPlayer and 11 or 9, "OUTLINE", false)
        timer:SetTextColor(AkameUI.Colors.textMuted[1], AkameUI.Colors.textMuted[2], AkameUI.Colors.textMuted[3], 1)
        timer:SetPoint("RIGHT", bar, "RIGHT", -7, 0)
        timer:SetJustifyH("RIGHT")
        bar._akameTimer = timer
    end

    if isPlayer and not db.showTime then
        bar._akameTimer:Hide()
    else
        bar._akameTimer:Show()
    end

    -- Akame Crimson bar color
    bar:SetStatusBarColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
end

-------------------------------------------------------------------------------
-- OnUpdate hook for live cast timer & Akame Crimson color enforcement
-------------------------------------------------------------------------------
local function OnCastbarUpdate(self)
    if not AkameUI.db or not AkameUI.db.castbar.enabled then return end

    if self.casting then
        self:SetStatusBarColor(AkameUI.Colors.accent[1], AkameUI.Colors.accent[2], AkameUI.Colors.accent[3], 1)
        if self._akameTimer and self._akameTimer:IsShown() and self.maxValue and self.value then
            local rem = math.max(0, self.maxValue - self.value)
            self._akameTimer:SetText(string.format("%.1f / %.1fs", rem, self.maxValue))
        end
    elseif self.channeling then
        self:SetStatusBarColor(0.88, 0.48, 0.14, 1)
        if self._akameTimer and self._akameTimer:IsShown() and self.value and self.maxValue then
            local rem = math.max(0, self.value)
            self._akameTimer:SetText(string.format("%.1f / %.1fs", rem, self.maxValue))
        end
    elseif self._akameTimer then
        self._akameTimer:SetText("")
    end
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function CB:Apply()
    if not AkameUI.db or not AkameUI.db.castbar.enabled then return end
    StyleCastbar(CastingBarFrame, true)
    StyleCastbar(TargetFrameSpellBar, false)
end

function CB:Init()
    self:Apply()

    if not hooked then
        hooked = true

        if CastingBarFrame then
            CastingBarFrame:HookScript("OnUpdate", OnCastbarUpdate)
            CastingBarFrame:HookScript("OnShow", function(self)
                if AkameUI.db and AkameUI.db.castbar.enabled then
                    local db = AkameUI.db.castbar
                    local savedPos = AkameUI.db.positions and AkameUI.db.positions["Castbar"]
                    self:ClearAllPoints()
                    if savedPos and savedPos.point then
                        self:SetPoint(savedPos.point, UIParent, savedPos.point, savedPos.x or 0, savedPos.y or 0)
                    else
                        self:SetPoint("CENTER", UIParent, "CENTER", 0, db.posY or -175)
                    end
                end
            end)
        end

        if TargetFrameSpellBar then
            TargetFrameSpellBar:HookScript("OnUpdate", OnCastbarUpdate)
        end
    end
end

AkameUI:RegisterModule("Castbar", CB)
