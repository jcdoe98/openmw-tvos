-- NIGHT: sets the clock to 22:00 a few frames in (the console's "set gamehour" doesn't stick on a new game)
local world = require('openmw.world')
local frames = 0
return { engineHandlers = { onUpdate = function()
    frames = frames + 1
    if frames ~= 5 then return end
    world.mwscript.getGlobalVariables(world.players[1]).gamehour = 22
    print('NIGHT set 22:00')
end } }
