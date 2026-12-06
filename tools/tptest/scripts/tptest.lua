-- TPTEST: fast-travel memory test. Hops the player between travel hubs every 60 s of real time, then back to
-- Seyda Neen, and stays there; the memory line every 10 s in openmw.log shows whether memory grows and comes back.
local world = require('openmw.world')
local util = require('openmw.util')
local core = require('openmw.core')

local stops = {
    { -3, -2, 'Balmora' }, { 3, -11, 'Vivec' }, { 6, -7, 'Suran' }, { -2, 6, 'Ald-ruhn' },
    { -11, 11, 'Gnisis' }, { -2, 2, 'Caldera' }, { 1, -13, 'Ebonheart' }, { 17, 4, 'Sadrith Mora' },
    { -2, -9, 'Seyda Neen' },
}
local hop = 0
local nextTime = nil

return {
    engineHandlers = {
        onUpdate = function()
            local now = core.getRealTime()
            if not nextTime then nextTime = now + 30 return end
            if now < nextTime or hop >= #stops then return end
            nextTime = now + 60
            hop = hop + 1
            local s = stops[hop]
            print(string.format('TPTEST hop %d %s', hop, s[3]))
            world.players[1]:teleport(world.getExteriorCell(s[1], s[2]),
                util.vector3(s[1] * 8192 + 4096, s[2] * 8192 + 4096, 4000), { onGround = true })
        end,
    },
}
