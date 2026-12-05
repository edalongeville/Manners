# Mutations for toys and worn trinkets as spells of my own (issue 107): Core.lua's
# CustomHeld, ItemReady and the toy and equipment events, Prompt/Macro.lua's
# /use 13 or 14, Clicks.lua's Shaped, OwnSpells.lua's Label. Each is caught by
# the scenario in tests/scenarios/owntoys.lua that names it.

S = "runscenarios.py"

TOY = "owntoys: a toy from the toy box counts while owned and is used with /use item"
UNUSABLE = "owntoys: a toy the client calls unusable is not offered"
WORN = "owntoys: a worn trinket counts and is used with /use 13"
BAGS = "owntoys: a trinket in the bags but not worn is not offered"
BAR = "owntoys: the bar macro keeps a worn trinket's /use 13 as its own"

mutate("Core.lua",
       "\t\t\treturn 1, \"toy\"\n",
       "\t\t\treturn bagCount, nil\n",
       "owntoys: an owned toy not counted",
       expect=TOY, script=S)

mutate("Core.lua",
       "for _, slot in ipairs(TRINKET_SLOTS) do",
       "for _, slot in ipairs({}) do",
       "owntoys: the trinket slots never read",
       expect=WORN, script=S)

mutate("Core.lua",
       "return 0, \"unworn\"",
       "return bagCount, \"unworn\"",
       "owntoys: a trinket in the bags counted",
       expect=BAGS, script=S)

mutate("Prompt/Macro.lua",
       "if worn == 13 or worn == 14 then",
       "if false then",
       "owntoys: a worn trinket pressed as a bag item",
       expect=WORN, script=S)

mutate("Prompt/Macro.lua",
       "\t\ttostring(entry.buff.custom and ns.OwnItemHow and ns.OwnItemHow(entry.buff.item)) }, \"\\1\")",
       "\t\t\"\" }, \"\\1\")",
       "owntoys: the macro not rebuilt when the trinket changes slot",
       expect=WORN, script=S)

mutate("Core.lua",
       "function addon:PLAYER_EQUIPMENT_CHANGED() ns.ForgetHands() ns.ForgetScrolls() end",
       "function addon:PLAYER_EQUIPMENT_CHANGED() ns.ForgetHands() end",
       "owntoys: a change of gear not noticed by the counts",
       expect=WORN, script=S)

mutate("Core.lua",
       "function addon:TOYS_UPDATED() ns.ForgetScrolls() end",
       "function addon:TOYS_UPDATED() end",
       "owntoys: a change of the toy box not noticed",
       expect=TOY, script=S)

mutate("Core.lua",
       "if how == \"toy\" and type(toyUsable) == \"function\" then",
       "if false and type(toyUsable) == \"function\" then",
       "owntoys: a toy judged by the bag's usable test",
       expect=UNUSABLE, script=S)

mutate("Modules/MyBuffs/OwnSpells.lua",
       "line = how == \"notoy\" and TEXT.NOT_IN_TOYBOX or how == \"unworn\"",
       "line = how == \"unworn\"",
       "owntoys: the list never says a toy is not in the toy box",
       expect=TOY, script=S)

mutate("Modules/MyBuffs/OwnSpells.lua",
       "or how == \"unworn\" and TEXT.NOT_WORN or TEXT.NOT_IN_BAGS",
       "or TEXT.NOT_IN_BAGS",
       "owntoys: the list never says a trinket is not worn",
       expect=BAGS, script=S)

mutate("Clicks.lua",
       "(arg == \"13\" or arg == \"14\")",
       "false",
       "owntoys: the bar macro refuses a worn trinket's /use 13",
       expect=BAR, script=S)

mutate("Clicks.lua",
       " and ns.OwnTrinketWorn and ns.OwnTrinketWorn(tonumber(arg)) then",
       " then",
       "owntoys: a bare /use 13 taken for Manners' own with no trinket worn",
       expect="barpress: only a shape Manners writes is Manners'", script=S)
