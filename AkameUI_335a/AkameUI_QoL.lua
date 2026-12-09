-------------------------------------------------------------------------------
-- AkameUI_QoL.lua
-- Quality of Life suite for WoW 3.3.5a (Interface 30300):
--   1. Auto-sell grey (poor quality == 0) items at merchants (MERCHANT_SHOW).
--   2. Auto-repair armor at repair merchants (CanMerchantRepair).
--   3. Clean chat frames (hides side scroll/menu buttons + mouse wheel scroll).
-------------------------------------------------------------------------------

local AkameUI = _G.AkameUI
if not AkameUI then return end

local QOL = {}
local initialized = false

-------------------------------------------------------------------------------
-- Auto-Sell Grey Items (quality == 0)
-------------------------------------------------------------------------------
local function AutoSellGreyItems()
    local db = AkameUI.db and AkameUI.db.qol
    if not db or not db.enabled or not db.autoSellGrey then return end

    local totalCopper = 0
    local itemsSold = 0

    for bag = 0, 4 do
        local numSlots = GetContainerNumSlots(bag)
        if numSlots and numSlots > 0 then
            for slot = 1, numSlots do
                local link = GetContainerItemLink(bag, slot)
                if link then
                    local _, _, quality, _, _, _, _, _, _, _, sellPrice = GetItemInfo(link)
                    if quality == 0 and sellPrice and sellPrice > 0 then
                        local _, count = GetContainerItemInfo(bag, slot)
                        count = count or 1
                        UseContainerItem(bag, slot)
                        totalCopper = totalCopper + (sellPrice * count)
                        itemsSold = itemsSold + count
                    end
                end
            end
        end
    end

    if itemsSold > 0 then
        AkameUI:Print("Vendidos " .. itemsSold .. " objeto(s) gris(es) por " .. AkameUI:FormatMoney(totalCopper) .. ".")
    end
end

-------------------------------------------------------------------------------
-- Auto-Repair Armor
-------------------------------------------------------------------------------
local function AutoRepairArmor()
    local db = AkameUI.db and AkameUI.db.qol
    if not db or not db.enabled or not db.autoRepair then return end
    if not CanMerchantRepair() then return end

    local cost, canRepair = GetRepairAllCost()
    if not canRepair or not cost or cost <= 0 then return end

    if db.useGuildRepair and IsInGuild() and CanGuildBankRepair() then
        local guildMoney = GetGuildBankWithdrawMoney() or 0
        if guildMoney == -1 or guildMoney >= cost then
            RepairAllItems(1)
            AkameUI:Print("Armadura reparada (banco de hermandad) por " .. AkameUI:FormatMoney(cost) .. ".")
            return
        end
    end

    if GetMoney() >= cost then
        RepairAllItems(0)
        AkameUI:Print("Armadura reparada por " .. AkameUI:FormatMoney(cost) .. ".")
    else
        AkameUI:Print("|cffff5555Oro insuficiente|r para reparar (" .. AkameUI:FormatMoney(cost) .. ").")
    end
end

-------------------------------------------------------------------------------
-- Clean Chat Frames (hide annoying side buttons + enable mouse wheel scroll)
-------------------------------------------------------------------------------
local function HideChatButton(btn)
    if not btn then return end
    btn:Hide()
    btn:SetAlpha(0)
    if not btn._akameHooked then
        btn._akameHooked = true
        btn:SetScript("OnShow", function(self)
            if AkameUI.db and AkameUI.db.qol and AkameUI.db.qol.enabled and AkameUI.db.qol.cleanChat then
                self:Hide()
            end
        end)
    end
end

local function CleanChatFrames()
    local db = AkameUI.db and AkameUI.db.qol
    if not db or not db.enabled or not db.cleanChat then return end

    HideChatButton(ChatFrameMenuButton)
    HideChatButton(FriendsMicroButton)

    local maxChat = NUM_CHAT_WINDOWS or 7
    for i = 1, maxChat do
        local cf = _G["ChatFrame" .. i]
        if cf then
            HideChatButton(_G["ChatFrame" .. i .. "ButtonFrameUpButton"])
            HideChatButton(_G["ChatFrame" .. i .. "ButtonFrameDownButton"])
            HideChatButton(_G["ChatFrame" .. i .. "ButtonFrameBottomButton"])
            HideChatButton(_G["ChatFrame" .. i .. "UpButton"])
            HideChatButton(_G["ChatFrame" .. i .. "DownButton"])
            HideChatButton(_G["ChatFrame" .. i .. "BottomButton"])

            local btnFrame = _G["ChatFrame" .. i .. "ButtonFrame"]
            if btnFrame then
                HideChatButton(btnFrame)
            end

            -- Enable smooth mouse wheel scrolling (Shift = top/bottom)
            cf:EnableMouseWheel(true)
            if not cf._akameWheelHooked then
                cf._akameWheelHooked = true
                cf:SetScript("OnMouseWheel", function(self, delta)
                    if delta > 0 then
                        if IsShiftKeyDown() then
                            self:ScrollToTop()
                        else
                            self:ScrollUp()
                        end
                    elseif delta < 0 then
                        if IsShiftKeyDown() then
                            self:ScrollToBottom()
                        else
                            self:ScrollDown()
                        end
                    end
                end)
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Module Apply & Init
-------------------------------------------------------------------------------
function QOL:Apply()
    if not AkameUI.db or not AkameUI.db.qol then return end
    if AkameUI.db.qol.enabled and AkameUI.db.qol.cleanChat then
        CleanChatFrames()
    end
end

function QOL:Init()
    self:Apply()

    if not initialized then
        initialized = true
        local ev = CreateFrame("Frame")
        ev:RegisterEvent("MERCHANT_SHOW")
        ev:RegisterEvent("PLAYER_ENTERING_WORLD")
        ev:SetScript("OnEvent", function(_, event)
            if not AkameUI.db or not AkameUI.db.qol or not AkameUI.db.qol.enabled then return end
            if event == "MERCHANT_SHOW" then
                AutoSellGreyItems()
                AutoRepairArmor()
            elseif event == "PLAYER_ENTERING_WORLD" then
                CleanChatFrames()
            end
        end)
    end
end

AkameUI:RegisterModule("QoL", QOL)
