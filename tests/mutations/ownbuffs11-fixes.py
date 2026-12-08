# Mutations for the fixes in the own-buffs area: an item added to Add a spell
# of my own after a scan read the bags (Modules/MyBuffs/OwnSpells.lua,
# Changed). Each is caught by the scenario in
# tests/scenarios/ownbuffs11-fixes.lua that it names.

S = "runscenarios.py"

mutate("Modules/MyBuffs/OwnSpells.lua",
       "\tif ns.ForgetScrolls then ns.ForgetScrolls() end\n\tns.Guard(\"ProbeCapabilities\", ns.ProbeCapabilities)\n",
       "\tns.Guard(\"ProbeCapabilities\", ns.ProbeCapabilities)\n",
       "ownbuffs11-fix: a change to the own list keeps the old bag cache",
       expect="ownbuffs11-fix: an item added after a scan read the bags is offered", script=S)
