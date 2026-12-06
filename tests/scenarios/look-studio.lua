-- The prompt look studio (Options/Window/WidgetsStage.lua, Layout.lua's
-- appearance page): eight tabs under a stage that holds a sample of the
-- prompt, the look worn or tried on, the four moments, the alert tried on the
-- sample, a small map of the screen, the colours as they are, and the Font
-- list in each font's own face.
--
-- Every scenario name starts with "look-studio:".
--
-- Called by scenarios.lua with the addon directory and its helpers.

local dir, H = ...
local fail, load, drive = H.fail, H.load, H.drive

dofile(dir .. "/tests/frametree.lua")
local FT = FrameTree

local P = "look-studio: "

local function noErrors(scenario, ns)
	for _, e in ipairs(ns.errors or {}) do
		fail(scenario, "guarded: " .. tostring(e.where) .. " -> " .. tostring(e.err))
	end
end

-- One session with the options window open on Look, as `class`.
local function with(scenario, spec, body)
	if type(spec) == "string" then spec = { class = spec } end
	Mock.reset()
	Mock.class = spec.class or "MAGE"
	FT.install()
	local ok, err = pcall(function()
		local ns = load(scenario)
		if not ns then return end
		drive(scenario, ns)
		ns.Prompt:ExitTest()
		if spec.before then spec.before(ns) end
		ns.OpenOptions("appearance", true)
		local UI = ns.WindowUI
		local stage = ns.WindowStage and ns.WindowStage.Frame()
		if not stage then
			fail(scenario, "no stage over the Look tabs")
			return
		end
		body(ns, UI, stage)
		noErrors(scenario, ns)
	end)
	FT.uninstall()
	Mock.reset()
	if not ok then fail(scenario, "threw: " .. tostring(err)) end
end

local function click(b)
	local fn = b:GetScript("OnClick")
	if fn then fn(b, "LeftButton") end
end

local function text(fs) return fs:GetText() or "" end

-- Whether a frame is secure, as the mock records it.
local function secure(f)
	return f._secureTemplate == true or f._secureHeader == true or f._protected == true
		or tostring(f._template or ""):find("Secure", 1, true) ~= nil
end

-- The words of a reason line, as the prompt says them: the template's first word.
local function lead(template) return tostring(template):match("^(%S+)") or "" end

-- The tab each control of the mock-up's studio is on (its LOOK_TAB_KEYS), by
-- the tab's key: the key of its first section.
local TABS = {
	{ "appearance.lookOwn", "Look", { "appearance.classLook", "appearance.classicArt", "appearance.gryphons",
		"appearance.peekOnChange", "appearance.classicArtNote", "appearance.style" } },
	{ "appearance.colour", "Colour", { "appearance.accentByReason", "appearance.reasonPalette", "appearance.accentMode",
		"appearance.accentColor", "appearance.accentDead", "appearance.bgColor", "appearance.legend" } },
	{ "appearance.text", "Text and words", { "appearance.font", "appearance.fontSize", "appearance.fontColor",
		"appearance.classColor", "appearance.textShadow", "appearance.showSub", "appearance.showGuild",
		"advanced.formatHelp", "advanced.format", "advanced.reasonOwed", "advanced.reasonTarget",
		"advanced.reasonGroup", "advanced.reasonNearby", "advanced.reasonAsked", "advanced.reasonSelf",
		"advanced.reasonRefresh", "advanced.reasonUnknown" } },
	{ "appearance.icon", "Icon and key", { "appearance.showIcon", "appearance.iconSize", "appearance.iconSizeCapped",
		"appearance.roundIcon", "appearance.iconFrame", "appearance.showCooldown", "appearance.keycap",
		"appearance.suppliesSize" } },
	{ "appearance.where", "Size and place", { "appearance.posPreset", "appearance.move", "appearance.moveInEditMode",
		"appearance.scale", "appearance.alpha", "advanced.x", "advanced.y", "appearance.width",
		"appearance.height", "appearance.screenMap" } },
	{ "appearance.attention", "Alerts", { "appearance.flashStyle", "appearance.effects", "appearance.soundEnabled",
		"appearance.soundFile", "appearance.soundOwedOnly", "appearance.noSound", "appearance.tryAlert" } },
	{ "appearance.queue", "Waiting list", { "appearance.showCount", "appearance.showQueue", "appearance.queueRows",
		"appearance.clickRows" } },
	{ "appearance.hover", "Tooltip", { "appearance.tooltip", "appearance.tooltipPosition" } },
}

-- ------------------------------------------------------------------ the tabs
do
	local scenario = P .. "eight tabs, each with its own controls, in the mock-up's order"
	with(scenario, "MAGE", function(ns, UI)
		local shown = UI.SubsShown("appearance")
		if #shown ~= #TABS then
			fail(scenario, ("%d tabs, not %d"):format(#shown, #TABS))
			return
		end
		for i, tab in ipairs(TABS) do
			local sub = shown[i]
			if sub.key ~= tab[1] then fail(scenario, ("tab %d is %s, not %s"):format(i, tostring(sub.key), tab[1])) end
			if UI.Plain(UI.SubLabel(sub)) ~= ns.L[tab[2]] then
				fail(scenario, ("tab %d is called %s, not %s"):format(i, UI.Plain(UI.SubLabel(sub)), tab[2]))
			end
			for _, path in ipairs(tab[3]) do
				local w = UI.Where(path)
				if w and not (w.sec.sub and w.sec.sub.key == tab[1]) then
					fail(scenario, path .. " is not on the " .. tab[2] .. " tab")
				end
			end
		end
		if UI.NoAll("appearance") ~= true then fail(scenario, "Look has an All tab") end
	end)
end

-- ------------------------------------------------------------------ the stage
do
	local scenario = P .. "the stage is pinned over the tabs, on Prompt look alone"
	with(scenario, "MAGE", function(ns, UI, stage)
		if not stage:IsShown() then fail(scenario, "the stage is not shown on Look") end
		local first = UI.subbar.chips[1]
		local at = first and first.points and first.points[1]
		if not (at and -at[5] >= stage:GetHeight()) then fail(scenario, "the first tab is not under the stage") end
		if UI.subbar.height <= stage:GetHeight() then fail(scenario, "the bar does not hold the stage and the tabs") end
		-- Pinned: the page scrolls inside the room under the bar.
		if UI.view.top < UI.HEADER + UI.subbar.height then fail(scenario, "the page starts over the stage") end
		ns.OpenOptions("who", true)
		if stage:IsShown() then fail(scenario, "the stage stays over Buffs I give") end
		ns.OpenOptions("appearance", true)
		if not stage:IsShown() then fail(scenario, "the stage does not come back with Look") end
	end)
end

do
	local scenario = P .. "the sample wears the look and says what the prompt says"
	with(scenario, { class = "MAGE", before = function(ns) ns.db.profile.prompt.style = "frost" end }, function(ns, UI, stage)
		local p = ns.db.profile.prompt
		local pic = stage.pic
		if pic.file ~= ns.Looks.PreviewFile("frost") then fail(scenario, "the picture is " .. tostring(pic.file)) end
		if not text(pic.lines.name):find("Anna Aim", 1, true) then fail(scenario, "the name line reads " .. text(pic.lines.name)) end
		if text(pic.lines.reason) ~= ns.L["buffed you"] then fail(scenario, "the reason line reads " .. text(pic.lines.reason)) end
		if text(stage.name) ~= (ns.Looks.Card("frost")) then fail(scenario, "the name reads " .. text(stage.name)) end
		if text(stage.eyebrow):lower() ~= ns.L["Wearing"]:lower() then fail(scenario, "the label reads " .. text(stage.eyebrow)) end
		if not stage.pic:IsShown() or secure(stage) or secure(stage.pic) then
			fail(scenario, "the sample is secure or hidden")
		end
		-- The settings, live.
		p.showSub = false
		ns.RefreshOptionsDisplay()
		if pic.lines.reason:IsShown() then fail(scenario, "with the second line off, the reason is drawn") end
		p.showSub = true
		p.showIcon = false
		ns.RefreshOptionsDisplay()
		if pic.icon:IsShown() or not pic.cover:IsShown() then fail(scenario, "with the icon off, it is still drawn") end
		p.showIcon = true
		p.accentMode = "stripe"
		ns.RefreshOptionsDisplay()
		if not pic.stripe:IsShown() or pic.ring:IsShown() then fail(scenario, "Put the colour on a stripe draws a ring") end
		p.accentMode = "icon"
		ns.RefreshOptionsDisplay()
		if pic.stripe:IsShown() or not pic.ring:IsShown() then fail(scenario, "Put the colour on the icon draws a stripe") end
		p.alpha = 0.5
		ns.RefreshOptionsDisplay()
		if math.abs(pic:GetAlpha() - 0.5) > 0.01 then fail(scenario, "Opacity is not on the sample: " .. tostring(pic:GetAlpha())) end
		p.alpha = 1
		local wide = pic:GetWidth()
		p.scale = 0.6
		ns.RefreshOptionsDisplay()
		if not (pic:GetWidth() < wide) then fail(scenario, "Scale does not size the sample") end
		p.scale = 1
		local small = pic.lineSize.name
		p.fontSize = 20
		ns.RefreshOptionsDisplay()
		if not (pic.lineSize.name and small and pic.lineSize.name > small) then fail(scenario, "Font size is not on the sample") end
	end)
end

do
	local scenario = P .. "the arrows step through the looks, round the end"
	with(scenario, "MAGE", function(ns, UI, stage)
		local p = ns.db.profile.prompt
		local _, keys = ns.Looks.Choices(false)
		local was = p.style
		local at
		for i, key in ipairs(keys) do
			if key == was then at = i end
		end
		click(stage.next)
		local want = keys[(at % #keys) + 1]
		if p.style ~= want then fail(scenario, ("next went to %s, not %s"):format(tostring(p.style), want)) end
		click(stage.prev)
		click(stage.prev)
		local back = keys[(at - 2) % #keys + 1]
		if p.style ~= back then fail(scenario, ("previous went to %s, not %s"):format(tostring(p.style), back)) end
		if text(stage.name) ~= (ns.Looks.Card(p.style)) then fail(scenario, "the stage still names the old look") end
	end)
end

do
	local scenario = P .. "a look tried on is named as Trying on, and goes back"
	with(scenario, "MAGE", function(ns, UI, stage)
		local p = ns.db.profile.prompt
		local row = UI.RowFor("appearance.style")
		local own = p.style
		local card
		for _, c in ipairs(row.cards) do
			if c:IsShown() and c.key ~= own then card = c break end
		end
		if not card then fail(scenario, "SKIPPED -- no other card") return end
		local enter, leave = card:GetScript("OnEnter"), card:GetScript("OnLeave")
		enter(card)
		if text(stage.eyebrow):lower() ~= ns.L["Trying on"]:lower() then fail(scenario, "the label reads " .. text(stage.eyebrow)) end
		if text(stage.name) ~= (ns.Looks.Card(card.key)) then fail(scenario, "the stage names " .. text(stage.name)) end
		if stage.pic.file ~= ns.Looks.PreviewFile(card.key) then fail(scenario, "the sample does not wear the look tried") end
		leave(card)
		if p.style ~= own then fail(scenario, "the look tried stays on the prompt") end
		if text(stage.eyebrow):lower() ~= ns.L["Wearing"]:lower() then fail(scenario, "back, the label reads " .. text(stage.eyebrow)) end
		if text(stage.name) ~= (ns.Looks.Card(own)) then fail(scenario, "back, the stage names " .. text(stage.name)) end
	end)
end

do
	local scenario = P .. "the four moments change the sample's words and its waiting list"
	with(scenario, "MAGE", function(ns, UI, stage)
		local p = ns.db.profile.prompt
		p.showQueue = true
		p.queueRows = 4
		ns.RefreshOptionsDisplay()
		local chosen = {}
		for _, b in ipairs(stage.moments) do chosen[b.id] = b end
		for _, id in ipairs({ "owed", "group", "stranger", "queue" }) do
			if not chosen[id] then fail(scenario, "no button for " .. id) return end
		end
		click(chosen.group)
		if not text(stage.pic.lines.name):find("Gwen Hollow", 1, true) then fail(scenario, "Your group shows " .. text(stage.pic.lines.name)) end
		if not text(stage.pic.lines.reason):find(lead(p.reasonGroup), 1, true) then fail(scenario, "Your group says " .. text(stage.pic.lines.reason)) end
		if stage.list:IsShown() then fail(scenario, "the waiting list is drawn for one person") end
		click(chosen.stranger)
		if not text(stage.pic.lines.reason):find(lead(p.reasonNearby), 1, true) then fail(scenario, "A passer-by says " .. text(stage.pic.lines.reason)) end
		click(chosen.queue)
		if not stage.list:IsShown() then fail(scenario, "Others waiting draws no list") end
		local n = 0
		for _, r in ipairs(stage.list.rows) do
			if r:IsShown() then n = n + 1 end
		end
		if n ~= 4 then fail(scenario, ("the list has %d rows, not the 4 asked for"):format(n)) end
		p.showQueue = false
		ns.RefreshOptionsDisplay()
		if stage.list:IsShown() then fail(scenario, "the list is drawn with List the next few below off") end
		click(chosen.owed)
		if text(stage.pic.lines.reason) ~= ns.L["buffed you"] then fail(scenario, "Buffed you says " .. text(stage.pic.lines.reason)) end
	end)
end

do
	local scenario = P .. "Show it on my screen and Move it are the window's own buttons"
	with(scenario, "MAGE", function(ns, UI, stage)
		local began = 0
		local move = ns.PromptMove
		local was = move.Begin
		move.Begin = function() began = began + 1 end
		ns.Prompt:ExitTest()
		ns.RefreshOptionsDisplay()
		if text(stage.show.label) ~= ns.L["Show it on my screen"] then fail(scenario, "the button reads " .. text(stage.show.label)) end
		click(stage.show)
		if not ns.Prompt:InTest() then fail(scenario, "Show it on my screen did not show the prompt") end
		if text(stage.show.label) ~= ns.L["Hide it on my screen"] then fail(scenario, "the button then reads " .. text(stage.show.label)) end
		click(stage.show)
		if ns.Prompt:InTest() then fail(scenario, "Hide it on my screen left the prompt up") end
		click(stage.move)
		if began ~= 1 then fail(scenario, "Move it began the move mode " .. began .. " times") end
		-- In a fight: nothing to show or move, and a click does nothing.
		Mock.inCombat = true
		ns.RefreshOptionsDisplay()
		if stage.move:IsEnabled() then fail(scenario, "Move it is live in a fight") end
		if stage.show:IsEnabled() then fail(scenario, "Show it on my screen is live in a fight") end
		Mock.inCombat = false
		move.Begin = was
	end)
end

do
	local scenario = P .. "the sample is never the secure prompt and holds no keyboard"
	with(scenario, "MAGE", function(ns, UI, stage)
		local button = ns.Prompt:GetButton()
		local before = button and button:GetAttribute("macrotext")
		local function walk(f, depth)
			if secure(f) then fail(scenario, "a frame of the stage is protected") end
			if f.IsKeyboardEnabled and f:IsKeyboardEnabled() then fail(scenario, "a frame of the stage holds the keyboard") end
			for _, kid in ipairs({ f:GetChildren() }) do walk(kid, depth + 1) end
		end
		walk(stage, 0)
		click(stage.next)
		click(stage.prev)
		if button and button:GetAttribute("macrotext") ~= before then fail(scenario, "stepping the looks wrote the secure button's macro") end
		-- Hovering the sample shows a tooltip, which is the game's plain one.
		local enter = stage.pic:GetScript("OnEnter")
		if enter then enter(stage.pic) end
		if button and button:GetAttribute("macrotext") ~= before then fail(scenario, "the sample's tooltip touched the secure button") end
		for _, line in ipairs(ns.WindowStage.TipLines() or {}) do
			if tostring(line[1]):find("%%s") then fail(scenario, "a tooltip line keeps its %s: " .. tostring(line[1])) end
		end
	end)
end

-- ------------------------------------------------------------------ the alert
do
	local scenario = P .. "Try it on the preview flashes the sample and plays the sound the settings give"
	with(scenario, "MAGE", function(ns, UI, stage)
		local p = ns.db.profile.prompt
		local snd = ns.db.profile.sound
		UI.ShowSub("appearance", "appearance.attention")
		local try = UI.RowFor("appearance.tryAlert")
		if not (try and UI.RowShown("appearance.tryAlert") and try.button) then
			fail(scenario, "no Try it on the preview button on Alerts")
			return
		end
		p.flashStyle = "pulse"
		snd.enabled = true
		snd.owedOnly = false
		Mock.sounds = {}
		click(try.button)
		if not stage.pic.flash:IsShown() or not stage.pic:GetScript("OnUpdate") then fail(scenario, "no flash on the sample") end
		if #Mock.sounds ~= 1 then fail(scenario, ("the sound played %d times"):format(#Mock.sounds)) end
		if text(stage.note) == "" then fail(scenario, "the stage says nothing of what played") end
		-- The flash ends by itself and takes its OnUpdate away.
		local step = stage.pic:GetScript("OnUpdate")
		if step then
			step(stage.pic, 0.5)
			step(stage.pic, 2)
		end
		if stage.pic:GetScript("OnUpdate") or stage.pic.flash:IsShown() then fail(scenario, "the flash runs on after its time") end
		-- Off: no flash, and says so.
		p.flashStyle = "off"
		snd.enabled = false
		Mock.sounds = {}
		click(try.button)
		if stage.pic:GetScript("OnUpdate") then fail(scenario, "Flash off still flashes") end
		if #Mock.sounds ~= 0 then fail(scenario, "Play a sound off still played") end
		if not text(stage.note):find(ns.L["No flash."], 1, true) then fail(scenario, "the note does not say there was no flash: " .. text(stage.note)) end
		-- Only for people who buff me: a group member makes none.
		snd.enabled = true
		snd.owedOnly = true
		for _, b in ipairs(stage.moments) do
			if b.id == "group" then click(b) end
		end
		Mock.sounds = {}
		click(try.button)
		if #Mock.sounds ~= 0 then fail(scenario, "a sound for a group member with Only for people who buff me on") end
	end)
end

-- ------------------------------------------------------------------ the map
do
	local scenario = P .. "the map of the screen puts the prompt where it sits and a click picks a place"
	with(scenario, "MAGE", function(ns, UI, stage)
		UI.ShowSub("appearance", "appearance.where")
		local row = UI.RowFor("appearance.screenMap")
		if not (row and UI.RowShown("appearance.screenMap") and row.spots) then
			fail(scenario, "no map on Size and place")
			return
		end
		if #row.spots ~= #ns.POSITION_PRESETS then fail(scenario, #row.spots .. " places on the map") end
		local bars, minimap
		for _, b in ipairs(row.spots) do
			if b.key == "bars" then bars = b elseif b.key == "minimap" then minimap = b end
		end
		if not (bars and minimap) then fail(scenario, "no spot for the bars or the minimap") return end
		-- The prompt stands on the spot of the preset it is on.
		local function topLeft(f) local pt = f.points and f.points[1] return pt and pt[4], pt and pt[5] end
		local px, py = topLeft(row.prompt)
		local bx, by = topLeft(bars)
		if not (px and bx and math.abs(px - bx) < 2 and math.abs(py - by) < 2) then
			fail(scenario, "the prompt is not on the bars' spot")
		end
		click(minimap)
		if ns.CurrentPositionPreset() ~= "minimap" then fail(scenario, "a click on the minimap's spot picked " .. tostring(ns.CurrentPositionPreset())) end
		ns.RefreshOptionsDisplay()
		px, py = topLeft(row.prompt)
		local mx, my = topLeft(minimap)
		if not (px and mx and math.abs(px - mx) < 2 and math.abs(py - my) < 2) then
			fail(scenario, "the prompt did not move to the minimap's spot")
		end
	end)
end

-- ------------------------------------------------------------------ the colours
do
	local scenario = P .. "the colours list the five reasons as the palette has them"
	with(scenario, "MAGE", function(ns, UI, stage)
		UI.ShowSub("appearance", "appearance.colour")
		local row = UI.RowFor("appearance.legend")
		if not (row and UI.RowShown("appearance.legend") and row.rows) then
			fail(scenario, "no list of colours on Colour")
			return
		end
		if #row.rows ~= 5 then fail(scenario, #row.rows .. " colours") end
		local order = { "owed", "target", "group", "nearby", "asked" }
		for i, reason in ipairs(order) do
			local r, g, b = ns.Prompt:AccentColor(reason)
			local c = row.rows[i].swatch._color or {}
			local sr, sg, sb = c[1], c[2], c[3]
			if not (sr and math.abs(sr - r) < 0.01 and math.abs(sg - g) < 0.01 and math.abs(sb - b) < 0.01) then
				fail(scenario, reason .. "'s swatch is not its colour")
			end
		end
		ns.db.profile.prompt.reasonPalette = "colourblind"
		ns.RefreshOptionsDisplay()
		local r = ns.Prompt:AccentColor("owed")
		local sr = (row.rows[1].swatch._color or {})[1]
		if not (sr and math.abs(sr - r) < 0.01) then fail(scenario, "the colour-blind set is not on the swatches") end
	end)
end

-- ------------------------------------------------------------------ the fonts
do
	local scenario = P .. "the Font list shows each font in its own face"
	with(scenario, "MAGE", function(ns, UI, stage)
		UI.ShowSub("appearance", "appearance.text")
		local row = UI.RowFor("appearance.font")
		if not (row and row.field) then fail(scenario, "no Font list on Text and words") return end
		local saved = rawget(_G, "MenuUtil")
		MenuUtil = nil
		local fn = row.field:GetScript("OnClick")
		if fn then fn(row.field) end
		MenuUtil = saved
		local list = ns.WindowWidgets.choiceList
		if not (list and list.screen:IsShown()) then fail(scenario, "the list did not open") return end
		local LSM = LibStub("LibSharedMedia-3.0")
		local checked = 0
		for _, button in ipairs(list.buttons) do
			if button:IsShown() and button.key then
				local want = LSM:Fetch("font", button.key, true)
				local got = button.text:GetFont()
				if want and got ~= want then fail(scenario, ("%s is drawn in %s, not its own %s"):format(button.key, tostring(got), tostring(want))) end
				checked = checked + 1
			end
		end
		if checked == 0 then fail(scenario, "no font in the list") end
		list.screen:Hide()
	end)
end
