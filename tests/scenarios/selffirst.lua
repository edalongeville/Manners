-- Myself first (Who comes first, priority.self, off; asked for on CurseForge:
-- "Manners prioritized everyone around me before giving me the option to buff
-- myself"). Your own missing buff waits behind your target, favours and asks
-- (Queue.lua, PRIORITY.self); with the switch on only your target comes ahead
-- of it (PRIORITY.selfFirst). A top-up keeps its place with the group.
--
-- Every scenario name starts with "selffirst:" so the mutations in
-- tests/mutations/selffirst.py can name the one that has to catch them.

local dir, H = ...
local fail, load = H.fail, H.load

local TOUCHED = { "IsSpellKnown", "IsPlayerSpell", "UnitLevel", "IsInInstance", "GetItemCount", "C_UnitAuras" }

-- A druid of 60 on WoW Forever, alone, Myself on. `worn` is what the player
-- wears, by spell id: an aura table, or nothing.
local function session(scenario, worn, body)
	Mock.reset()
	Mock.setFlavour("camelot")
	Mock.class = "DRUID"
	Mock.groupSize = 0
	Mock.nameplates = {}
	local saved = {}
	for _, name in ipairs(TOUCHED) do saved[name] = rawget(_G, name) end
	local known = {}
	local function isKnown(id) return known[id] == true end
	rawset(_G, "IsSpellKnown", isKnown)
	rawset(_G, "IsPlayerSpell", isKnown)
	rawset(_G, "UnitLevel", function() return 60 end)
	rawset(_G, "IsInInstance", function() return false, "none" end)
	rawset(_G, "GetItemCount", function() return 0 end)
	local base = C_UnitAuras
	rawset(_G, "C_UnitAuras", setmetatable({
		GetUnitAuraBySpellID = function(unit, spellId)
			if unit == "player" then return worn[spellId] end
			return base.GetUnitAuraBySpellID(unit, spellId)
		end,
	}, { __index = base }))
	local ok, err = pcall(function()
		local ns = load(scenario)
		if not ns then return end
		local buff = ns.FindBuff("DRUID", "motw")
		if not buff then fail(scenario, "SKIPPED -- no Mark of the Wild for a druid") return end
		for _, id in ipairs(buff.ranks) do
			if (ns.RankLevel(id) or 1) <= 60 then known[id] = true end
		end
		H.freshPrompt(ns, scenario)
		ns.db.profile.sources.self = true
		ns.Guard("probe", ns.ProbeCapabilities)
		ns.Prompt:ApplyTarget(nil)
		ns.Prompt:InvalidateMacro()
		ns.addon:Tick()
		body(ns, buff)
		for _, e in ipairs(ns.errors or {}) do
			fail(scenario, "guarded: " .. tostring(e.where) .. " -> " .. tostring(e.err))
		end
	end)
	for _, name in ipairs(TOUCHED) do rawset(_G, name, saved[name]) end
	Mock.reset()
	if not ok then fail(scenario, "threw: " .. tostring(err)) end
end

-- Your own Mark of the Wild in the queue, or nil.
local function mine(ns)
	Mock.advance(4)
	for _, entry in ipairs(ns.BuildQueue()) do
		if entry.reason == "self" and entry.buff and entry.buff.key == "motw" then return entry end
	end
	return nil
end

do
	local scenario = "selffirst: off by default, your missing buff waits behind favours"
	session(scenario, {}, function(ns)
		if ns.defaults.profile.priority.self ~= false then fail(scenario, "Myself first is not off in a new profile") end
		local entry = mine(ns)
		if not entry then fail(scenario, "SKIPPED -- you were not offered Mark of the Wild") return end
		if entry.priority ~= ns.PRIORITY.self then
			fail(scenario, "with the switch off your missing buff ranks " .. tostring(entry.priority))
		end
	end)
end

do
	local scenario = "selffirst: on, your missing buff comes before everybody but your target"
	session(scenario, {}, function(ns)
		ns.db.profile.priority.self = true
		local entry = mine(ns)
		if not entry then fail(scenario, "SKIPPED -- you were not offered Mark of the Wild") return end
		if entry.priority ~= ns.PRIORITY.selfFirst then
			fail(scenario, "with the switch on your missing buff ranks " .. tostring(entry.priority))
		end
		if not (ns.PRIORITY.selfFirst > ns.PRIORITY.target and ns.PRIORITY.selfFirst < ns.PRIORITY.sweep
			and ns.PRIORITY.selfFirst < ns.PRIORITY.owed and ns.PRIORITY.selfFirst < ns.PRIORITY.asked) then
			fail(scenario, "Myself first does not sit between your target and everybody else")
		end
	end)
end

do
	local scenario = "selffirst: the switch is under Who comes first"
	session(scenario, {}, function(ns)
		local control = H.findOption(ns.optionsTable, "selfFirst")
		local page = H.placedOn(ns, "who.selfFirst")
		if not control or page ~= "who" then fail(scenario, "Myself first is not on Who to buff") return end
		control.set(nil, true)
		if ns.db.profile.priority.self ~= true or control.get() ~= true then
			fail(scenario, "switching it on does not write priority.self")
		end
		control.set(nil, false)
		if ns.db.profile.priority.self ~= false then fail(scenario, "switching it off does not write priority.self") end
	end)
end
