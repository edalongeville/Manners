# The interrupt card and the client's own spell data: a cast no interrupt stops stays dark.
S = "runscenarios.py"
P = "interrupt-data: "
DYNAMITE = P + "Throw Dynamite with a hidden flag keeps Counterspell dark"
TABLE = P + "the table is Forever's alone"
NAME = P + "a hidden id falls back to the English name"
LANGUAGE = P + "the name is not read on another language"
PLAIN_ID = P + "a plain id the table lacks lights even under a listed name"
PLAIN_FLAG = P + "a plain interruptible flag from the game is trusted"
DAMAGE = P + "a cast that damage cancels is not listed and lights"
CHANNEL = P + "a channel's spell id is read at its own place"

mutate("Modules/Combat/MomentsSense.lua",
       "\t\tif no then return \"no\", \"it cannot be interrupted\" end\n",
       "",
       "interrupt-data: a listed cast does not darken the card",
       expect=DYNAMITE, script=S)
mutate("Modules/Combat/UninterruptibleData.lua",
       "ns.UNINTERRUPTIBLE = ids or {}",
       "ns.UNINTERRUPTIBLE = {}",
       "interrupt-data: Forever's table is empty",
       expect=TABLE, script=S)
mutate("Modules/Combat/MomentsSense.lua",
       "return byName[plain(rawName)] == true, \"name\"",
       "return false, \"name\"",
       "interrupt-data: the name never darkens",
       expect=NAME, script=S)
mutate("Modules/Combat/UninterruptibleData.lua",
       "(locale == \"enUS\" or locale == \"enGB\") and names or nil",
       "names",
       "interrupt-data: the names are read on every language",
       expect=LANGUAGE, script=S)
mutate("Modules/Combat/MomentsSense.lua",
       "\t\treturn (ns.UNINTERRUPTIBLE or {})[plain(rawId)] == true, \"id\"\n",
       "\t\tif (ns.UNINTERRUPTIBLE or {})[plain(rawId)] == true then return true, \"id\" end\n",
       "interrupt-data: a plain id the table lacks asks the name",
       expect=PLAIN_ID, script=S)
mutate("Modules/Combat/MomentsSense.lua",
       "if info and (Secret(rawNotInt) or type(rawNotInt) == \"nil\") then",
       "if info and true then",
       "interrupt-data: the data outranks a plain flag",
       expect=PLAIN_FLAG, script=S)
mutate("Modules/Combat/MomentsSense.lua",
       "rawName, _, _, _, _, _, rawNotInt, rawId = UnitChannelInfo(\"target\")",
       "rawName, _, _, _, _, _, rawId, rawNotInt = UnitChannelInfo(\"target\")",
       "interrupt-data: a channel's id is read at the flag's place",
       expect=CHANNEL, script=S)
mutate("Modules/Combat/UninterruptibleData.lua",
       "ns.UNINTERRUPTIBLE = ids or {}",
       "if ids then ids[16045] = true end ns.UNINTERRUPTIBLE = ids or {}",
       "interrupt-data: a damage-cancellable channel is listed",
       expect=DAMAGE, script=S)
