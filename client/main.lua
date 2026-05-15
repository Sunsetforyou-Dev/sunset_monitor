local spectatorReturnCoords = nil
local isSpectateEnabled = false
local isInTransitionState = false
local storedTargetPed = nil
local storedTargetPlayerId = nil
local storedTargetServerId = nil

local monitorVisible = false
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

local function buildNuiKeyMap()
    return {
        keys = Config.BrowserKeys or {},
        mouse = Config.MouseButtons or {}
    }
end

local function resetNui()
    SendNUIMessage({ action = 'reset' })
end

local function showMonitor(target)
    monitorVisible = true
    SendNUIMessage({
        action = 'show',
        target = {
            id = target and target.id,
            name = target and target.name
        }
    })
end

local function hideMonitor()
    monitorVisible = false
    SendNUIMessage({ action = 'hide' })
    resetNui()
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

local function calculateSpectatorCoords(coords)
    return vector3(coords.x, coords.y, coords.z - 15.0)
end

local function prepareSpectatorPed(enabled)
    local ped = PlayerPedId()

    FreezeEntityPosition(ped, enabled)
    SetEntityVisible(ped, not enabled, false)
    SetEntityInvincible(ped, enabled)
    SetEntityCollision(ped, not enabled, not enabled)

    if enabled then
        TaskLeaveAnyVehicle(ped, 0, 16)
    end
end

local function collisionTpCoordTransition(coords)
    if not IsScreenFadedOut() then
        DoScreenFadeOut(500)
    end

    while not IsScreenFadedOut() do
        Wait(5)
    end

    local ped = PlayerPedId()
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, true)

    local attempts = 0
    while not HasCollisionLoadedAroundEntity(ped) do
        Wait(5)
        attempts = attempts + 1

        if attempts > 1000 then
            error('Collision loading timed out')
        end
    end
end

local function fadeIn()
    DoScreenFadeIn(500)
    while IsScreenFadingIn() do
        Wait(5)
    end
end

local function resetSpectateCache()
    storedTargetPed = nil
    storedTargetPlayerId = nil
    storedTargetServerId = nil
    spectatorReturnCoords = nil
end

local function stopSpectating()
    if not isSpectateEnabled and not isInTransitionState then
        return
    end

    local returnCoords = spectatorReturnCoords
    isSpectateEnabled = false
    isInTransitionState = true

    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do
        Wait(5)
    end

    NetworkSetInSpectatorMode(false, PlayerPedId())
    SetMinimapInSpectatorMode(false, PlayerPedId())

    if returnCoords then
        pcall(collisionTpCoordTransition, returnCoords)
    end

    prepareSpectatorPed(false)
    resetSpectateCache()

    fadeIn()
    isInTransitionState = false
end

local function createSpectatorTeleportThread()
    CreateThread(function()
        local initialTargetServerId = storedTargetServerId

        while isSpectateEnabled and storedTargetServerId == initialTargetServerId do
            if not DoesEntityExist(storedTargetPed) then
                local newPed = GetPlayerPed(storedTargetPlayerId)
                if newPed and newPed > 0 then
                    storedTargetPed = newPed
                else
                    TriggerServerEvent('spec:spectateFailed')
                    stopSpectating()
                    break
                end
            end

            local coords = calculateSpectatorCoords(GetEntityCoords(storedTargetPed))
            SetEntityCoords(PlayerPedId(), coords.x, coords.y, coords.z, false, false, false, false)

            Wait(500)
        end
    end)
end

local function createInstructionalThreads()
    CreateThread(function()
        local scaleform = RequestScaleformMovie("instructional_buttons")
        while not HasScaleformMovieLoaded(scaleform) do
            Wait(10)
        end
        BeginScaleformMovieMethod(scaleform, "CLEAR_ALL")
        EndScaleformMovieMethod()

        BeginScaleformMovieMethod(scaleform, "SET_CLEAR_SPACE")
        ScaleformMovieMethodAddParamInt(200)
        EndScaleformMovieMethod()

        local btn = GetControlInstructionalButton(0, 194, true)

        BeginScaleformMovieMethod(scaleform, "SET_DATA_SLOT")
        ScaleformMovieMethodAddParamInt(0)
        ScaleformMovieMethodAddParamPlayerNameString(btn)
        BeginTextCommandScaleformString("STRING")
        AddTextComponentSubstringKeyboardDisplay('Exit Spectate')
        EndTextCommandScaleformString()
        EndScaleformMovieMethod()

        BeginScaleformMovieMethod(scaleform, "DRAW_INSTRUCTIONAL_BUTTONS")
        EndScaleformMovieMethod()

        BeginScaleformMovieMethod(scaleform, "SET_BACKGROUND_COLOUR")
        ScaleformMovieMethodAddParamInt(0)
        ScaleformMovieMethodAddParamInt(0)
        ScaleformMovieMethodAddParamInt(0)
        ScaleformMovieMethodAddParamInt(80)
        EndScaleformMovieMethod()

        while isSpectateEnabled do
            DrawScaleformMovieFullscreen(scaleform, 255, 255, 255, 255, 0)
            Wait(0)
        end

        SetScaleformMovieAsNoLongerNeeded(scaleform)
    end)

    CreateThread(function()
        while isSpectateEnabled do
            if not IsPauseMenuActive() then
                if IsControlJustPressed(0, 194) then
                    TriggerServerEvent('sunset_monitor:spectate:end')
                    Wait(1000)
                end
            end
            Wait(5)
        end
    end)
end

local function resolveTarget(targetServerId)
    local attempts = 0
    local resolvedPlayerId = -1
    local resolvedPed = 0

    while (resolvedPlayerId == -1 or resolvedPed <= 0) and attempts < 300 do
        attempts = attempts + 1
        resolvedPlayerId = GetPlayerFromServerId(targetServerId)

        if resolvedPlayerId ~= -1 then
            resolvedPed = GetPlayerPed(resolvedPlayerId)
        end

        Wait(50)
    end

    if resolvedPlayerId == -1 or resolvedPed <= 0 then
        return nil, nil
    end

    return resolvedPlayerId, resolvedPed
end

RegisterNetEvent('spec:beginSpectate', function(target)
    if type(target) ~= 'table' or not target.id or type(target.coords) ~= 'table' then
        notify('Invalid spectate target.')
        return
    end

    if target.id == GetPlayerServerId(PlayerId()) then
        return
    end

    if isInTransitionState then
        stopSpectating()
    elseif isSpectateEnabled then
        stopSpectating()
    end

    isInTransitionState = true
    storedTargetPed = nil
    storedTargetPlayerId = nil
    storedTargetServerId = nil

    if not spectatorReturnCoords then
        spectatorReturnCoords = GetEntityCoords(PlayerPedId())
    end

    prepareSpectatorPed(true)

    local coordsUnderTarget = calculateSpectatorCoords(target.coords)
    if not pcall(collisionTpCoordTransition, coordsUnderTarget) then
        prepareSpectatorPed(false)
        resetSpectateCache()
        fadeIn()
        isInTransitionState = false
        TriggerServerEvent('spec:spectateFailed')
        notify('Unable to load target area.')
        return
    end

    local resolvedPlayerId, resolvedPed = resolveTarget(target.id)
    if not resolvedPlayerId or not resolvedPed then
        if spectatorReturnCoords then
            pcall(collisionTpCoordTransition, spectatorReturnCoords)
        end

        prepareSpectatorPed(false)
        resetSpectateCache()
        fadeIn()
        isInTransitionState = false
        TriggerServerEvent('spec:spectateFailed')
        notify('Target is not streamed in.')
        return
    end

    storedTargetPed = resolvedPed
    storedTargetPlayerId = resolvedPlayerId
    storedTargetServerId = target.id

    NetworkSetInSpectatorMode(true, resolvedPed)
    SetMinimapInSpectatorMode(true, resolvedPed)

    isSpectateEnabled = true
    isInTransitionState = false
    createSpectatorTeleportThread()
    createInstructionalThreads()
    fadeIn()
end)

RegisterNetEvent('spec:endSpectate', function(reason)
    stopSpectating()

    if reason and reason ~= '' then
        notify(reason)
    end
end)

RegisterNetEvent('spec:showMonitor', function(target)
    if type(target) ~= 'table' then
        return
    end

    showMonitor(target)
end)

RegisterNetEvent('spec:hideMonitor', function(reason)
    hideMonitor()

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

    local targetServerId = data.playerId
    local targetPlayerIdFromServerId = GetPlayerFromServerId(targetServerId)
    local targetPlayerName = GetPlayerName(targetPlayerIdFromServerId)

    if not monitorVisible then
        showMonitor({
            id = data.playerId,
            -- name = data.playerName
            name = targetPlayerName
        })
    end

    SendNUIMessage({
        action = 'updateKeys',
        keys = data.keys or {},
        target = {
            id = data.playerId,
            -- name = data.playerName
            name = targetPlayerName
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

    stopSpectating()
    hideMonitor()
    setNuiCapture(false)
    captureEnabled = false
    captureWatcherCount = 0
    previousKeys = {}
end)
