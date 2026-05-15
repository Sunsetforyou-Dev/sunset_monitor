fx_version 'cerulean'
game 'gta5'
lua54 'yes'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

shared_scripts {
    'config.lua',
}

server_scripts {
    'config.server.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
}

escrow_ignore {
	'config.lua',
    'config.server.lua',
	'server/main.lua',
}
