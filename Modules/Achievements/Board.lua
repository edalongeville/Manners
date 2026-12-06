-- Manners: Achievements -- where you stand, the board and the statistics,
-- drawn as widgets of the options window (Options/Window/Widgets.lua: a kind
-- is Build, Refresh, Layout).
--
-- The page, top to bottom (the menu's mockup, screens\achievements-*.png):
--   * `achievementStanding`, over every tab: your rank in large type, a bar to
--     the next rank with its words in it, the ladder of ranks, a line of
--     figures (goals reached, complete, the run of days); at the right, the
--     achievements earned lately, an icon with its name and day;
--   * `achievementBoard`, the first tab: a chip for every kind with how many of
--     it are complete, what to show (All, Earned, In progress, Not started),
--     Sort by, and every achievement as a card: its real icon, name, kind, what
--     to do, its goals as pips (the ones reached lit), a bar to the next goal
--     with the count, and the points it is worth; a hidden one not earned yet
--     keeps its secret;
--   * `achievementStats`, the second tab: the ledger of counts, two columns.
-- The third tab is plain controls (Achievements.lua).
--
-- Nothing here runs on a timer but the second a tooltip waits: what is drawn
-- is set when the page is painted (Refresh) and placed when it is laid out.

local api = assert(MannersAPI, "Manners is required")
local ns = assert(api:ModuleContext("achievements"), "Manners module API is missing")
local L = ns.L
local A = ns.Achievements
local W = ns.WindowWidgets
if not (A and W and W.KIND) then return end
local T, KIND = W.Theme, W.KIND

local PAD, GAP = 12, 10
local ICON = 44
-- Three columns at most: past that the names get cut off.
local CARD_MIN, CARD_MAX_COLS = 330, 3
local SHIELD_W, SHIELD_H = 40, 42
local BAR_H = 6
local RECENT, RECENT_ICON = 6, 36
local CHIP_H, CHIP_PAD, CHIP_GAP = 30, 12, 6
local FIELD_H = 32
local ROUND_PIECE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local CARD_FILL = { 0.110, 0.102, 0.086 }
local CARD_EDGE = T.rule
local CARD_DONE = { 0.722, 0.569, 0.247 }
local CHIP_ON_FILL = { 0.937, 0.776, 0.424, 0.10 }
local CHIP_ON_EDGE = { 0.561, 0.471, 0.302 }
local TRACK = { 0.071, 0.071, 0.078 }
-- The bar to the next rank: a gold deep enough for white words over it.
local RANK_FILL = { 0.576, 0.435, 0.157 }
local PIP_EDGE = { 0.353, 0.322, 0.267 }
local PIP_DONE = { 0.722, 0.569, 0.247 }
local SHIELD_OFF = { 0.169, 0.157, 0.133 }
local SHIELD_ON = { 0.227, 0.184, 0.106 }
local LADDER_RING = { 0.427, 0.384, 0.314 }
local LADDER_FILL = { 0.110, 0.102, 0.086 }

local function Rgb(hex)
	return { (tonumber(hex:sub(1, 2), 16) or 255) / 255, (tonumber(hex:sub(3, 4), 16) or 255) / 255,
		(tonumber(hex:sub(5, 6), 16) or 255) / 255 }
end

-- 1234 as 1,234 (the client's own way where it has one).
local function Num(n)
	n = tonumber(n) or 0
	if type(BreakUpLargeNumbers) == "function" then
		local s = BreakUpLargeNumbers(n)
		if type(s) == "string" then return s end
	end
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function Dated(at)
	return date("%Y-%m-%d", at)
end

local function Repaint(row)
	if ns.RefreshOptionsDisplay then api:Guard("achievements repaint", ns.RefreshOptionsDisplay) end
	W.Relayout(row)
end

---------------------------------------------------------------------------
-- pieces
---------------------------------------------------------------------------

-- A bar: a dark track and a fill, the fill's share kept until it is laid out.
local function Bar(parent, fill)
	local bar = CreateFrame("Frame", nil, parent)
	bar.track = W.Solid(bar, "BACKGROUND", 0, TRACK)
	bar.track:SetAllPoints(bar)
	bar.fill = W.Solid(bar, "ARTWORK", 0, fill or T.gold)
	bar.fill:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	bar.fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
	bar.share = 0
	return bar
end

local function BarWidth(bar, width)
	bar:SetWidth(math.max(1, width))
	local w = math.floor(width * math.max(0, math.min(1, bar.share)) + 0.5)
	bar.fill:SetWidth(math.max(1, w))
	bar.fill:SetShown(w > 0)
end

-- A tooltip after the window's second of hover (W.TIP_DELAY), put away on
-- leaving or a press; `fill(frame)` adds the lines. It adds, never repeats:
-- a card's goals are on its pips, so the tip says what each is worth.
local tipId = 0
local function ShowTip(frame, id, fill)
	if id ~= tipId or (frame.IsVisible and not frame:IsVisible()) then return end
	GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
	if fill(frame) == false then
		GameTooltip:Hide()
		return
	end
	GameTooltip:Show()
end
local function Later(frame, fill)
	frame:SetScript("OnEnter", function(self)
		tipId = tipId + 1
		local id = tipId
		C_Timer.After(W.TIP_DELAY or 1, function() api:Guard("achievement tooltip", ShowTip, self, id, fill) end)
	end)
	frame:SetScript("OnLeave", function()
		tipId = tipId + 1
		GameTooltip:Hide()
	end)
	if frame.HookScript then frame:HookScript("OnMouseDown", function() tipId = tipId + 1 end) end
end

-- A word on a flat face with a one-pixel edge: a kind's chip or a part of the
-- Show choice. Chosen, it takes a faint gold tint, a gold-brown edge and gold
-- words (gold is the selection).
local function Choice(parent, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:RegisterForClicks("LeftButtonUp")
	b.wash = W.Solid(b, "BACKGROUND", 0, CHIP_ON_FILL)
	b.wash:SetAllPoints(b)
	b.edges = W.Border(b, T.rule)
	W.Solid(b, "HIGHLIGHT", nil, { 1, 1, 1, 0.06 }):SetAllPoints(b)
	b.label = W.Text(b, T.fonts.normalSmall, T.ink)
	b.label:SetJustifyH("LEFT")
	b.label:SetWordWrap(false)
	b:SetScript("OnClick", function(self) api:Guard("achievement choice", onClick, self) end)
	return b
end

local function ChoiceLook(b, on)
	b.on = on
	b.wash:SetShown(on)
	W.BorderColour(b.edges, on and CHIP_ON_EDGE or T.rule)
	W.TextColour(b.label, on and T.gold or T.ink)
end

local function ChoiceClick(b)
	A.SetView(b.field, b.value)
	Repaint(b.row)
end

---------------------------------------------------------------------------
-- where you stand
---------------------------------------------------------------------------

local function RecentTip(b)
	local def = b.def
	if not def then return false end
	GameTooltip:AddLine(def.desc, 1, 1, 1, true)
end

local function BuildStanding(row)
	local f = row.frame
	row.over = W.Text(f, T.fonts.normalSmall, T.hint)
	row.over:SetWordWrap(false)
	row.rank = W.Text(f, T.fonts.large, T.gold)
	row.rank:SetWordWrap(false)
	row.rankBar = Bar(f, RANK_FILL)
	row.rankBar.edge = W.Border(row.rankBar, { 0.365, 0.329, 0.267 })
	row.rankText = W.Text(row.rankBar, T.fonts.small, T.white)
	row.rankText:SetJustifyH("CENTER")
	row.rankText:SetWordWrap(false)
	row.ladder = {}
	for i, rank in ipairs(A.RANKS) do
		local cell = {}
		cell.ring = f:CreateTexture(nil, "ARTWORK")
		cell.ring:SetTexture(ROUND_PIECE)
		cell.ring:SetSize(11, 11)
		cell.core = f:CreateTexture(nil, "ARTWORK", nil, 1)
		cell.core:SetTexture(ROUND_PIECE)
		cell.core:SetSize(9, 9)
		cell.core:SetPoint("CENTER", cell.ring, "CENTER", 0, 0)
		cell.halo = f:CreateTexture(nil, "ARTWORK", nil, -1)
		cell.halo:SetTexture(ROUND_PIECE)
		cell.halo:SetSize(17, 17)
		cell.halo:SetPoint("CENTER", cell.ring, "CENTER", 0, 0)
		cell.name = W.Wrapping(W.Text(f, T.fonts.disabledSmall, T.hint))
		cell.name:SetJustifyH("CENTER")
		cell.name:SetText(rank.name)
		row.ladder[i] = cell
	end
	row.facts = W.Wrapping(W.Text(f, T.fonts.small, T.inkSoft))
	row.recentTitle = W.Text(f, T.fonts.label, T.ink)
	row.recentTitle:SetText(L["Earned lately"])
	row.recentNone = W.Wrapping(W.Text(f, T.fonts.small, T.hint))
	row.recentNone:SetText(L["Nothing earned yet. Return a favour to begin."])
	row.recent = {}
	for i = 1, RECENT do
		local b = CreateFrame("Button", nil, f)
		b:SetSize(RECENT_ICON, RECENT_ICON)
		b.edge = W.Solid(b, "BACKGROUND", 0, CARD_DONE)
		b.edge:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
		b.edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints(b)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.name = W.Text(f, T.fonts.normalSmall, T.ink)
		b.name:SetWordWrap(false)
		b.day = W.Text(f, T.fonts.disabledSmall, T.hint)
		b.day:SetWordWrap(false)
		Later(b, RecentTip)
		row.recent[i] = b
	end
end

local function RefreshStanding(row)
	local st = A.State()
	local points, medals, max, done, rank, nextRank = A.Totals(st)
	row.over:SetText(L["Your standing"])
	row.rank:SetText(rank.name)
	if nextRank then
		row.rankBar.share = (points - rank.at) / math.max(1, nextRank.at - rank.at)
		row.rankText:SetText(L["%d / %d points to %s"]:format(points, nextRank.at, nextRank.name))
	else
		row.rankBar.share = 1
		row.rankText:SetText(L["%d points, the highest rank"]:format(points))
	end
	local at = 1
	for i, r in ipairs(A.RANKS) do if points >= r.at then at = i end end
	row.rankAt = at
	for i, cell in ipairs(row.ladder) do
		local reached = i <= at
		W.Colour(cell.ring, reached and T.gold or LADDER_RING)
		W.Colour(cell.core, reached and T.gold or LADDER_FILL)
		cell.halo:SetShown(i == at)
		W.Colour(cell.halo, T.gold, 0.25)
		W.TextColour(cell.name, i == at and T.gold or (reached and T.inkSoft or T.hint))
	end
	local facts = { L["%d of %d goals reached"]:format(medals, max), L["%d of %d complete"]:format(done, #A.DEFS) }
	local streak = st.metrics.streak or 0
	if streak > 1 and st.days[A.Day()] then
		facts[#facts + 1] = (L["good manners %d days in a row"]:format(streak))
	end
	row.facts:SetText(table.concat(facts, "  \194\183  "))
	-- Earned lately, newest first.
	local earned = {}
	for _, def in ipairs(A.DEFS) do
		if (st.earned[def.id] or 0) > 0 and st.when[def.id] then earned[#earned + 1] = def end
	end
	table.sort(earned, function(a, b) return st.when[a.id] > st.when[b.id] end)
	row.recentCount = math.min(RECENT, #earned)
	for i, b in ipairs(row.recent) do
		local def = earned[i]
		b.def = def
		if def then
			b.icon:SetTexture(A.ICONS .. def.icon)
			b.name:SetText(def.name)
			b.day:SetText(Dated(st.when[def.id]))
		end
	end
	row.points = points
end

-- Left: the rank, its bar, the ladder, the figures. Right (under it when
-- narrow): what was earned lately, two to a row.
local function LayoutStanding(row, width)
	local stacked = width < 640
	local colGap = 32
	local leftW = stacked and width or math.floor((width - colGap) * 1.3 / 2.3)
	local rightW = stacked and width or width - colGap - leftW
	local rightX = stacked and 0 or leftW + colGap
	local f = row.frame
	local y = 4
	row.over:ClearAllPoints()
	row.over:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
	y = y + math.ceil(W.TextHeight(row.over)) + 4
	row.rank:ClearAllPoints()
	row.rank:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
	row.rank:SetWidth(math.max(1, leftW))
	y = y + math.ceil(W.TextHeight(row.rank)) + 10
	row.rankBar:ClearAllPoints()
	row.rankBar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
	row.rankBar:SetHeight(22)
	BarWidth(row.rankBar, leftW)
	row.rankText:ClearAllPoints()
	row.rankText:SetPoint("CENTER", row.rankBar, "CENTER", 0, 0)
	row.rankText:SetWidth(math.max(1, leftW - 8))
	y = y + 22 + 12
	local cellW = leftW / #row.ladder
	local tallest = 0
	for i, cell in ipairs(row.ladder) do
		local cx = (i - 0.5) * cellW
		cell.ring:ClearAllPoints()
		cell.ring:SetPoint("TOP", f, "TOPLEFT", cx, -y)
		cell.name:ClearAllPoints()
		cell.name:SetPoint("TOP", f, "TOPLEFT", cx, -(y + 15))
		cell.name:SetWidth(math.max(1, cellW - 4))
		tallest = math.max(tallest, math.ceil(W.TextHeight(cell.name)))
	end
	y = y + 15 + tallest + 12
	row.facts:ClearAllPoints()
	row.facts:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
	row.facts:SetWidth(math.max(1, leftW))
	y = y + math.ceil(W.TextHeight(row.facts))
	local leftBottom = y
	-- The right: Earned lately.
	local ry = stacked and (leftBottom + 18) or 4
	row.recentTitle:ClearAllPoints()
	row.recentTitle:SetPoint("TOPLEFT", f, "TOPLEFT", rightX, -ry)
	ry = ry + math.ceil(W.TextHeight(row.recentTitle)) + 10
	if row.recentCount == 0 then
		for _, b in ipairs(row.recent) do
			b:Hide()
			b.name:Hide()
			b.day:Hide()
		end
		row.recentNone:ClearAllPoints()
		row.recentNone:SetPoint("TOPLEFT", f, "TOPLEFT", rightX, -ry)
		row.recentNone:SetWidth(math.max(1, rightW))
		row.recentNone:Show()
		ry = ry + math.ceil(W.TextHeight(row.recentNone))
	else
		row.recentNone:Hide()
		local cols = rightW >= 300 and 2 or 1
		local cw = math.floor((rightW - (cols - 1) * 14) / cols)
		local lines = math.ceil(row.recentCount / cols)
		for i, b in ipairs(row.recent) do
			local shown = i <= row.recentCount
			b:SetShown(shown)
			b.name:SetShown(shown)
			b.day:SetShown(shown)
			if shown then
				local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
				local x = rightX + c * (cw + 14)
				local top = ry + r * (RECENT_ICON + 12)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", f, "TOPLEFT", x + 2, -(top + 2))
				local tw = math.max(1, cw - RECENT_ICON - 14)
				b.name:ClearAllPoints()
				b.name:SetPoint("TOPLEFT", f, "TOPLEFT", x + RECENT_ICON + 12, -(top + 1))
				b.name:SetWidth(tw)
				b.day:ClearAllPoints()
				b.day:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -2)
				b.day:SetWidth(tw)
			end
		end
		ry = ry + lines * (RECENT_ICON + 12) - 12 + 4
	end
	return math.max(stacked and ry or leftBottom, ry) + 14
end

KIND.achievementStanding = {
	Build = BuildStanding,
	Refresh = function(row) api:Guard("achievement standing", RefreshStanding, row) end,
	Layout = LayoutStanding,
	Natural = function() return 420 end,
}

---------------------------------------------------------------------------
-- a card
---------------------------------------------------------------------------

-- What a goal is worth is on the tooltip; the goals themselves are the pips.
local function CardTip(card)
	local def = card.def
	if not def or card.secret then return false end
	local st = A.State()
	local tier = st.earned[def.id] or 0
	local progress = A.Value(st, def)
	for i, goal in ipairs(def.goals) do
		local done = i <= tier
		local worth = A.PointsOf(def, i) - A.PointsOf(def, i - 1)
		local right = done and 0.5 or 0.8
		GameTooltip:AddDoubleLine(#def.goals > 1 and L["Goal %d"]:format(i) or L["Goal"],
			L["%s / %s, worth %d points"]:format(Num(math.min(progress, goal)), Num(goal), worth),
			done and 0.5 or 0.8, done and 0.82 or 0.8, done and 0.55 or 0.8, right, done and 1 or 0.8, done and 1 or 0.8)
	end
end

local function Pip(card)
	local p = CreateFrame("Frame", nil, card)
	p.wash = W.Solid(p, "BACKGROUND", 0, { 0.937, 0.776, 0.424, 0.08 })
	p.wash:SetAllPoints(p)
	p.edges = W.Border(p, PIP_EDGE)
	p.label = W.Text(p, T.fonts.disabledSmall, T.hint)
	p.label:SetPoint("CENTER", p, "CENTER", 0, 0)
	p.label:SetJustifyH("CENTER")
	return p
end

local function Card(row)
	local card = CreateFrame("Button", nil, row.frame)
	card.fill = W.Solid(card, "BACKGROUND", 0, CARD_FILL)
	card.fill:SetAllPoints(card)
	card.edges = W.Border(card, CARD_EDGE)
	W.Solid(card, "HIGHLIGHT", nil, { 1, 1, 1, 0.03 }):SetAllPoints(card)
	card.icon = card:CreateTexture(nil, "ARTWORK")
	card.icon:SetSize(ICON, ICON)
	card.icon:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD)
	card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	card.iconEdge = W.Solid(card, "BORDER", 0, T.rule)
	card.iconEdge:SetPoint("TOPLEFT", card.icon, "TOPLEFT", -2, 2)
	card.iconEdge:SetPoint("BOTTOMRIGHT", card.icon, "BOTTOMRIGHT", 2, -2)
	card.title = W.Wrapping(W.Text(card, T.fonts.label, T.white))
	if card.title.SetMaxLines then card.title:SetMaxLines(2) end
	card.kind = W.Text(card, T.fonts.disabledSmall, T.hint)
	card.kind:SetJustifyH("RIGHT")
	card.kind:SetWordWrap(false)
	card.desc = W.Wrapping(W.Text(card, T.fonts.normalSmall, T.inkSoft))
	card.pips = { Pip(card), Pip(card), Pip(card) }
	card.bar = Bar(card)
	card.bar:SetHeight(BAR_H)
	card.count = W.Text(card, T.fonts.disabledSmall, T.inkSoft)
	card.count:SetJustifyH("RIGHT")
	card.count:SetWordWrap(false)
	card.done = W.Text(card, T.fonts.disabledSmall, T.green)
	card.shield = CreateFrame("Frame", nil, card)
	card.shield:SetSize(SHIELD_W, SHIELD_H)
	card.shield:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -PAD)
	card.shield.fill = W.Solid(card.shield, "BACKGROUND", 1, SHIELD_OFF)
	card.shield.fill:SetAllPoints(card.shield)
	card.shield.number = W.Text(card.shield, T.fonts.label, T.hint)
	card.shield.number:SetPoint("CENTER", card.shield, "CENTER", 0, 0)
	card.shield.number:SetJustifyH("CENTER")
	Later(card, CardTip)
	return card
end

local function Dress(card, def, st)
	card.def = def
	local theme = A.THEME[def.theme]
	local tier = st.earned[def.id] or 0
	local progress = A.Value(st, def)
	card.secret = def.hidden and tier == 0
	card.kind:SetText(theme.name)
	W.TextColour(card.kind, Rgb(theme.colour))
	local complete = tier >= #def.goals
	if card.secret then
		card.icon:SetTexture(A.LOCKED_ICON)
		card.title:SetText(L["A hidden moment"])
		card.desc:SetText(L["Good manners will reveal it."])
	else
		card.icon:SetTexture(A.ICONS .. def.icon)
		card.title:SetText(def.name)
		card.desc:SetText(def.desc)
	end
	-- Not started: the icon greyed, the name in secondary ink.
	local started = tier > 0 or progress > 0
	if card.icon.SetDesaturated then card.icon:SetDesaturated(not started) end
	card.icon:SetAlpha(started and 1 or 0.55)
	W.TextColour(card.title, (started and not card.secret) and T.white or T.inkSoft)
	W.BorderColour(card.edges, complete and CARD_DONE or CARD_EDGE)
	W.Colour(card.iconEdge, complete and T.gold or PIP_EDGE)
	-- The goals as pips, the ones reached lit: for an achievement of several.
	local pipped = not card.secret and #def.goals > 1
	for i, pip in ipairs(card.pips) do
		local goal = pipped and def.goals[i] or nil
		pip.shown = goal ~= nil
		if goal then
			local reached = i <= tier
			pip.reached = reached
			pip.label:SetText(Num(goal))
			W.TextColour(pip.label, reached and T.gold or T.hint)
			W.BorderColour(pip.edges, reached and PIP_DONE or PIP_EDGE)
			pip.wash:SetShown(reached)
			pip:SetSize(math.ceil(W.Measure(pip.label)) + 16, 20)
		end
		pip:SetShown(pip.shown)
	end
	local nextGoal = def.goals[tier + 1]
	card.barShown = not card.secret and nextGoal ~= nil
	if card.barShown then
		card.bar.share = A.Closeness(st, def)
		W.Colour(card.bar.fill, Rgb(theme.colour))
		card.count:SetText(L["%s / %s"]:format(Num(progress), Num(nextGoal)))
		card.done:SetText("")
	else
		card.count:SetText("")
		card.done:SetText(complete and st.when[def.id]
			and L["Completed on %s"]:format(Dated(st.when[def.id])) or "")
	end
	card.bar:SetShown(card.barShown)
	card.count:SetShown(card.barShown)
	card.done:SetShown(not card.barShown and card.done:GetText() ~= "")
	-- The points: what is earned so far, else what it can earn.
	local got, most = A.PointsOf(def, tier), A.PointsOf(def, #def.goals)
	card.shield.number:SetText(tostring(got > 0 and got or most))
	W.Colour(card.shield.fill, got > 0 and SHIELD_ON or SHIELD_OFF)
	W.TextColour(card.shield.number, got > 0 and T.gold or T.hint)
end

-- Places what is in a card at a width; answers its height. The name with its
-- kind at the right, the line under them, the goals, then the bar and the
-- count (or the day it was completed); the points at the far right.
local function Fit(card, width)
	local x = PAD + ICON + 12
	local inner = width - x - PAD - SHIELD_W - 12
	local kindW = math.ceil(W.Measure(card.kind))
	card.kind:ClearAllPoints()
	card.kind:SetPoint("TOPRIGHT", card, "TOPRIGHT", -(PAD + SHIELD_W + 12), -(PAD + 3))
	card.kind:SetWidth(kindW + 2)
	card.title:ClearAllPoints()
	card.title:SetPoint("TOPLEFT", card, "TOPLEFT", x, -PAD)
	card.title:SetWidth(math.max(1, inner - kindW - 10))
	local y = PAD + math.ceil(W.TextHeight(card.title)) + 3
	card.desc:ClearAllPoints()
	card.desc:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
	card.desc:SetWidth(math.max(1, inner))
	y = y + math.ceil(W.TextHeight(card.desc)) + 8
	local px = x
	local pipped = false
	for _, pip in ipairs(card.pips) do
		if pip.shown then
			pipped = true
			pip:ClearAllPoints()
			pip:SetPoint("TOPLEFT", card, "TOPLEFT", px, -y)
			px = px + pip:GetWidth() + 4
		end
	end
	if pipped then y = y + 20 + 7 end
	if card.barShown then
		local countW = 78
		card.count:ClearAllPoints()
		card.count:SetPoint("TOPRIGHT", card, "TOPRIGHT", -(PAD + SHIELD_W + 12), -(y - 4))
		card.count:SetWidth(countW)
		card.bar:ClearAllPoints()
		card.bar:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
		BarWidth(card.bar, inner - countW - 8)
		y = y + BAR_H
	elseif card.done:IsShown() then
		card.done:ClearAllPoints()
		card.done:SetPoint("TOPLEFT", card, "TOPLEFT", x, -(y - 2))
		card.done:SetWidth(math.max(1, inner))
		y = y + math.ceil(W.TextHeight(card.done)) - 2
	end
	return math.max(y + PAD, PAD * 2 + ICON)
end

---------------------------------------------------------------------------
-- the board
---------------------------------------------------------------------------

local SHOW_WORDS = { all = L["All"], earned = L["Earned"], progress = L["In progress"], locked = L["Not started"] }
local SHOW_ORDER = { "all", "earned", "progress", "locked" }

local function ChipLook(b, name, done, total, colour, on)
	ChoiceLook(b, on)
	b.label:SetText(name)
	b.count:SetText(("%d/%d"):format(done, total))
	b.dot:SetShown(colour ~= nil)
	if colour then W.Colour(b.dot, colour) end
	local nameW = math.ceil(W.Measure(b.label))
	local countW = math.ceil(W.Measure(b.count))
	local x = CHIP_PAD
	b.dot:ClearAllPoints()
	b.dot:SetPoint("LEFT", b, "LEFT", x, 0)
	if colour then x = x + 8 + 7 end
	b.label:ClearAllPoints()
	b.label:SetPoint("LEFT", b, "LEFT", x, 1)
	b.label:SetWidth(nameW + 2)
	b.count:ClearAllPoints()
	b.count:SetPoint("LEFT", b.label, "RIGHT", 7, 0)
	b.count:SetWidth(countW + 2)
	b:SetSize(x + nameW + 7 + countW + CHIP_PAD, CHIP_H)
	W.TextColour(b.count, T.hint)
end

local function Chip(row, value)
	local b = Choice(row.frame, ChoiceClick)
	b.row, b.field, b.value = row, "theme", value
	b.dot = b:CreateTexture(nil, "ARTWORK")
	b.dot:SetTexture(ROUND_PIECE)
	b.dot:SetSize(8, 8)
	b.count = W.Text(b, T.fonts.disabledSmall, T.hint)
	b.count:SetWordWrap(false)
	return b
end

local function BuildBoard(row)
	row.chips = {}
	row.kindTabs = row.chips
	row.chips[1] = Chip(row, "all")
	for _, theme in ipairs(A.THEMES) do row.chips[#row.chips + 1] = Chip(row, theme.id) end
	row.showTabs = {}
	for _, v in ipairs(SHOW_ORDER) do
		local b = Choice(row.frame, ChoiceClick)
		b.row, b.field, b.value = row, "filter", v
		row.showTabs[#row.showTabs + 1] = b
	end
	row.sortCaption = W.Text(row.frame, T.fonts.normalSmall, T.inkSoft)
	row.sortCaption:SetText(L["Sort by"])
	row.sortCaption:SetWordWrap(false)
	-- Sort by is the window's own dropdown, built whole from its definition.
	local ids = (row.item.layout or {}).ids
	local path = ids and ids[2]
	local item = path and ns.WindowBind and ns.WindowBind.Item(path, {}, row.ctx) or nil
	if item then
		row.sortPart = W.Build("select", row.frame, item)
		row.sortPart.parentRow = row
		row.sortPart.label:Hide()
	end
	row.none = W.Wrapping(W.Text(row.frame, T.fonts.label, T.inkSoft))
	row.none:SetText(L["Nothing matches. Choose another kind or show all."])
	row.showAll = W.Button(row.frame, L["Show all"], function()
		A.SetView("filter", "all")
		Repaint(row)
	end)
	row.showAll.height = 28
	row.cards = {}
end

local function RefreshBoard(row)
	local st = A.State()
	local db = A.Database()
	-- A chip for every kind, with how many of it are complete.
	local total, done = {}, {}
	for _, def in ipairs(A.DEFS) do
		total[def.theme] = (total[def.theme] or 0) + 1
		total.all = (total.all or 0) + 1
		if (st.earned[def.id] or 0) >= #def.goals then
			done[def.theme] = (done[def.theme] or 0) + 1
			done.all = (done.all or 0) + 1
		end
	end
	for _, b in ipairs(row.chips) do
		local theme = A.THEME[b.value]
		ChipLook(b, theme and theme.name or L["All"], done[b.value] or 0, total[b.value] or 0,
			theme and Rgb(theme.colour) or nil, db.theme == b.value)
	end
	for _, b in ipairs(row.showTabs) do
		b.label:SetText(SHOW_WORDS[b.value])
		ChoiceLook(b, db.filter == b.value)
		b.label:ClearAllPoints()
		b.label:SetPoint("CENTER", b, "CENTER", 0, 1)
		b.label:SetJustifyH("CENTER")
		b:SetSize(math.ceil(W.Measure(b.label)) + 26, CHIP_H)
	end
	if row.sortPart then row.sortPart:Refresh() end
	-- The cards.
	local list = A.List()
	for i, def in ipairs(list) do
		local card = row.cards[i] or Card(row)
		row.cards[i] = card
		Dress(card, def, st)
	end
	for i = #list + 1, #row.cards do row.cards[i]:Hide() end
	row.shown = #list
	local key = A.Version() .. ":" .. db.theme .. db.filter .. db.sort
	if row.drawn and row.drawn ~= key and row.width then W.Relayout(row) end
	row.drawn = key
end

local function LayoutBoard(row, width)
	local f = row.frame
	-- The chips, wrapped.
	local x, y = 0, 14
	for _, b in ipairs(row.chips) do
		local w = b:GetWidth()
		if x > 0 and x + w > width then x, y = 0, y + CHIP_H + CHIP_GAP end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
		b:Show()
		x = x + w + CHIP_GAP
	end
	y = y + CHIP_H + 10
	-- What to show on the left, Sort by on the right where both fit.
	local segW = 0
	for _, b in ipairs(row.showTabs) do segW = segW + b:GetWidth() + 4 end
	segW = segW - 4
	local sx = 0
	for _, b in ipairs(row.showTabs) do
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", sx, -y)
		b:Show()
		sx = sx + b:GetWidth() + 4
	end
	local capW = math.ceil(W.Measure(row.sortCaption))
	local fieldW = 0
	if row.sortPart then
		fieldW = math.min(width, math.max(200, row.sortPart.fieldNeed or 0))
	end
	local sortW = capW + 8 + fieldW
	local sy = y
	local sxr = width - sortW
	if row.sortPart then
		if segW + 16 + sortW > width then
			sy, sxr = y + CHIP_H + 8, 0
		end
		row.sortCaption:ClearAllPoints()
		row.sortCaption:SetPoint("LEFT", f, "TOPLEFT", sxr, -(sy + FIELD_H / 2))
		row.sortCaption:Show()
		local pf = row.sortPart.frame
		pf:ClearAllPoints()
		pf:SetPoint("TOPLEFT", f, "TOPLEFT", sxr + capW + 8, -sy)
		pf:SetSize(fieldW, FIELD_H)
		row.sortPart.field:ClearAllPoints()
		row.sortPart.field:SetAllPoints(pf)
		pf:Show()
		y = math.max(y + CHIP_H, sy + FIELD_H) + 12
	else
		row.sortCaption:Hide()
		y = y + CHIP_H + 12
	end
	-- The cards, a row at a time, each row as tall as its tallest card.
	if row.shown == 0 then
		row.none:ClearAllPoints()
		row.none:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(y + 6))
		row.none:SetWidth(width)
		row.none:Show()
		local h = y + 6 + math.ceil(W.TextHeight(row.none)) + 10
		row.showAll:ClearAllPoints()
		row.showAll:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -h)
		W.ButtonLabel(row.showAll, L["Show all"])
		row.showAll:Show()
		return h + 28 + 6
	end
	row.none:Hide()
	row.showAll:Hide()
	local cols = math.max(1, math.min(CARD_MAX_COLS, math.floor((width + GAP) / (CARD_MIN + GAP))))
	local cardW = math.floor((width - (cols - 1) * GAP) / cols)
	row.cols = cols
	local i = 1
	while i <= row.shown do
		local tallest = 0
		for c = 0, cols - 1 do
			local card = row.cards[i + c]
			if card and i + c <= row.shown then tallest = math.max(tallest, Fit(card, cardW)) end
		end
		for c = 0, cols - 1 do
			local card = row.cards[i + c]
			if card and i + c <= row.shown then
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", f, "TOPLEFT", c * (cardW + GAP), -y)
				card:SetSize(cardW, tallest)
				card:Show()
			end
		end
		y = y + tallest + GAP
		i = i + cols
	end
	return y - GAP
end

KIND.achievementBoard = {
	Build = BuildBoard,
	Refresh = function(row) api:Guard("achievement board", RefreshBoard, row) end,
	Layout = LayoutBoard,
	Natural = function() return 420 end,
}

---------------------------------------------------------------------------
-- the statistics
---------------------------------------------------------------------------

local LINE_H, STATS_MAX, COL_GAP = 40, 900, 34

KIND.achievementStats = {
	Build = function(row)
		row.lines = {}
		row.note = W.Wrapping(W.Text(row.frame, T.fonts.small, T.hint))
		row.note:SetText(L["Counted for this character and class. A person counts once a day, so standing at a nameplate never adds up."])
	end,
	Refresh = function(row)
		local st = A.State()
		for i, stat in ipairs(A.STATS) do
			local line = row.lines[i]
			if not line then
				line = CreateFrame("Frame", nil, row.frame)
				line.rule = W.Solid(line, "BORDER", 0, T.line2)
				line.rule:SetPoint("BOTTOMLEFT", line, "BOTTOMLEFT", 0, 0)
				line.rule:SetPoint("BOTTOMRIGHT", line, "BOTTOMRIGHT", 0, 0)
				line.rule:SetHeight(1)
				line.label = W.Wrapping(W.Text(line, T.fonts.label, T.inkSoft))
				line.value = W.Text(line, T.fonts.label, T.white)
				line.value:SetJustifyH("RIGHT")
				line.value:SetWordWrap(false)
				row.lines[i] = line
			end
			line.value:SetText(Num(st.metrics[stat[1]] or 0))
			line.label:SetText(stat[2])
		end
	end,
	Layout = function(row, width)
		local span = math.min(width, STATS_MAX)
		local cols = span >= 560 and 2 or 1
		local w = math.floor((span - (cols - 1) * COL_GAP) / cols)
		for i, line in ipairs(row.lines) do
			local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", row.frame, "TOPLEFT", c * (w + COL_GAP), -r * LINE_H)
			line:SetSize(w, LINE_H)
			line.value:ClearAllPoints()
			line.value:SetPoint("RIGHT", line, "RIGHT", 0, 1)
			line.value:SetWidth(80)
			line.label:ClearAllPoints()
			line.label:SetPoint("LEFT", line, "LEFT", 0, 1)
			line.label:SetWidth(math.max(1, w - 92))
			line:Show()
		end
		local rows = math.ceil(#row.lines / cols)
		row.note:ClearAllPoints()
		row.note:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 0, -(rows * LINE_H + 14))
		row.note:SetWidth(math.max(1, math.min(width, 640)))
		return rows * LINE_H + 14 + math.ceil(W.TextHeight(row.note))
	end,
	Natural = function() return 420 end,
}
