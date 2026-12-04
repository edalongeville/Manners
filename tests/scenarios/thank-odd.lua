-- "Look puzzled at a buff that does nothing for me" (prompt.thankOdd, off;
-- Favours.lua ns.OddGift, ns.OddGiftClass, ns.ODD_EMOTES, Send;
-- Options/Say.lua thankOdd; ThankPress.lua TP.Summary): a Blessing of Might on
-- a mage, an Arcane Intellect on a warrior, a Scroll handed to the wrong class:
-- one of the puzzled looks instead of the thank-you, and no whisper with it.
--
-- Every scenario name starts with "thank-odd:" so the mutations in
-- tests/mutations/thank-odd.py can name the one that has to catch them.

local dir, H = ...
local fail, load = H.fail, H.load
local strangers, freshPrompt, primeAuras, favourFrom, findOption =
	H.strangers, H.freshPrompt, H.primeAuras, H.favourFrom, H.findOption

local TOUCHED = { "IsInInstance", "DoEmote", "SendChatMessage", "C_ChatInfo", "UnitAffectingCombat", "IsResting",
	"UnitGUID", "IsStealthed" }
local original = {}
for _, name in ipairs(TOUCHED) do original[name] = rawget(_G, name) end

local emotes, whispers = {}, {}

-- One session: the flavour and class, Anna on a nameplate, the thank-you and
-- the whisper on. opts: ask (Ask me before thanking), odd (the switch, on
-- unless false).
local function with(scenario, flavour, class, opts, body)
	opts = opts or {}
	Mock.reset()
	Mock.setFlavour(flavour)
	Mock.class = class
	Mock.nameplates = { "nameplate1" }
	emotes, whispers = {}, {}
	rawset(_G, "IsInInstance", function() return false, "none" end)
	rawset(_G, "DoEmote", function(emote, target) emotes[#emotes + 1] = { emote, target } end)
	rawset(_G, "C_ChatInfo", nil)
	rawset(_G, "SendChatMessage", function(text, channel, _, target)
		whispers[#whispers + 1] = { text = text, channel = channel, target = target }
	end)
	rawset(_G, "UnitAffectingCombat", function() return false end)
	rawset(_G, "IsResting", function() return false end)
	rawset(_G, "UnitGUID", function(unit)
		local name = Mock.unitNames and Mock.unitNames[unit]
		return "Player-1-" .. (type(name) == "table" and table.concat(name, "-") or tostring(unit))
	end)
	local undo = strangers({ nameplate1 = { "Anna", "Aim" } })
	local ok, err = pcall(function()
		local ns = load(scenario)
		if not ns then return end
		ns.KeyNudge = nil
		freshPrompt(ns, scenario)
		H.extrasOn(ns)
		local p = ns.db.profile.prompt
		p.thankEmote, p.thankWhisper = true, true
		p.thankAsk = opts.ask == true
		-- No favour owed back: a debt carries the whisper on its own card instead.
		ns.db.profile.sources.owed = false
		p.thankOdd = opts.odd ~= false
		primeAuras(ns)
		if not ns.auraScan.primed then fail(scenario, "SKIPPED -- the baseline never settled") return end
		Mock.timers = {}
		Mock.printed = {}
		body(ns)
		for _, e in ipairs(ns.errors or {}) do
			fail(scenario, "guarded: " .. tostring(e.where) .. " -> " .. tostring(e.err))
		end
	end)
	undo()
	for _, name in ipairs(TOUCHED) do rawset(_G, name, original[name]) end
	Mock.reset()
	if not ok then fail(scenario, "threw: " .. tostring(err)) end
end

-- A spell id of the buff with this key on this client.
local function idOf(ns, key)
	local best
	for id, buff in pairs(ns.BUFF_BY_ID or {}) do
		if buff.key == key and (best == nil or id < best) then best = id end
	end
	return best
end

local nextId = 5100
local function favour(ns, id)
	nextId = nextId + 1
	return favourFrom(ns, "nameplate1", id, nextId)
end

local function isOdd(ns, token)
	for _, name in ipairs(ns.ODD_EMOTES) do if name == token then return true end end
	return false
end

-- One thank that went, or why not.
local function oneEmote(ns, scenario, what)
	if #emotes ~= 1 then
		fail(scenario, what .. ": " .. #emotes .. " emotes")
		return nil
	end
	return emotes[1][1]
end

do
	local scenario = "thank-odd: off by default, the normal thanks go to a mage given Might"
	with(scenario, "camelot", "MAGE", { odd = false }, function(ns)
		if ns.defaults.profile.prompt.thankOdd ~= false then fail(scenario, "the switch is not off in a new profile") end
		local id = idOf(ns, "might")
		if not id then fail(scenario, "no Blessing of Might on this client") return end
		favour(ns, id)
		local token = oneEmote(ns, scenario, "the switch off")
		if token and token ~= "THANK" then fail(scenario, "with the switch off the emote was " .. token) end
		if #whispers ~= 1 then fail(scenario, "with the switch off " .. #whispers .. " whispers went") end
	end)
end

do
	local scenario = "thank-odd: a mage thanked for Blessing of Might looks puzzled and whispers nothing"
	with(scenario, "camelot", "MAGE", nil, function(ns)
		local id = idOf(ns, "might")
		if not id then fail(scenario, "no Blessing of Might on this client") return end
		favour(ns, id)
		local token = oneEmote(ns, scenario, "a mage given Might")
		if token and not isOdd(ns, token) then fail(scenario, "the emote was " .. token .. ", not a puzzled look") end
		if #whispers ~= 0 then fail(scenario, #whispers .. " whispers went with the puzzled look") end
		-- Every look in the list is one the client has: no empty or doubled name.
		local seen = {}
		for _, name in ipairs(ns.ODD_EMOTES) do
			if type(name) ~= "string" or name == "" or seen[name] then fail(scenario, "ODD_EMOTES holds " .. tostring(name)) end
			seen[name] = true
		end
		if #ns.ODD_EMOTES < 2 then fail(scenario, "one look only") end
	end)
end

do
	local scenario = "thank-odd: a warrior thanked for Arcane Intellect looks puzzled and whispers nothing"
	with(scenario, "camelot", "WARRIOR", nil, function(ns)
		local id = idOf(ns, "intellect")
		if not id then fail(scenario, "no Arcane Intellect on this client") return end
		favour(ns, id)
		local token = oneEmote(ns, scenario, "a warrior given Intellect")
		if token and not isOdd(ns, token) then fail(scenario, "the emote was " .. token .. ", not a puzzled look") end
		if #whispers ~= 0 then fail(scenario, #whispers .. " whispers went with the puzzled look") end
	end)
end

do
	local scenario = "thank-odd: a mage thanked for Arcane Intellect gets the normal thanks"
	with(scenario, "camelot", "MAGE", nil, function(ns)
		local id = idOf(ns, "intellect")
		if not id then fail(scenario, "no Arcane Intellect on this client") return end
		favour(ns, id)
		local token = oneEmote(ns, scenario, "a mage given Intellect")
		if token and token ~= "THANK" then fail(scenario, "the emote was " .. token) end
		if #whispers ~= 1 then fail(scenario, #whispers .. " whispers went, not the one") end
	end)
end

do
	local scenario = "thank-odd: on Mists, Might and Brilliance are never odd"
	with(scenario, "mists", "MAGE", nil, function(ns)
		local might = idOf(ns, "might")
		if not might then fail(scenario, "no Blessing of Might on Mists") return end
		local buff = ns.BUFF_BY_ID[might]
		if buff.meleeOnly then fail(scenario, "Might is melee only on Mists") end
		if ns.OddGift(might) then fail(scenario, "a mage's Might is odd on Mists") end
		favour(ns, might)
		local token = oneEmote(ns, scenario, "a mage given Might on Mists")
		if token and token ~= "THANK" then fail(scenario, "the emote was " .. token) end
		local intellect = idOf(ns, "intellect")
		if intellect and ns.BUFF_BY_ID[intellect].manaOnly then fail(scenario, "Brilliance is mana only on Mists") end
	end)
	scenario = "thank-odd: on Mists, a warrior given Brilliance is thanked as usual"
	with(scenario, "mists", "WARRIOR", nil, function(ns)
		local intellect = idOf(ns, "intellect")
		if not intellect then fail(scenario, "no Brilliance on Mists") return end
		if ns.OddGift(intellect) then fail(scenario, "a warrior's Brilliance is odd on Mists") end
		favour(ns, intellect)
		local token = oneEmote(ns, scenario, "a warrior given Brilliance on Mists")
		if token and token ~= "THANK" then fail(scenario, "the emote was " .. token) end
	end)
end

do
	local scenario = "thank-odd: the switch is shown to a warrior and a mage, never a paladin"
	for _, case in ipairs({ { "PALADIN", false }, { "WARRIOR", true }, { "MAGE", true } }) do
		with(scenario, "camelot", case[1], nil, function(ns)
			if ns.OddGiftClass() ~= case[2] then
				fail(scenario, case[1] .. ": OddGiftClass is " .. tostring(ns.OddGiftClass()))
			end
			local option = findOption(ns.optionsTable, "thankOdd")
			if not option then fail(scenario, "no thankOdd option") return end
			if option.hidden() == case[2] then
				fail(scenario, case[1] .. ": the switch is " .. (option.hidden() and "hidden" or "shown"))
			end
		end)
	end
end

do
	local scenario = "thank-odd: the held thank-you's tooltip names the puzzled look"
	with(scenario, "camelot", "WARRIOR", { ask = true }, function(ns)
		local id = idOf(ns, "intellect")
		if not id then fail(scenario, "no Arcane Intellect on this client") return end
		favour(ns, id)
		local entry
		for _, e in ipairs(ns.BuildQueue()) do if e.thank then entry = e end end
		if not entry then
			local dump = {}
			for _, e in ipairs(ns.BuildQueue()) do dump[#dump + 1] = tostring(e.name) .. "/" .. tostring(e.reason) end
			fail(scenario, "no thank-you waits on the prompt: " .. table.concat(dump, ", ") .. " | " .. table.concat(Mock.printed, " "))
			return
		end
		if #emotes ~= 0 then fail(scenario, "a thank went by itself") end
		local text = table.concat(ns.ThankPress.Summary(entry), "\n")
		if not text:find("puzzled", 1, true) then fail(scenario, "the summary does not name the look: " .. text) end
		if text:find("Whisper", 1, true) then fail(scenario, "the summary promises a whisper with the look: " .. text) end
		ns.db.profile.prompt.thankOdd = false
		text = table.concat(ns.ThankPress.Summary(entry), "\n")
		if text:find("puzzled", 1, true) then fail(scenario, "the summary names the look with the switch off: " .. text) end
	end)
end

do
	local scenario = "thank-odd: a Scroll is odd for the right class"
	local SCROLL_STRENGTH, SCROLL_INTELLECT, SCROLL_SPIRIT = 8118, 8096, 8112
	with(scenario, "camelot", "MAGE", nil, function(ns)
		if not ns.OddGift(SCROLL_STRENGTH) then fail(scenario, "a mage's Scroll of Strength is not odd") end
		if ns.OddGift(SCROLL_INTELLECT) or ns.OddGift(SCROLL_SPIRIT) then fail(scenario, "a mage's Scroll of Intellect or Spirit is odd") end
		if ns.OddGift(nil) or ns.OddGift("8118") then fail(scenario, "a non-number is odd") end
	end)
	with(scenario, "camelot", "WARRIOR", nil, function(ns)
		if ns.OddGift(SCROLL_STRENGTH) then fail(scenario, "a warrior's Scroll of Strength is odd") end
		if not ns.OddGift(SCROLL_INTELLECT) or not ns.OddGift(SCROLL_SPIRIT) then
			fail(scenario, "a warrior's Scroll of Intellect or Spirit is not odd")
		end
	end)
	with(scenario, "camelot", "PALADIN", nil, function(ns)
		if ns.OddGift(SCROLL_STRENGTH) or ns.OddGift(SCROLL_INTELLECT) then fail(scenario, "a paladin's scroll is odd") end
	end)
end
