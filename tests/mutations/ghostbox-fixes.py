# The move mode's boxes over the fight buttons go when the move ends.

S = "runscenarios.py"

mutate("Modules/Combat/Placement.lua",
       "joined = function() return joined end,\n",
       "joined = function() return false end,\n",
       "ghostbox-fix: Done leaves a box over a fight button",
       expect="ghostbox-fix: Done after the cards' preview ended by itself leaves nothing either", script=S)
