# The card key presses only the armed card that is on screen.

S = "runscenarios.py"
N = "combat-cardkey: "

mutate("Modules/Combat/Moments.lua",
       'if b and b:IsShown() and b:GetAttribute("macrotext1") then\n\t\t\tb:Click("LeftButton", true)',
       'if b and b:GetAttribute("macrotext1") then\n\t\t\tb:Click("LeftButton", true)',
       "combat-cardkey: the key presses a card that is not on screen",
       expect=N + "a card that is not on screen is not pressed", script=S)

mutate("Modules/Combat/Moments.lua",
       'b:Click("LeftButton", true)\n\t\t\treturn\n',
       'b:Click("LeftButton", true)\n',
       "combat-cardkey: the key presses every card on screen",
       expect=N + "one press presses one card, the first on screen", script=S)

mutate("Modules/Combat/Bindings.xml",
       '<Binding name="CLICK MannersCardKey:LeftButton" category="Manners: Combat"/>',
       '',
       "combat-cardkey: the binding is not declared",
       expect=N + "the binding is declared, named, and clicks the router", script=S)
