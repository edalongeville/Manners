# Mutations for the Achievements page: tests/scenarios/achievements-page.lua
# (Modules/Achievements/Board.lua, Achievements.lua's options and layout).
#
# Run by tests/selftest.py with mutate() in scenario scope. Each puts one rule
# back and names the scenario that objects.

S = "runscenarios.py"
P = "achievements-page: "
MAIN = "Modules/Achievements/Achievements.lua"
BOARD = "Modules/Achievements/Board.lua"

TABS = P + "three tabs, and where you stand over every one"
STAND = P + "the rank, its bar in words, the ladder and the figures"
CHIPS = P + "a chip for each kind with how many are complete, and Show all gets out of an empty list"
CARDS = P + "a card of several goals shows its goals as pips and its points; a hidden one keeps its secret"
SORT = P + "Sort by is the window's dropdown and the order is kept"
OVERLAP = P + "Not started and In progress do not overlap"
UNDO = P + "a greyed notification setting says why, and Start over can be undone once"
LEDGER = P + "the statistics are a ledger in two columns with the note under it"

mutate(MAIN, "\t\t\t{ \"achievements.achievementTest\", buttons = true },\n\t\t} },\n\t\t{ key = \"achievements.character\"",
       "\t\t} },\n\t\t{ key = \"achievements.character\"",
       "achievements-page: the example button is on no tab",
       expect=TABS, script=S)

mutate(MAIN, "	noAll = true,\n	subpages = {",
       "	subpages = {",
       "achievements-page: Achievements has an All tab",
       expect=TABS, script=S)

mutate(BOARD, 'row.rankText:SetText(L["%d / %d points to %s"]:format(points, nextRank.at, nextRank.name))',
       'row.rankText:SetText(L["%d / %d points to %s"]:format(points, points, nextRank.name))',
       "achievements-page: the rank bar names the wrong goal",
       expect=STAND, script=S)

mutate(BOARD, "for i, r in ipairs(A.RANKS) do if points >= r.at then at = i end end",
       "for i, r in ipairs(A.RANKS) do if points > r.at then at = i end end",
       "achievements-page: the ladder lags a step behind",
       expect=STAND, script=S)

mutate(BOARD, "if (st.earned[def.id] or 0) >= #def.goals then\n			done[def.theme]",
       "if (st.earned[def.id] or 0) > #def.goals then\n			done[def.theme]",
       "achievements-page: a chip never counts a complete achievement",
       expect=CHIPS, script=S)

mutate(BOARD, 'A.SetView("filter", "all")\n		Repaint(row)',
       'Repaint(row)',
       "achievements-page: Show all does not show all",
       expect=CHIPS, script=S)

mutate(BOARD, "card.secret = def.hidden and tier == 0",
       "card.secret = false",
       "achievements-page: a hidden moment gives itself away",
       expect=CARDS, script=S)

mutate(BOARD, "card.shield.number:SetText(tostring(got > 0 and got or most))",
       "card.shield.number:SetText(tostring(most))",
       "achievements-page: a card says what it can earn, never what it has",
       expect=CARDS, script=S)

mutate(MAIN, "set = function(_, value) SetView(\"sort\", value) end,",
       "set = function() end,",
       "achievements-page: Sort by changes nothing",
       expect=SORT, script=S)

mutate(MAIN, 'keep = keep and tier == 0 and Value(st, def) == 0 end',
       'keep = keep and tier == 0 end',
       "achievements-page: Not started includes what is in progress",
       expect=OVERLAP, script=S)

mutate(MAIN, "and next(fresh.metrics) == nil and next(fresh.earned) == nil",
       "",
       "achievements-page: Undo is offered over new progress",
       expect=UNDO, script=S)

mutate(MAIN, 'layout.offNotes["achievements.achievementTest"] = L["Choose a notification first."]',
       "local _ = layout",
       "achievements-page: Show an example greys out with no reason",
       expect=UNDO, script=S)

mutate(BOARD, "local cols = span >= 560 and 2 or 1",
       "local cols = 1",
       "achievements-page: the ledger keeps one column however wide",
       expect=LEDGER, script=S)
