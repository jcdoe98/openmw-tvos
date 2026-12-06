-- VIVECVIEW: puts the player at the Vivec walkway view (from the Arph vivec.omwsave) where the simulator draws a water
-- band over the stone, so a fresh game can be checked there without copying a save.
local world = require('openmw.world')
local util = require('openmw.util')
local frames = 0
return { engineHandlers = { onUpdate = function()
    frames = frames + 1
    if frames ~= 5 then return end
    print('VIVECVIEW teleport')
    world.players[1]:teleport(world.getExteriorCell(5, -10), util.vector3(43045.46, -81479.56, 577),
        { rotation = util.transform.rotateZ(-1.6522909) * util.transform.rotateX(0.25401226) })
end } }
