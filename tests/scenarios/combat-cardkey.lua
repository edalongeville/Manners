-- One key or gamepad button for the class actions card on screen
-- (Moments.lua ROUTER_SNIPPET, Bindings.xml "CLICK MannersCardKey:LeftButton"),
-- asked for on CurseForge by a controller player: the secure router presses the
-- first card that is shown, armed and holds a macro, in a fight, and none other.
--
-- Every scenario name starts with "combat-cardkey:" so the mutations in
-- tests/mutations/combat-cardkey.py can name the one that has to catch them.

local dir, H = ...
local fail, load, drive = H.fail, H.load, H.drive

local KEY = "combat-interrupt-pummel"
local COMMAND = "CLICK MannersCardKey:LeftButton"

local function run(scenario, body, spells)
	Mock.reset()
	Mock.setFlavour("camelot")
	Mock.class = "WARRIOR"
	Mock.knownSpells = spells or { [6552] = true }
	Mock.secureActions = true
	local ns = load(scenario)
	if not ns then return end
	drive(scenario, ns)
	local ok, err = pcall(function()
		ns.Guard("probe combat actions", ns.ProbeCapabilities)
		local entry = ns.caps.moments and ns.caps.moments.byKey[KEY]
		if not entry then fail(scenario, "Pummel was not learned") return end
		ns.db.profile.moments[KEY] = true
		ns.Moments:Refresh()
		local slot = ns.Moments:Slot(entry.row.slot)
		Mock.eventSink = ns.addon
		local function pull()
			Mock.inCombat = false
			ns.addon:PLAYER_REGEN_DISABLED()
			Mock.inCombat = true
			Mock.frameEvent("PLAYER_REGEN_DISABLED")
			Mock.advance(0.2)
			Mock.runTimers(0)
		end
		body(ns, slot, pull)
	end)
	Mock.inCombat = false
	Mock.reset()
	if not ok then fail(scenario, "threw: " .. tostring(err)) end
end

local function pressed(slot)
	local t = slot.tally
	return t.pressedLit + t.pressedGame + t.pressedDark
end

do
	local scenario = "combat-cardkey: the binding is declared, named, and clicks the router"
	run(scenario, function(ns, slot)
		local f = io.open(dir .. "/Modules/Combat/Bindings.xml", "r")
		local xml = f and f:read("*a") or ""
		if f then f:close() end
		if not xml:find('name="' .. COMMAND .. '"', 1, true) then fail(scenario, "Bindings.xml has no " .. COMMAND) end
		if _G["BINDING_NAME_" .. COMMAND] ~= "Press the card on screen" then
			fail(scenario, "the binding is named " .. tostring(_G["BINDING_NAME_" .. COMMAND]))
		end
		if not (Mock.namedFrames and Mock.namedFrames.MannersCardKey) then fail(scenario, "no MannersCardKey frame was made") end
	end)
end

do
	local scenario = "combat-cardkey: in a fight the key presses the armed card on screen"
	run(scenario, function(ns, slot, pull)
		pull()
		if not slot.button:IsShown() then fail(scenario, "the armed card is not on screen at the pull") return end
		local before = pressed(slot)
		-- The mock's macro runner knows no /stopcasting: the press counts at PreClick, before it.
		local ok, err = pcall(Mock.pressBinding, COMMAND)
		if not ok and not tostring(err):find("no such command", 1, true) then fail(scenario, "the press threw: " .. tostring(err)) end
		if pressed(slot) ~= before + 1 then
			fail(scenario, "one key press pressed the card " .. (pressed(slot) - before) .. " times")
		end
	end)
end

do
	local scenario = "combat-cardkey: a card that is not on screen is not pressed"
	run(scenario, function(ns, slot, pull)
		pull()
		Mock.inCombat = false
		slot.button:Hide()
		Mock.inCombat = true
		local before = pressed(slot)
		Mock.pressBinding(COMMAND)
		if pressed(slot) ~= before then fail(scenario, "a hidden card was pressed by the key") end
	end)
end

do
	local scenario = "combat-cardkey: a card switched off is not pressed"
	run(scenario, function(ns, slot, pull)
		ns.db.profile.moments[KEY] = false
		ns.Moments:Refresh()
		pull()
		local before = pressed(slot)
		Mock.pressBinding(COMMAND)
		if pressed(slot) ~= before then fail(scenario, "a card switched off was pressed by the key") end
	end)
end

do
	local scenario = "combat-cardkey: one press presses one card, the first on screen"
	run(scenario, function(ns, slot, pull)
		local bash = ns.caps.moments.byKey["combat-interrupt-shield-bash"]
		if not bash then fail(scenario, "Shield Bash was not learned") return end
		ns.db.profile.moments[bash.row.key] = true
		ns.Moments:Refresh()
		local other = ns.Moments:Slot(bash.row.slot)
		pull()
		if not (slot.button:IsShown() and other.button:IsShown()) then fail(scenario, "both cards are not on screen") return end
		local before = pressed(slot) + pressed(other)
		pcall(Mock.pressBinding, COMMAND)
		local after = pressed(slot) + pressed(other)
		if after ~= before + 1 then fail(scenario, "one key press pressed " .. (after - before) .. " cards") end
	end, { [6552] = true, [72] = true })
end
