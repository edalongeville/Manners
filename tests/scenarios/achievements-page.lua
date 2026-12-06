-- The Achievements page (Modules/Achievements/Board.lua, Achievements.lua's
-- options and layout): where you stand drawn over three tabs (Achievements,
-- Statistics, Notifications), a chip for every kind with how many of it are
-- complete, what to show and Sort by, cards with their goals as pips and the
-- points they are worth, a hidden one keeping its secret, the notification
-- settings with the reason a greyed one gives, and Start this character over
-- with Undo.
--
-- Every scenario name starts with "achievements-page:" so the mutations in
-- tests/mutations/achievements-page.py can name the one that has to catch them.
--
-- Called by scenarios.lua with the addon directory and its helpers.

local dir, H = ...
local fail, load, drive = H.fail, H.load, H.drive

local P = "achievements-page: "

local function press(button)
	local onClick = button and button:GetScript("OnClick")
	if onClick then onClick(button, "LeftButton", false) end
end

-- One session with the window open on Achievements; body(ns, UI, A, W).
local function with(scenario, body)
	Mock.reset()
	MannersAchievementsDB = nil
	local ns = load(scenario)
	if not ns then return end
	drive(scenario, ns)
	local ok, err = pcall(function()
		ns.OpenOptions("achievements", true)
		body(ns, ns.WindowUI, ns.Achievements, ns.WindowWidgets)
		for _, e in ipairs(ns.errors or {}) do
			if not e.expected then fail(scenario, "guarded: " .. tostring(e.where) .. " -> " .. tostring(e.err)) end
		end
	end)
	Mock.reset()
	if not ok then fail(scenario, "threw: " .. tostring(err)) end
end

do
	local scenario = P .. "three tabs, and where you stand over every one"
	with(scenario, function(ns, UI)
		local page = ns.WindowLayout.pages.achievements
		if page.noAll ~= true then fail(scenario, "Achievements has an All tab") end
		local want = { ns.L["Achievements"], ns.L["Statistics"], ns.L["Notifications"] }
		local shown = UI.SubsShown("achievements")
		if #shown ~= 3 then
			fail(scenario, "Achievements has " .. #shown .. " tabs")
			return
		end
		for i, sub in ipairs(shown) do
			if UI.SubLabel(sub) ~= want[i] then fail(scenario, "tab " .. i .. " is " .. tostring(UI.SubLabel(sub))) end
			UI.ShowSub("achievements", sub.key)
			if not UI.RowShown("achievements.achievementStanding") then
				fail(scenario, "where you stand is not over tab " .. i)
			end
		end
		UI.ShowSub("achievements", shown[1].key)
		if not UI.RowShown("achievements.achievementBoard") then fail(scenario, "no board on the first tab") end
		UI.ShowSub("achievements", shown[2].key)
		if not UI.RowShown("achievements.achievementStats") then fail(scenario, "no statistics on the second tab") end
		if UI.RowShown("achievements.achievementBoard") then fail(scenario, "the board is on the second tab too") end
		UI.ShowSub("achievements", shown[3].key)
		for _, path in ipairs({ "achievementNotification", "achievementSound", "achievementTest", "achievementReset" }) do
			if not UI.RowShown("achievements." .. path) then fail(scenario, path .. " is not on the third tab") end
		end
	end)
end

do
	local scenario = P .. "the rank, its bar in words, the ladder and the figures"
	with(scenario, function(ns, UI, A, W)
		local stand = W.Build("achievementStanding", UIParent, {})
		stand:Layout(800)
		if #stand.ladder ~= #A.RANKS then fail(scenario, "the ladder has " .. #stand.ladder .. " steps for " .. #A.RANKS .. " ranks") end
		if stand.rank:GetText() ~= A.RANKS[1].name then fail(scenario, "the rank reads " .. tostring(stand.rank:GetText())) end
		local words = stand.rankText:GetText() or ""
		if not words:find("0 / 50", 1, true) or not words:find(A.RANKS[2].name, 1, true) then
			fail(scenario, "the bar says: " .. words)
		end
		if not (stand.facts:GetText() or ""):find("0 of 78", 1, true) then
			fail(scenario, "the figures say: " .. tostring(stand.facts:GetText()))
		end
		-- Exactly fifty points is the second rank.
		local earned = A.State().earned
		for _, id in ipairs({ "returns", "swift", "day10", "regular", "classes" }) do earned[id] = 1 end
		stand:Refresh()
		if stand.points ~= 50 or stand.rankAt ~= 2 or stand.rank:GetText() ~= A.RANKS[2].name then
			fail(scenario, "fifty points read as " .. tostring(stand.rank:GetText()) .. " at step " .. tostring(stand.rankAt))
		end
		for _, id in ipairs({ "returns", "swift", "day10", "regular", "classes" }) do earned[id] = nil end
		MannersAPI:Fire("Favour.Settled", "Kind Soul", { at = GetTime(), class = "MAGE" }, { reason = "owed" })
		stand:Refresh()
		if stand.points ~= 15 then fail(scenario, "one favour is worth " .. tostring(stand.points) .. " points, not 15") end
		if (stand.recentCount or 0) ~= 1 then fail(scenario, "Earned lately holds " .. tostring(stand.recentCount)) end
	end)
end

do
	local scenario = P .. "a chip for each kind with how many are complete, and Show all gets out of an empty list"
	with(scenario, function(ns, UI, A, W)
		local board = W.Build("achievementBoard", UIParent, {})
		board:Layout(800)
		if #board.chips ~= #A.THEMES + 1 then fail(scenario, #board.chips .. " chips for " .. #A.THEMES .. " kinds") end
		local all = board.chips[1]
		if not (all.count:GetText() or ""):find("0/31", 1, true) then
			fail(scenario, "the first chip counts " .. tostring(all.count:GetText()))
		end
		MannersAPI:Fire("Favour.Settled", "Kind Soul", { at = GetTime(), class = "MAGE" }, { reason = "owed" })
		board:Refresh()
		if not (board.chips[1].count:GetText() or ""):find("1/31", 1, true) then
			fail(scenario, "one complete achievement is not counted: " .. tostring(board.chips[1].count:GetText()))
		end
		-- A kind chip chooses the kind.
		local courtesy
		for _, b in ipairs(board.chips) do if b.value == "courtesy" then courtesy = b end end
		press(courtesy)
		if A.Database().theme ~= "courtesy" then fail(scenario, "a kind chip did not choose its kind") end
		-- Earned in a kind with nothing earned: empty, with a way out.
		for _, b in ipairs(board.showTabs) do if b.value == "earned" then press(b) end end
		board:Refresh()
		board:Layout(800)
		if board.shown ~= 0 then fail(scenario, "Courtesy shows " .. board.shown .. " earned") end
		if not board.showAll:IsShown() then fail(scenario, "an empty board has no Show all") end
		press(board.showAll)
		if A.Database().filter ~= "all" then fail(scenario, "Show all did not show all") end
	end)
end

do
	local scenario = P .. "a card of several goals shows its goals as pips and its points; a hidden one keeps its secret"
	with(scenario, function(ns, UI, A, W)
		local board = W.Build("achievementBoard", UIParent, {})
		board:Layout(800)
		local byId = {}
		for _, card in ipairs(board.cards) do if card:IsShown() then byId[card.def.id] = card end end
		local returns, hidden = byId.returns, byId.threedays
		if not (returns and hidden) then fail(scenario, "no cards for Returning the Favour or a hidden moment") return end
		local pips = 0
		for _, pip in ipairs(returns.pips) do if pip:IsShown() then pips = pips + 1 end end
		if pips ~= 3 then fail(scenario, "Returning the Favour has " .. pips .. " pips, not 3") end
		if returns.shield.number:GetText() ~= tostring(A.PointsOf(returns.def, 3)) then
			fail(scenario, "its points read " .. tostring(returns.shield.number:GetText()))
		end
		if byId.first.pips[1]:IsShown() then fail(scenario, "a single goal has a pip") end
		if hidden.title:GetText() ~= ns.L["A hidden moment"] or hidden.pips[1]:IsShown() or hidden.def.name == hidden.title:GetText() then
			fail(scenario, "a hidden moment gives itself away: " .. tostring(hidden.title:GetText()))
		end
		-- A returned favour lights the first pip of the next card of it.
		MannersAPI:Fire("Favour.Settled", "Kind Soul", { at = GetTime(), class = "MAGE" }, { reason = "owed" })
		for i = 1, 9 do MannersAPI:Fire("Favour.Settled", "Friend " .. i, { at = GetTime(), class = "MAGE" }, { reason = "owed" }) end
		board:Refresh()
		board:Layout(800)
		if not returns.pips[1].reached or returns.pips[2].reached then
			fail(scenario, "ten favours should light exactly the first goal")
		end
		if returns.shield.number:GetText() ~= "10" then
			fail(scenario, "a reached goal is worth 10, the card says " .. tostring(returns.shield.number:GetText()))
		end
	end)
end

do
	local scenario = P .. "Sort by is the window's dropdown and the order is kept"
	with(scenario, function(ns, UI, A, W)
		local row = UI.RowFor("achievements.achievementBoard")
		if not (row and row.sortPart) then fail(scenario, "the board has no Sort by dropdown") return end
		local sort = H.findOption(ns.optionsTable, "achievementSort")
		sort.set(nil, "name")
		if A.Database().sort ~= "name" then fail(scenario, "the order was not kept") end
		local list = A.List()
		for i = 2, #list do
			local a, b = list[i - 1], list[i]
			local na = a.hidden and "~" or a.name
			local nb = b.hidden and "~" or b.name
			if na > nb then fail(scenario, "by name, " .. na .. " comes before " .. nb) break end
		end
		sort.set(nil, "theme")
		if sort.get() ~= "theme" then fail(scenario, "the order did not go back to Kind") end
	end)
end

do
	local scenario = P .. "Not started and In progress do not overlap"
	with(scenario, function(ns, UI, A)
		MannersAPI:Fire("Favour.Received", { name = "Giver" })
		A.SetView("filter", "locked")
		local locked = {}
		for _, def in ipairs(A.List()) do locked[def.id] = true end
		A.SetView("filter", "progress")
		for _, def in ipairs(A.List()) do
			if locked[def.id] then fail(scenario, def.id .. " is both not started and in progress") end
		end
	end)
end

do
	local scenario = P .. "a greyed notification setting says why, and Start over can be undone once"
	with(scenario, function(ns, UI, A)
		local notes = ns.WindowLayout.offNotes
		local why = ns.L["Choose a notification first."]
		if notes["achievements.achievementSound"] ~= why or notes["achievements.achievementTest"] ~= why then
			fail(scenario, "no reason under Sound and Show an example")
		end
		local reset = H.findOption(ns.optionsTable, "achievementReset")
		local undo = H.findOption(ns.optionsTable, "achievementUndo")
		local note = H.findOption(ns.optionsTable, "achievementUndoNote")
		if not undo.hidden() or not note.hidden() then fail(scenario, "Undo is offered before anything was done") end
		MannersAPI:Fire("Favour.Settled", "Kind Soul", { at = GetTime(), class = "MAGE" }, { reason = "owed" })
		reset.func()
		if undo.hidden() or note.hidden() then fail(scenario, "Undo is not offered after starting over") end
		if (A.State().earned.first or 0) ~= 0 then fail(scenario, "starting over kept the medal") end
		-- Something counted afterwards: the old record is no longer ours to put back.
		MannersAPI:Fire("Favour.Received", { name = "Giver" })
		if not undo.hidden() then fail(scenario, "Undo is offered over new progress") end
	end)
end

do
	local scenario = P .. "the statistics are a ledger in two columns with the note under it"
	with(scenario, function(ns, UI, A, W)
		local stats = W.Build("achievementStats", UIParent, {})
		stats:Layout(800)
		local function at(i, n) local p = stats.lines[i].points[1] return p and tonumber(p[n]) end
		if not (at(2, 4) and at(1, 4) and at(2, 4) > at(1, 4)) then fail(scenario, "the second figure is not beside the first") end
		stats:Layout(400)
		if not (at(2, 5) and at(1, 5) and at(2, 5) < at(1, 5)) then fail(scenario, "a narrow ledger keeps two columns") end
		if (stats.note:GetText() or "") == "" then fail(scenario, "the ledger has no note") end
	end)
end
