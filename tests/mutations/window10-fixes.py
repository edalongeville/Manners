# Mutations for bug hunt round 10, the options window: a panel's last switch
# and its hairline, the On or Off word's room. Caught by
# tests/scenarios/window10-fixes.lua.

S = "runscenarios.py"

mutate("Options/Window/Widgets.lua",
       "\t\trow.rule:SetShown(not row.compact and not row.lastInPanel)\n",
       "\t\trow.rule:SetShown(not row.compact)\n",
       "window10: a click brings the last switch's hairline back",
       expect="after a click the last switch of Target and focus draws its hairline", script=S)

mutate("Options/Window/WindowPage.lua",
       "\t\tlocal note = last.row.offNote\n\t\tlast.row.lastInPanel = not (note and note:IsShown())\n",
       "\t\tlocal note = last.row.offNote\n\t\tlast.row.lastInPanel = not note\n",
       "window10: a note once made keeps the hairline",
       expect="with no note under it the panel's last switch now draws its hairline", script=S)

mutate("Options/Window/Widgets.lua",
       "\treturn math.max(SW_WORD, math.ceil(row.wordW) + 8)\n",
       "\treturn SW_WORD\n",
       "window10: a long word given no room",
       expect="the word Desactivado starts at", script=S)
