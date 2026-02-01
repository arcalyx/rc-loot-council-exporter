local addon = LibStub("AceAddon-3.0"):GetAddon("RCLootCouncil")
local RCVotingFrame = addon:GetModule("RCVotingFrame")

local ExportModule = addon:NewModule("RCExportSession", "AceHook-3.0", "AceTimer-3.0", "AceEvent-3.0")
local session = 1

---------------------------------------------------------
-- JSON Escape (minimal)
---------------------------------------------------------
local function jsonEscape(str)
    str = tostring(str)
    str = str:gsub("\\", "\\\\")
    str = str:gsub("\"", "\\\"")
    str = str:gsub("\n", "\\n")
    return str
end

---------------------------------------------------------
-- Copy Frame
---------------------------------------------------------
local function ShowCopyFrame(text)
    local f = CreateFrame("Frame", "RCExportCopyFrame", UIParent, "BackdropTemplate")
    f:SetSize(700, 500)
    f:SetPoint("CENTER")
    f:SetBackdrop({ bgFile = "Interface/DialogFrame/UI-DialogBox-Background" })
    f:SetFrameStrata("DIALOG")

    local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 50)

    local eb = CreateFrame("EditBox", nil, scroll)
    eb:SetFontObject(ChatFontNormal)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(true)
    eb:SetWidth(650)
    eb:SetText(text or "")
    eb:HighlightText()
    eb:SetScript("OnEscapePressed", function() f:Hide() end)

    scroll:SetScrollChild(eb)

    local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    close:SetText("Close")
    close:SetSize(90, 25)
    close:SetPoint("BOTTOM", f, "BOTTOM", 0, 10)
    close:SetScript("OnClick", function() f:Hide() end)

    f:Show()
end

---------------------------------------------------------
-- Export Voting Data (NDJSON, minimal)
---------------------------------------------------------
local function ExportVotingData()
    local lootTable = addon:GetLootTable()

    if not lootTable or #lootTable == 0 then
        print("|cffff0000[Export] Keine Sessions gefunden.|r")
        return
    end

    local VF = addon:GetActiveModule("votingframe")
    if not VF then
        print("|cffff0000[Export] VotingFrame-Modul nicht aktiv.|r")
        return
    end

    local lines = {}

    for sessionIndex, itemInfo in ipairs(lootTable) do
        -----------------------------------------------------
        -- ItemID ermitteln (deine Logik, unverändert)
        -----------------------------------------------------
        local itemLink = itemInfo.link or itemInfo.itemLink
        local itemID

        if itemInfo.itemID then
            itemID = itemInfo.itemID
        elseif itemLink then
            itemID = tonumber(itemLink:match("item:(%d+)"))
        elseif itemInfo.name then
            local _, link = GetItemInfo(itemInfo.name)
            if link then
                itemID = tonumber(link:match("item:(%d+)"))
            end
        end

        -----------------------------------------------------
        -- Nur wenn itemID vorhanden, exportieren
        -----------------------------------------------------
        if itemID then
            -- Item Header
            lines[#lines + 1] = string.format('{"type":"item","itemID":%d}', itemID)

            -- Votes
            for name in addon:GroupIterator() do
                local responseId = VF:GetCandidateData(sessionIndex, name, "response")

                if responseId then
                    lines[#lines + 1] = string.format(
                        '{"type":"vote","itemID":%d,"characterName":"%s","responseId":%d}',
                        itemID,
                        jsonEscape(name),
                        responseId
                    )
                end
            end
        end
    end

    ShowCopyFrame(table.concat(lines, "\n"))
end

---------------------------------------------------------
-- Add Export Button (UNVERÄNDERT)
---------------------------------------------------------
function ExportModule:AddExportButton()
    local f = RCVotingFrame:GetFrame()
    if not f then return end
    if f.ExportSessionButton then return end

    local btn = CreateFrame("Button", nil, f.content, "UIPanelButtonTemplate")
    btn:SetText("Export Session")
    btn:SetSize(130, 25)

    -- button links vom Disenchant
    btn:SetPoint("RIGHT", f.disenchant, "LEFT", -10, 0)

    btn:SetScript("OnClick", ExportVotingData)

    f.ExportSessionButton = btn
end

---------------------------------------------------------
-- Initialization (UNVERÄNDERT)
---------------------------------------------------------
function ExportModule:OnInitialize()
    if not RCVotingFrame.scrollCols then
        return self:ScheduleTimer("OnInitialize", 0.5)
    end

    self:SecureHook(RCVotingFrame, "OnEnable", "AddExportButton")
end

---------------------------------------------------------
-- Enable (UNVERÄNDERT)
---------------------------------------------------------
function ExportModule:OnEnable()
    self:RegisterMessage("RCSessionChangedPre", function(_, s)
        session = s
    end)

    local f = RCVotingFrame:GetFrame()
    if f then
        self:AddExportButton()
    end
end
