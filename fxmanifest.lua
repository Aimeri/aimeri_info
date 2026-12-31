fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aimeri_info'
author 'Aimeri'
description 'Character and player information dashboard powered by aimeri_bridge.'
version '1.0.0'

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/app.js'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts { 'client/main.lua' }
server_scripts { 'server/main.lua' }

dependencies { 'aimeri_bridge', 'ox_lib' }
