# Issue 124: a thank held by the ten-second gap is asked again once it is over.

S = "runscenarios.py"

mutate("Favours.lua",
       "if why == L[\"thanked somebody a moment ago\"] and not seen.gapRetry and lastAt\n",
       "if false and why == L[\"thanked somebody a moment ago\"] and not seen.gapRetry and lastAt\n",
       "thankgap-fix: a thank held by the gap is dropped",
       expect="thankgap-fix: a second buffer inside the gap is thanked once the gap is over", script=S)

mutate("Favours.lua",
       "if why == L[\"thanked somebody a moment ago\"] and not seen.gapRetry and lastAt\n",
       "if why == L[\"thanked somebody a moment ago\"] and lastAt\n",
       "thankgap-fix: a thank held by the gap is asked again every time",
       expect="thankgap-fix: a thank held by the gap is asked again once, not over and over", script=S)
