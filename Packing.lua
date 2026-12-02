-- Crate packing
--
-- A Waylaid Crate is packed by using it and then clicking one of the goods it
-- accepts in your bags. The game only lets an addon use items from a key
-- press or a click, so this is a button (and a key binding for it): every
-- press finds the next crate in your bags and a stack of goods big enough for
-- it, and does both clicks at once with a macro:
--
--     /use <bag> <slot of the crate>
--     /use <bag> <slot of the goods>
--
-- The second /use lands on the goods because the crate is waiting for a
-- target at that moment. Packing then takes a short cast, after which the
-- sealed crate is in the bags; press again for the next one.
--
-- The button only shows while you carry a crate you can pack. Shift-drag it to
-- move it. /zwc pack hides or shows it.

local ADDON_NAME, ns = ...

local BUTTON_NAME = "ZartockWaylaidCratesPackButton";

BINDING_HEADER_ZARTOCKWAYLAIDCRATES = "Zartock Waylaid Crates";
_G["BINDING_NAME_CLICK " .. BUTTON_NAME .. ":LeftButton"] = "Pack the next crate";

-- Goods each crate accepts: any one of these, { count, itemID }. Item IDs as
-- of WoW Forever 1.60.1. The crates are found by name as well, in case a
-- crate of another quality has its own item ID.
local CRATES = {
    { id = 248702, name = "Apprentice Fabrics", { 2, 4231 }, { 20, 2996 } },
    { id = 248703, name = "Apprentice Ingots", { 20, 2840 }, { 20, 3576 }, { 10, 2841 } },
    { id = 248704, name = "Apprentice Parts", { 16, 4359 }, { 16, 4361 }, { 4, 4363 } },
    { id = 248685, name = "Apprentice Curiosities", { 20, 10940 }, { 4, 10939 }, { 6, 10978 }, { 2, 11084 } },
    { id = 248682, name = "Apprentice Herbs", { 20, 2447 }, { 20, 765 }, { 10, 2449 }, { 10, 785 }, { 10, 2450 } },
    { id = 248683, name = "Apprentice Ore", { 20, 2770 }, { 20, 2771 } },
    { id = 248684, name = "Apprentice Textiles", { 40, 2589 }, { 20, 2318 } },
    { id = 248705, name = "Journeyman Fabrics", { 6, 2997 }, { 10, 4305 }, { 2, 4233 } },
    { id = 248706, name = "Journeyman Ingots", { 10, 2842 }, { 20, 3575 } },
    { id = 248707, name = "Journeyman Parts", { 8, 4371 }, { 7, 4375 }, { 4, 4382 }, { 45, 10558 } },
    { id = 248689, name = "Journeyman Curiosities", { 20, 11083 }, { 4, 11082 }, { 6, 11138 }, { 2, 11139 } },
    { id = 248686, name = "Journeyman Herbs", { 10, 3820 }, { 10, 2453 }, { 10, 3355 }, { 10, 3369 }, { 10, 3356 } },
    { id = 248687, name = "Journeyman Ore", { 10, 2775 }, { 20, 2772 } },
    { id = 248688, name = "Journeyman Textiles", { 20, 2592 }, { 40, 4306 }, { 20, 2319 } },
    { id = 248708, name = "Expert Fabrics", { 8, 4339 }, { 2, 4236 } },
    { id = 248709, name = "Expert Ingots", { 20, 3860 }, { 15, 3859 }, { 10, 3577 } },
    { id = 248710, name = "Expert Parts", { 8, 4387 }, { 5, 10559 }, { 12, 10560 }, { 5, 10561 } },
    { id = 248694, name = "Expert Curiosities", { 20, 11137 }, { 4, 11135 }, { 6, 11177 }, { 2, 11178 } },
    { id = 248690, name = "Earthly Expert Herbs", { 20, 3357 }, { 10, 3818 }, { 10, 3821 }, { 10, 3358 } },
    { id = 248691, name = "Flowering Expert Herbs", { 10, 3819 }, { 10, 4625 }, { 20, 8831 }, { 10, 8836 } },
    { id = 248692, name = "Expert Ore", { 10, 2776 }, { 20, 3858 } },
    { id = 248693, name = "Expert Textiles", { 40, 4338 }, { 20, 4234 } },
    { id = 248711, name = "Artisan Fabrics", { 8, 14048 }, { 2, 8172 } },
    { id = 248712, name = "Artisan Ingots", { 2, 11371 }, { 10, 6037 }, { 20, 12359 } },
    { id = 248713, name = "Artisan Parts", { 5, 15994 }, { 5, 18631 }, { 2, 16000 } },
    { id = 248699, name = "Artisan Curiosities", { 20, 11176 }, { 4, 11175 }, { 6, 14343 }, { 2, 14344 } },
    { id = 248695, name = "Earthly Artisan Herbs", { 10, 13464 }, { 20, 8838 }, { 10, 8839 }, { 10, 8845 }, { 10, 8846 } },
    { id = 248696, name = "Flowering Artisan Herbs", { 20, 13463 }, { 20, 13465 }, { 20, 13466 }, { 20, 13467 } },
    { id = 248697, name = "Artisan Ore", { 10, 7911 }, { 20, 10620 }, { 20, 11370 } },
    { id = 248698, name = "Artisan Textiles", { 40, 14047 }, { 20, 4304 }, { 20, 8170 } },
};

local cratesByID, cratesByName = {}, {};
for _, crate in ipairs(CRATES) do
    cratesByID[crate.id] = crate;
    cratesByName[("Waylaid Crate: " .. crate.name):lower()] = crate;
end

local function CrateFor(info)
    local crate = cratesByID[info.itemID];
    if crate then
        return crate;
    end
    local name = info.hyperlink and info.hyperlink:match("%[(.-)%]");
    return name and cratesByName[name:lower()];
end

local function LastBag()
    return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4;
end

-- Everything in the bags: the crates in bag order, and per item ID its
-- stacks, each { bag, slot, count }.
local function ScanBags()
    local crates, stacks = {}, {};
    for bag = 0, LastBag() do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot);
            if info and info.itemID then
                local crate = CrateFor(info);
                if crate then
                    -- Crates of one kind can stack: one entry per crate.
                    for _ = 1, info.stackCount or 1 do
                        crates[#crates + 1] = { crate = crate, bag = bag, slot = slot, icon = info.iconFileID };
                    end
                end
                local list = stacks[info.itemID];
                if not list then
                    list = {};
                    stacks[info.itemID] = list;
                end
                list[#list + 1] = { bag = bag, slot = slot, count = info.stackCount or 1 };
            end
        end
    end
    return crates, stacks;
end

-- The stack to put into a crate. The game takes the goods from the one stack
-- that is clicked, so it has to hold the whole amount; of those, the smallest
-- is used, to keep big stacks for crates that need more.
local function GoodsFor(crate, stacks)
    for _, option in ipairs(crate) do
        local need, best = option[1], nil;
        for _, stack in ipairs(stacks[option[2]] or {}) do
            if stack.count >= need and (not best or stack.count < best.count) then
                best = stack;
            end
        end
        if best then
            return best, need;
        end
    end
end

-- Goods for a crate that are all there, but only when stacks are put
-- together: the first option with enough in total, as itemID, need, and the
-- stacks holding it.
local function SplitGoodsFor(crate, stacks)
    for _, option in ipairs(crate) do
        local need, total, list = option[1], 0, {};
        for _, stack in ipairs(stacks[option[2]] or {}) do
            if stack.count > 0 then
                total = total + stack.count;
                list[#list + 1] = stack;
            end
        end
        if total >= need then
            return option[2], need, list;
        end
    end
end

-- Takes `need` goods out of the given stacks, so they are not counted twice.
local function TakeFrom(list, need)
    for _, stack in ipairs(list) do
        local take = math.min(stack.count, need);
        stack.count = stack.count - take;
        need = need - take;
    end
end

-- What can be done with the bags as they are:
--   next      the crate to pack next and the stack to pack it with
--   packable  how many crates can be packed right now
--   split     crates that could be packed if stacks were put together, per
--             goods: { itemID, need, crates, stacks = "15 + 5" }
--   icon      a crate icon for the button
--   kinds     per kind of crate, in bag order: { name, crates, packable, split }
-- Goods one crate uses are taken out of the count, so two crates are not
-- counted on the same goods. Crates that can be packed as is come first.
local function Plan()
    local crates, stacks = ScanBags();
    local plan = { packable = 0, split = {}, kinds = {}, icon = crates[1] and crates[1].icon };
    local kinds = {};
    local function Kind(crate)
        local kind = kinds[crate];
        if not kind then
            kind = { name = crate.name, crates = 0, packable = 0, split = 0 };
            kinds[crate] = kind;
            plan.kinds[#plan.kinds + 1] = kind;
        end
        return kind;
    end
    local waiting = {};
    for _, found in ipairs(crates) do
        local kind = Kind(found.crate);
        kind.crates = kind.crates + 1;
        local stack, need = GoodsFor(found.crate, stacks);
        if stack then
            plan.packable = plan.packable + 1;
            kind.packable = kind.packable + 1;
            if not plan.next then
                plan.next = { crate = found, goods = { bag = stack.bag, slot = stack.slot } };
                plan.icon = found.icon;
            end
            stack.count = stack.count - need;
        else
            waiting[#waiting + 1] = found;
        end
    end
    local byItem = {};
    for _, found in ipairs(waiting) do
        local itemID, need, list = SplitGoodsFor(found.crate, stacks);
        if itemID then
            local entry = byItem[itemID];
            if not entry then
                local counts = {};
                for _, stack in ipairs(list) do
                    counts[#counts + 1] = stack.count;
                end
                entry = { itemID = itemID, need = need, crates = 0, stacks = table.concat(counts, " + ") };
                byItem[itemID] = entry;
                plan.split[#plan.split + 1] = entry;
            end
            entry.crates = entry.crates + 1;
            local kind = Kind(found.crate);
            kind.split = kind.split + 1;
            TakeFrom(list, need);
        end
    end
    plan.splitCount = 0;
    for _, entry in ipairs(plan.split) do
        plan.splitCount = plan.splitCount + entry.crates;
    end
    return plan;
end

local function ItemName(itemID)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID);
    return name or (GetItemInfo and GetItemInfo(itemID)) or ("item " .. itemID);
end

local button = CreateFrame("Button", BUTTON_NAME, UIParent, "SecureActionButtonTemplate");
button:SetSize(40, 40);
button:SetAttribute("type", "macro");
button:SetAttribute("macrotext", "");
button:SetMovable(true);
button:SetClampedToScreen(true);
button:RegisterForDrag("LeftButton");
button:Hide();

button.icon = button:CreateTexture(nil, "ARTWORK");
button.icon:SetAllPoints();
button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD");
button:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress");

button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal");
button.count:SetPoint("BOTTOMRIGHT", -2, 2);

-- Crates that need stacks put together first, in orange.
button.split = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal");
button.split:SetPoint("TOPLEFT", 2, -2);
button.split:SetTextColor(1, 0.6, 0.1);

-- Key bindings and clicks act on key down or key up, the same way as the
-- action bars do.
local function RegisterClicks()
    local down = C_CVar and C_CVar.GetCVarBool and C_CVar.GetCVarBool("ActionButtonUseKeyDown");
    button:RegisterForClicks(down and "AnyDown" or "AnyUp");
end

local function SavePosition()
    local point, _, _, x, y = button:GetPoint();
    ns.db.packPosition = { point = point, x = x, y = y };
end

local function RestorePosition()
    local pos = ns.db.packPosition or { point = "CENTER", x = 0, y = -120 };
    button:ClearAllPoints();
    button:SetPoint(pos.point, UIParent, pos.point, pos.x, pos.y);
end

local refreshPending = false;

-- Shows or hides the button and updates its icon and count. A secure button
-- cannot be shown or hidden in combat, so that waits until combat ends.
local function Refresh()
    if InCombatLockdown() then
        refreshPending = true;
        return;
    end
    refreshPending = false;
    local plan = Plan();
    if (plan.packable == 0 and plan.splitCount == 0) or not ns.db or not ns.db.packEnabled then
        button:Hide();
        return;
    end
    button.icon:SetTexture(plan.icon);
    -- Grey while nothing can be packed until stacks are put together.
    button.icon:SetDesaturated(plan.packable == 0);
    button.count:SetText(plan.packable);
    button.split:SetText(plan.splitCount > 0 and ("+" .. plan.splitCount) or "");
    button:Show();
end

-- Right before a click does anything, point the macro at the next crate and
-- its goods. Out of combat only: in combat the macro cannot be changed.
button:SetScript("PreClick", function(self)
    if InCombatLockdown() then
        return;
    end
    -- While the previous crate is still being packed, a press does nothing.
    if UnitCastingInfo("player") then
        self:SetAttribute("macrotext", "");
        return;
    end
    local plan = Plan();
    local nextPack = plan.next;
    if not nextPack then
        self:SetAttribute("macrotext", "");
        if plan.splitCount > 0 then
            print("|cff33ccffZartock Waylaid Crates:|r put your stacks together first, see the button's tooltip.");
        end
        return;
    end
    self:SetAttribute("macrotext", ("/use %d %d\n/use %d %d"):format(
        nextPack.crate.bag, nextPack.crate.slot, nextPack.goods.bag, nextPack.goods.slot));
end);

button:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() and not InCombatLockdown() then
        self:StartMoving();
    end
end);

button:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing();
    SavePosition();
end);

button:SetScript("OnEnter", function(self)
    local plan = Plan();
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
    if plan.next then
        GameTooltip:SetText("Waylaid Crate: " .. plan.next.crate.crate.name);
        GameTooltip:AddLine("Click to pack it. Shift-drag to move.", 1, 1, 1);
    else
        GameTooltip:SetText("Nothing to pack as your stacks are now.");
    end
    GameTooltip:AddLine(" ");
    for _, kind in ipairs(plan.kinds) do
        local text = ("%s: %d of %d ready"):format(kind.name, kind.packable, kind.crates);
        if kind.split > 0 then
            text = text .. (", +%d after stacking"):format(kind.split);
        end
        GameTooltip:AddLine(text, 0.9, 0.9, 0.9);
    end
    if #plan.split > 0 then
        GameTooltip:AddLine(" ");
        GameTooltip:AddLine(("%d more if you put stacks together:"):format(plan.splitCount), 1, 0.6, 0.1);
        for _, entry in ipairs(plan.split) do
            GameTooltip:AddLine(("%s: %d in one stack, you have %s"):format(
                ItemName(entry.itemID), entry.need, entry.stacks), 1, 1, 1, true);
        end
    end
    GameTooltip:AddLine("A key for this is under Key Bindings > AddOns.", 0.8, 0.8, 0.8, true);
    GameTooltip:Show();
end);

button:SetScript("OnLeave", GameTooltip_Hide);

-- Bags fire several updates in a row; refresh once they settle.
local refreshQueued = false;
local function QueueRefresh()
    if refreshQueued then
        return;
    end
    refreshQueued = true;
    C_Timer.After(0.2, function()
        refreshQueued = false;
        Refresh();
    end);
end

local events = CreateFrame("Frame");
events:RegisterEvent("BAG_UPDATE_DELAYED");
events:RegisterEvent("PLAYER_REGEN_ENABLED");
events:RegisterEvent("CVAR_UPDATE");
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if refreshPending then
            Refresh();
        end
    elseif event == "CVAR_UPDATE" then
        if not InCombatLockdown() then
            RegisterClicks();
        end
    else
        QueueRefresh();
    end
end);

-- Called by Core.lua once the saved variables are loaded.
function ns.OnPackingLoaded()
    if ns.db.packEnabled == nil then
        ns.db.packEnabled = true;
    end
    RegisterClicks();
    RestorePosition();
    QueueRefresh();
end

function ns.TogglePacking()
    ns.db.packEnabled = not ns.db.packEnabled;
    Refresh();
    return ns.db.packEnabled;
end
