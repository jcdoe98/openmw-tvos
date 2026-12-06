-- LOOKAROUND: at night, stands the player in a Balmora street (where you come out of the Eight Plates) and turns a quarter
-- turn every 20 s of real time, for screenshots of the buildings around (e.g. Glow in the Dahrk windows).
local world = require('openmw.world')
local core = require('openmw.core')
local types = require('openmw.types')
local util = require('openmw.util')
local frames, start, spot, turn = 0, nil, nil, -1
return { engineHandlers = { onUpdate = function()
    frames = frames + 1
    local p = world.players[1]
    if frames == 5 then
        world.mwscript.getGlobalVariables(p).gamehour = 22
        -- where the game puts you when you walk out of the Eight Plates: out in the street, facing away from the door
        for _, d in ipairs(world.getCellByName('Balmora, Eight Plates'):getAll(types.Door)) do
            local dest = types.Door.destCell(d)
            if dest and dest.isExterior then spot = { cell = dest, pos = types.Door.destPosition(d) } end
        end
        print('LOOKAROUND door found: ' .. tostring(spot ~= nil))
        start = core.getRealTime()
    end
    if not start or not spot then return end
    local t = math.floor((core.getRealTime() - start) / 20)
    if t ~= turn and t < 4 then
        turn = t
        p:teleport(spot.cell, spot.pos, { onGround = true, rotation = util.transform.rotateZ(turn * math.pi / 2) })
        print('LOOKAROUND turn ' .. turn)
    end
end } }
