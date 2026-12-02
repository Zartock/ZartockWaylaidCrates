-- Zartock Waylaid Crates
--
-- When you talk to an NPC that offers "A Sealed Crate", the quest is picked,
-- accepted, completed and rewarded on its own, and picked again as long as the
-- NPC keeps offering it, so every crate you carry gets handed in.
--
-- It stops by itself when the quest can no longer be completed (no crates
-- left), and it never chooses between several rewards: if the quest offers a
-- choice, the reward window stays open for you.
--
-- Hold Shift while talking to the NPC to do it by hand. /zwc turns the
-- hand-in on or off, /zwc pack the packing button (see Packing.lua).

local ADDON_NAME, ns = ...

-- Quest titles this addon hands in, compared without regard to case.
local QUEST_TITLES = {
    ["a sealed crate"] = true,
};

-- After the last turn-in, wait this long for another one before printing how
-- many were handed in.
local REPORT_DELAY = 2;

local db;
local turnedIn = 0;
local reportTimer;

local function Print(msg)
    print("|cff33ccffZartock Waylaid Crates:|r " .. msg);
end

local function IsWanted(title)
    return type(title) == "string" and QUEST_TITLES[title:lower()] == true;
end

local function Active()
    return db and db.enabled and not IsShiftKeyDown();
end

local function Report()
    reportTimer = nil;
    if turnedIn > 0 then
        Print(("handed in %d time%s."):format(turnedIn, turnedIn == 1 and "" or "s"));
    end
    turnedIn = 0;
end

local function CountTurnIn()
    turnedIn = turnedIn + 1;
    if reportTimer then
        reportTimer:Cancel();
    end
    reportTimer = C_Timer.NewTimer(REPORT_DELAY, Report);
end

-- Gossip window (an NPC that also talks): finished active quests first, then
-- available ones.
local function OnGossipShow()
    for _, info in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
        if info.isComplete and IsWanted(info.title) then
            C_GossipInfo.SelectActiveQuest(info.questID);
            return;
        end
    end
    for _, info in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
        if IsWanted(info.title) then
            C_GossipInfo.SelectAvailableQuest(info.questID);
            return;
        end
    end
end

-- Quest greeting window (an NPC that only lists quests).
local function OnQuestGreeting()
    for i = 1, GetNumActiveQuests() do
        local title, isComplete = GetActiveTitle(i);
        if isComplete and IsWanted(title) then
            SelectActiveQuest(i);
            return;
        end
    end
    for i = 1, GetNumAvailableQuests() do
        if IsWanted(GetAvailableTitle(i)) then
            SelectAvailableQuest(i);
            return;
        end
    end
end

local function OnQuestDetail()
    if IsWanted(GetTitleText()) then
        AcceptQuest();
    end
end

local function OnQuestProgress()
    if not IsWanted(GetTitleText()) then
        return;
    end
    if IsQuestCompletable() then
        CompleteQuest();
    else
        -- Out of crates: leave the window as it is and stop here, so the
        -- quest is not picked again and again.
        Report();
    end
end

local function OnQuestComplete()
    if not IsWanted(GetTitleText()) then
        return;
    end
    local choices = GetNumQuestChoices();
    if choices > 1 then
        Print("this quest offers a choice of rewards, pick one yourself.");
        return;
    end
    GetQuestReward(choices);
    CountTurnIn();
end

local handlers = {
    GOSSIP_SHOW = OnGossipShow,
    QUEST_GREETING = OnQuestGreeting,
    QUEST_DETAIL = OnQuestDetail,
    QUEST_PROGRESS = OnQuestProgress,
    QUEST_COMPLETE = OnQuestComplete,
};

local frame = CreateFrame("Frame");
frame:RegisterEvent("ADDON_LOADED");
for event in pairs(handlers) do
    frame:RegisterEvent(event);
end

frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            ZartockWaylaidCratesDB = ZartockWaylaidCratesDB or {};
            db = ZartockWaylaidCratesDB;
            if db.enabled == nil then
                db.enabled = true;
            end
            ns.db = db;
            ns.OnPackingLoaded();
            frame:UnregisterEvent("ADDON_LOADED");
        end
        return;
    end
    if Active() then
        handlers[event]();
    end
end);

SLASH_ZARTOCKWAYLAIDCRATES1 = "/zwc";
SlashCmdList.ZARTOCKWAYLAIDCRATES = function(msg)
    if msg:lower():match("^%s*pack%s*$") then
        Print(ns.TogglePacking() and "packing button on." or "packing button off.");
        return;
    end
    db.enabled = not db.enabled;
    Print(db.enabled and "hand-in on." or "hand-in off.");
end;
