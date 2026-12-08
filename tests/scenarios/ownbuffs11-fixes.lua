-- Fixes in the own-buffs area (Modules/MyBuffs/OwnSpells.lua). Every scenario
-- name starts with "ownbuffs11-fix:" so tests/mutations/ownbuffs11-fixes.py can
-- name the one that has to catch it.

local dir, H = ...
local fail, load, strangers, freshPrompt, findOption = H.fail, H.load, H.strangers, H.freshPrompt, H.findOption

local function mine(ns, want)
	for _, entry in ipairs(ns.BuildQueue()) do
		if entry.reason == "self" and (not want or tostring(entry.buff and entry.buff.key) == want) then return entry end
	end
	return nil
end

local TOUCHED = { "C_UnitAuras", "C_Spell", "IsSpellKnown", "IsPlayerSpell", "IsResting" }
local world

-- A priest on Forever who knows no extra spell, with the spell names in
-- opts.names and the auras world.auras (id -> source unit). A cut-down copy of
-- tests/scenarios/ownspell.lua's with().
local function with(scenario, opts, body)
	Mock.reset()
	Mock.setFlavour("camelot")
	Mock.class = "PRIEST"
	world = { names = opts.names or {}, byName = {}, auras = {} }
	for id, name in pairs(world.names) do world.byName[name] = id end
	local saved = {}
	for _, name in ipairs(TOUCHED) do saved[name] = rawget(_G, name) end
	local undo = strangers({})
	local ok, err = pcall(function()
		local ns = load(scenario)
		if not ns then return end
		local function knows() return false end
		rawset(_G, "IsSpellKnown", knows)
		rawset(_G, "IsPlayerSpell", knows)
		rawset(_G, "IsResting", function() return false end)
		local baseSpell = C_Spell
		rawset(_G, "C_Spell", setmetatable({
			GetSpellName = function(id) return world.names[id] or baseSpell.GetSpellName(id) end,
			GetSpellIDForSpellIdentifier = function(t) return tonumber(t) or world.byName[t] end,
			GetSpellInfo = function(t)
				local id = tonumber(t) or world.byName[t]
				if not id then return nil end
				return { name = world.names[id] or baseSpell.GetSpellName(id), spellID = id, iconID = 135932 }
			end,
			IsSpellHarmful = function() return false end,
			IsSpellPassive = function() return false end,
			IsSpellHelpful = function() return false end,
		}, { __index = baseSpell }))
		local baseAuras = C_UnitAuras
		local function aura(id)
			return { spellId = id, name = world.names[id] or ("Aura " .. id), sourceUnit = world.auras[id],
				expirationTime = Mock.now + 600, duration = 600 }
		end
		rawset(_G, "C_UnitAuras", setmetatable({
			GetUnitAuraBySpellID = function(unit, id)
				if unit ~= "player" or world.auras[id] == nil then return nil end
				return aura(id)
			end,
			GetAuraDataBySpellName = function(unit, name)
				if unit ~= "player" then return nil end
				for id in pairs(world.auras) do
					if world.names[id] == name then return aura(id) end
				end
				return nil
			end,
		}, { __index = baseAuras }))
		freshPrompt(ns, scenario)
		ns.db.profile.sources.self = true
		ns.Guard("probe", ns.ProbeCapabilities)
		body(ns)
		for _, e in ipairs(ns.errors or {}) do
			fail(scenario, "guarded: " .. tostring(e.where) .. " -> " .. tostring(e.err))
		end
	end)
	undo()
	for _, name in ipairs(TOUCHED) do rawset(_G, name, saved[name]) end
	Mock.reset()
	if not ok then fail(scenario, "threw: " .. tostring(err)) end
end

local function add(ns, text)
	findOption(ns.optionsTable, "ownSpellAdd").set({ "ownSpellAdd" }, text)
	return ns.OwnSpells.Said()
end

local function list(ns) return ns.db.char.ownSpells or {} end

-- An Elemental Attractor: an item whose use casts Magical Awareness.
local ATTRACTOR, AWARE = 50001, 60001
local function items(bags)
	local saved = rawget(_G, "C_Item")
	local names = { [ATTRACTOR] = "Elemental Attractor" }
	rawset(_G, "C_Item", setmetatable({
		GetItemCount = function(id) return bags[id] or 0 end,
		GetItemNameByID = function(id) return names[id] end,
		GetItemIconByID = function() return 134400 end,
		GetItemInfoInstant = function(t)
			for id, name in pairs(names) do if t == name or t == id then return id end end
			return nil
		end,
		GetItemSpell = function(id) if id == ATTRACTOR then return "Magical Awareness", AWARE end end,
		IsUsableItem = function(id) return (bags[id] or 0) > 0 end,
		RequestLoadItemDataByID = function() end,
	}, { __index = saved or {} }))
	return function() rawset(_G, "C_Item", saved) end
end

-- The bag cache (Core.lua's ScrollCount) is built by a scan before the item
-- is added: adding it must not leave the cache blind to it until the next
-- bag event.
do
	local scenario = "ownbuffs11-fix: an item added after a scan read the bags is offered"
	with(scenario, { names = { [AWARE] = "Magical Awareness" } }, function(ns)
		local undo = items({ [ATTRACTOR] = 1 })
		ns.ForgetScrolls()
		Mock.advance(5)
		ns.BuildQueue()
		if ns.OwnItemsHeld then ns.OwnItemsHeld() end
		local line = add(ns, "Elemental Attractor")
		if not (#list(ns) == 1 and list(ns)[1].item == ATTRACTOR) then
			fail(scenario, "not added: " .. tostring(line)) undo() return
		end
		Mock.advance(5)
		local entry = mine(ns)
		if not (entry and entry.buff and entry.buff.item == ATTRACTOR) then
			fail(scenario, "the attractor is not offered after the add")
		end
		if ns.OwnItemsHeld() ~= true then
			fail(scenario, "the bag cache does not count the attractor as held")
		end
		undo()
	end)
end
