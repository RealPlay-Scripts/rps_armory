
--[[
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--]]

fx_version 'cerulean'

game 'gta5'

lua54 'yes'

name 'rps_armory'

author 'Realplay Scrips'

description 'Standalone job armory: shared storages + quartermaster loadouts, built on rps_lib (any map)'

version     '1.0.1'

--[[
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--]]

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/client.lua'
}

server_scripts {
    'server/server.lua'
}

--[[
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--]]

dependency {
    'rps_lib'
}

escrow_ignore {
    'config.lua'
}

--[[
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--]]
rps_repo 'rps_armory'

-- RealPlay Scripts update checker
server_script 'rps_version.lua'
