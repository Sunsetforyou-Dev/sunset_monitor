Config = Config or {}

Config.ServerDebug = true

-- Add the identifiers that are allowed to use spectate/input capture commands here.
-- Examples:
-- 'license:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx'
-- 'steam:110000100000000'
-- 'discord:123456789012345678'
Config.AdminIdentifiers = {
    'discord:816640087366434836',
}

Config.Commands = {
    spectate = 'spec', -- Spectate ผู้เล่นอย่างเดียว
    inputCapture = 'inputcap', -- ดู input keyboard/mouse อย่างเดียว
    spectateMonitor = 'specmon', -- Spectate พร้อมดู input keyboard/mouse
    spectateOff = 'specoff', -- หยุด spectate
    inputCaptureOff = 'inputcapoff', -- หยุด input capture
    monitorOff = 'monitoroff', -- หยุดทั้ง spectate และ input capture
}
