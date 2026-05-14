local isSpectating = false
local currentTarget = nil
local savedState = nil

local captureEnabled = false
local captureWatcherCount = 0
local previousKeys = {}
local debugPackets = 0
local debugWindowStart = 0
local allowedInputKeys = {}
local captureSession = 0

local function debugPrint(message)
    if Config.Debug or Config.InputDiagnostics then
        print(('[spec-monitor] %s'):format(message))
    end
end

local function notify(message)
    TriggerEvent('chat:addMessage', {
        args = { Config.NotifyPrefix or '[Spectate] ', message }
    })
end

local function buildAllowedInputKeys()
    for _, key in ipairs(Config.BrowserKeys or {}) do
        if type(key.id) == 'string' then
            allowedInputKeys[key.id] = true
        end
    end

    for _, button in ipairs(Config.MouseButtons or {}) do
        if type(button.id) == 'string' then
            allowedInputKeys[button.id] = true
        end
    end
end

buildAllowedInputKeys()

local function sendInputDelta(delta, source)
    TriggerServerEvent('spec:inputUpdate', delta, GetGameTimer())

    if Config.Debug or Config.InputDiagnostics then
        for key, pressed in pairs(delta) do
            debugPrint(('key=%s source=%s pressed=%s'):format(key, source or 'unknown', tostring(pressed)))
        end

        debugPackets = debugPackets + 1

        local now = GetGameTimer()
        if debugWindowStart == 0 then
            debugWindowStart = now
        elseif now - debugWindowStart >= 5000 then
            debugPrint(('target input packets=%s watchers=%s browserKeys=%s mouseButtons=%s'):format(
                debugPackets,
                captureWatcherCount,
                #(Config.BrowserKeys or {}),
                #(Config.MouseButtons or {})
            ))
            debugPackets = 0
            debugWindowStart = now
        end
    end
end

local function buildNuiKeyMap()
    return {
        keys = Config.BrowserKeys or {},
        mouse = Config.MouseButtons or {}
    }
end

local function resetNui()
    SendNUIMessage({ action = 'reset' })
end

local function nextCaptureSession()
    captureSession = captureSession + 1
    return captureSession
end

local function setNuiCapture(enabled, session)
    SendNUIMessage({
        action = 'capture:set',
        enabled = enabled == true,
        keyMap = buildNuiKeyMap(),
        session = session or captureSession
    })

    SetNuiFocus(enabled == true, false)
    SetNuiFocusKeepInput(enabled == true)
end

local function closeNui()
    SendNUIMessage({ action = 'hide' })
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    resetNui()
end

local function restoreSpectator()
    if not isSpectating then
        return
    end

    NetworkSetInSpectatorMode(false, PlayerPedId())

    local ped = PlayerPedId()
    FreezeEntityPosition(ped, false)
    SetEntityVisible(ped, true, false)
    SetEntityInvincible(ped, false)
    SetEntityCollision(ped, true, true)

    if savedState and savedState.coords then
        SetEntityCoordsNoOffset(ped, savedState.coords.x, savedState.coords.y, savedState.coords.z, false, false, false)
        SetEntityHeading(ped, savedState.heading or GetEntityHeading(ped))
    end

    isSpectating = false
    currentTarget = nil
    savedState = nil
    closeNui()
end

local function findTargetPed(serverId)
    local timeout = GetGameTimer() + 5000

    while GetGameTimer() < timeout do
        local player = GetPlayerFromServerId(serverId)
        if player ~= -1 and NetworkIsPlayerActive(player) then
            local ped = GetPlayerPed(player)
            if ped and ped ~= 0 and DoesEntityExist(ped) then
                return ped
            end
        end

        Wait(100)
    end

    return nil
end

RegisterNetEvent('spec:beginSpectate', function(target)
    restoreSpectator()

    if type(target) ~= 'table' or not target.id then
        notify('Invalid spectate target.')
        return
    end

    local ped = PlayerPedId()
    savedState = {
        coords = GetEntityCoords(ped),
        heading = GetEntityHeading(ped)
    }

    isSpectating = true
    currentTarget = target.id

    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, false, false)
    SetEntityInvincible(ped, true)
    SetEntityCollision(ped, false, false)

    SendNUIMessage({
        action = 'show',
        target = {
            id = target.id,
            name = target.name or ('Player ' .. target.id)
        }
    })
    SetNuiFocus(false, false)

    CreateThread(function()
        local targetPed = findTargetPed(target.id)

        if not isSpectating or currentTarget ~= target.id then
            return
        end

        if not targetPed then
            notify('Target is not streamed in yet. Input monitor is still active.')
            return
        end

        NetworkSetInSpectatorMode(true, targetPed)
    end)
end)

RegisterNetEvent('spec:endSpectate', function(reason)
    restoreSpectator()

    if reason and reason ~= '' then
        notify(reason)
    end
end)

RegisterNetEvent('spec:setInputCapture', function(enabled, watcherCount)
    local nextEnabled = enabled == true and (watcherCount or 0) > 0

    if captureEnabled == nextEnabled and captureWatcherCount == (watcherCount or 0) then
        return
    end

    local nextSession = nextCaptureSession()
    captureEnabled = nextEnabled
    captureWatcherCount = watcherCount or 0
    debugPrint(('capture enabled=%s watchers=%s browserKeys=%s mouseButtons=%s'):format(
        tostring(captureEnabled),
        captureWatcherCount,
        #(Config.BrowserKeys or {}),
        #(Config.MouseButtons or {})
    ))

    if captureEnabled then
        setNuiCapture(true, nextSession)
    else
        setNuiCapture(false, nextSession)
        previousKeys = {}
        debugPackets = 0
        debugWindowStart = 0
    end
end)

RegisterNetEvent('spec:updateKeys', function(data)
    if type(data) ~= 'table' then
        return
    end

    SendNUIMessage({
        action = 'updateKeys',
        keys = data.keys or {},
        target = {
            id = data.playerId,
            name = data.playerName
        },
        timestamp = data.timestamp
    })
end)

RegisterNetEvent('spec:notify', function(message)
    notify(message)
end)

RegisterNUICallback('inputDelta', function(data, cb)
    if type(cb) == 'function' then
        cb({ ok = true })
    end

    if not captureEnabled or type(data) ~= 'table' or data.session ~= captureSession or type(data.keys) ~= 'table' then
        return
    end

    local delta = {}
    local changed = false

    for key, pressed in pairs(data.keys) do
        if allowedInputKeys[key] and type(pressed) == 'boolean' and previousKeys[key] ~= pressed then
            previousKeys[key] = pressed
            delta[key] = pressed
            changed = true
        end
    end

    if changed then
        sendInputDelta(delta, data.source or 'nui')
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    restoreSpectator()
    setNuiCapture(false)
    captureEnabled = false
    captureWatcherCount = 0
    previousKeys = {}
end)
