# What round 11's guild fixes pinned (tests/scenarios/guilds11-fixes.lua):
# Skip these guilds reaches the resurrection offer and a passer-by remembered,
# and folds the capitals of Latin-1, Latin Extended-A and Cyrillic as well as
# A to Z (Queue.lua FoldGuild, SkippedGuilds, GuildFitsWild, TidyGuildList).
#
# Run by selftest.py with mutate() in scope.

S = "runscenarios.py"
CASE = "guilds11-fix: a guild typed in small letters is left out, whatever its script"

mutate("Resurrect.lua",
       "\tif ns.GuildLeftOut(db, nil, unit, name, now)\n",
       "\tif false and ns.GuildLeftOut(db, nil, unit, name, now)\n",
       "guilds11-fix: the resurrection never reads the guild list",
       expect="guilds11-fix: a dead member of a listed guild is offered no resurrection", script=S)

mutate("Queue.lua",
       "\t\t\tor (nearby and memo.guild and ns.GuildLeftOut(db, memo.guild))\n",
       "",
       "guilds11-fix: a passer-by remembered keeps being offered once the guild is listed",
       expect="guilds11-fix: a passer-by remembered is let go once the guild is listed", script=S)

mutate("Queue.lua",
       "\t\tif code >= 0xC0 and code <= 0xDE and code ~= 0xD7 then\n",
       "\t\tif false then\n",
       "guilds11-fix: Latin-1 capitals are not folded",
       expect=CASE, script=S)

mutate("Queue.lua",
       "\t\telseif (code >= 0x100 and code <= 0x137) or (code >= 0x14A and code <= 0x177) then\n",
       "\t\telseif false then\n",
       "guilds11-fix: Latin Extended-A even capitals are not folded",
       expect=CASE, script=S)

mutate("Queue.lua",
       "\t\telseif (code >= 0x139 and code <= 0x148) or (code >= 0x179 and code <= 0x17E) then\n",
       "\t\telseif false then\n",
       "guilds11-fix: Latin Extended-A odd capitals are not folded",
       expect=CASE, script=S)

mutate("Queue.lua",
       "\t\telseif code >= 0x410 and code <= 0x42F then\n",
       "\t\telseif false then\n",
       "guilds11-fix: Cyrillic capitals are not folded",
       expect=CASE, script=S)

mutate("Queue.lua",
       "\t\tname = name:gsub(\"[A-Z]+\", lower)\n",
       "\t\tname = name:lower()\n",
       "guilds11-fix: lower over the whole name breaks the UTF-8 lead bytes",
       expect=CASE, script=S)

mutate("Queue.lua",
       "\t\t\tlocal key = FoldGuild(name)\n",
       "\t\t\tlocal key = name:lower()\n",
       "guilds11-fix: the box keeps repeats outside A to Z",
       expect="guilds11-fix: the box drops repeats in any script's case", script=S)
