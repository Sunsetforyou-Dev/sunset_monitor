local Spectators = {}
local InputTargetsByAdmin = {}
local InputWatchersByTarget = {}

local RETURN_BUCKET_STATE = '__spectateReturnBucket'
local playerExists

local function debugPrint(message)
    if Config.ServerDebug or Config.Debug then
        print(('[spec-monitor] %s'):format(message))
    end
end

local function getCommandName(key, defaultName)
    local commands = Config.Commands or {}
    local commandName = commands[key]

    if type(commandName) ~= 'string' or commandName == '' then
        return defaultName
    end

    return commandName
end

local function notify(player, message)
    if playerExists ~= nil and not playerExists(player) then
        return
    end

    TriggerClientEvent('spec:notify', player, message)
end

local function hasAdminPermission(player)
    local allowed = Config.AdminIdentifiers or {}

    if not next(allowed) then
        return false
    end

    local identifiers = GetPlayerIdentifiers(player)
    for _, identifier in ipairs(identifiers) do
        if allowed[identifier] == true then
            return true
        end

        for _, allowedIdentifier in ipairs(allowed) do
            if identifier == allowedIdentifier then
                return true
            end
        end
    end

    return false
end

playerExists = function(player)
    return player and GetPlayerName(tostring(player)) ~= nil
end

local function playerName(player)
    return GetPlayerName(tostring(player)) or ('Player ' .. player)
end

local function countTable(entries)
    local count = 0

    if not entries then
        return count
    end

    for _ in pairs(entries) do
        count = count + 1
    end

    return count
end

local function inputWatcherCount(target)
    return countTable(InputWatchersByTarget[target])
end

local function targetPayload(target)
    return {
        id = target,
        name = playerName(target)
    }
end

local function targetCoordsPayload(targetPed)
    local coords = GetEntityCoords(targetPed)

    return {
        x = coords.x,
        y = coords.y,
        z = coords.z
    }
end

local function setTargetCapture(target, enabled, count)
    if playerExists(target) then
        TriggerClientEvent('spec:setInputCapture', target, enabled, count or 0)
        debugPrint(('capture target=%s enabled=%s watchers=%s'):format(target, tostring(enabled), count or 0))
    else
        debugPrint(('capture skipped target=%s enabled=%s reason=target_missing'):format(tostring(target),
            tostring(enabled)))
    end
end

local function restoreSpectateBucket(admin)
    if not playerExists(admin) then
        return
    end

    local state = Player(admin).state
    local previousBucket = state[RETURN_BUCKET_STATE]

    if previousBucket ~= nil then
        SetPlayerRoutingBucket(tostring(admin), previousBucket)
        state[RETURN_BUCKET_STATE] = nil
        debugPrint(('restore bucket admin=%s bucket=%s'):format(admin, previousBucket))
    end
end

local function moveSpectatorToTargetBucket(admin, target)
    local targetBucket = GetPlayerRoutingBucket(tostring(target))
    local adminBucket = GetPlayerRoutingBucket(tostring(admin))

    if adminBucket == targetBucket then
        return
    end

    local state = Player(admin).state
    if state[RETURN_BUCKET_STATE] == nil then
        state[RETURN_BUCKET_STATE] = adminBucket
    end

    SetPlayerRoutingBucket(tostring(admin), targetBucket)
    debugPrint(('move bucket admin=%s from=%s to=%s target=%s'):format(admin, adminBucket, targetBucket, target))
end

local function validateAdminTarget(admin, target, usage)
    if not hasAdminPermission(admin) then
        notify(admin, 'You are not allowed to use this command.')
        return false
    end

    if not target then
        notify(admin, usage)
        return false
    end

    if admin == target then
        notify(admin, 'You cannot target yourself.')
        return false
    end

    if not playerExists(target) then
        notify(admin, 'Target player is not online.')
        return false
    end

    return true
end

local function stopSpectating(admin, reason, silent)
    local target = Spectators[admin]

    if not target then
        if not silent and playerExists(admin) then
            notify(admin, 'You are not spectating anyone.')
        end
        return
    end

    Spectators[admin] = nil
    restoreSpectateBucket(admin)

    if playerExists(admin) then
        local clientReason = reason
        if clientReason == nil then
            clientReason = silent and '' or 'Spectate stopped.'
        end

        TriggerClientEvent('spec:endSpectate', admin, clientReason)
    end
end

local function startSpectating(admin, target)
    if not validateAdminTarget(admin, target, 'Usage: /spec {playerId}') then
        return false
    end

    local targetPed = GetPlayerPed(target)
    if not targetPed or targetPed == 0 then
        notify(admin, 'Target ped is not available.')
        return false
    end

    stopSpectating(admin, nil, true)
    moveSpectatorToTargetBucket(admin, target)

    Spectators[admin] = target

    TriggerClientEvent('spec:beginSpectate', admin, {
        id = target,
        name = playerName(target),
        coords = targetCoordsPayload(targetPed)
    })

    return true
end

local function removeInputWatcher(admin, target)
    local watchers = InputWatchersByTarget[target]
    if not watchers then
        return
    end

    local before = countTable(watchers)
    watchers[admin] = nil
    local after = countTable(watchers)
    debugPrint(('remove input watcher admin=%s target=%s before=%s after=%s'):format(admin, target, before, after))

    if after <= 0 then
        InputWatchersByTarget[target] = nil
        setTargetCapture(target, false, 0)
    else
        setTargetCapture(target, true, after)
    end
end

local function stopInputCapture(admin, reason, silent)
    local target = InputTargetsByAdmin[admin]

    if not target then
        if not silent and playerExists(admin) then
            notify(admin, 'You are not watching input from anyone.')
        end
        return
    end

    InputTargetsByAdmin[admin] = nil
    removeInputWatcher(admin, target)

    if playerExists(admin) then
        local clientReason = reason
        if clientReason == nil then
            clientReason = silent and '' or 'Input capture stopped.'
        end

        TriggerClientEvent('spec:hideMonitor', admin, clientReason)
    end
end

local function startInputCapture(admin, target)
    if not validateAdminTarget(admin, target, 'Usage: /inputcap {playerId}') then
        return false
    end

    stopInputCapture(admin, nil, true)

    InputTargetsByAdmin[admin] = target
    InputWatchersByTarget[target] = InputWatchersByTarget[target] or {}

    local before = inputWatcherCount(target)
    InputWatchersByTarget[target][admin] = true
    local after = inputWatcherCount(target)

    if before <= 0 then
        setTargetCapture(target, true, after)
    else
        setTargetCapture(target, true, after)
        debugPrint(('capture target=%s already enabled watchers=%s'):format(target, after))
    end

    TriggerClientEvent('spec:showMonitor', admin, targetPayload(target))
    return true
end

local function stopAll(admin, reason, silent)
    stopSpectating(admin, '', true)
    stopInputCapture(admin, '', true)

    if not silent and playerExists(admin) then
        notify(admin, reason or 'Monitor stopped.')
    end
end

local function inGameOnly(source)
    if source == 0 then
        print('This command can only be used in game.')
        return false
    end

    return true
end

RegisterCommand(getCommandName('spectate', 'spec'), function(source, args)
    if not inGameOnly(source) then
        return
    end

    CreateThread(function()
        startSpectating(source, tonumber(args[1]))
    end)
end, false)

RegisterCommand(getCommandName('inputCapture', 'inputcap'), function(source, args)
    if not inGameOnly(source) then
        return
    end

    CreateThread(function()
        startInputCapture(source, tonumber(args[1]))
    end)
end, false)

RegisterCommand(getCommandName('spectateMonitor', 'specmon'), function(source, args)
    if not inGameOnly(source) then
        return
    end

    CreateThread(function()
        local target = tonumber(args[1])
        if not validateAdminTarget(source, target, 'Usage: /specmon {playerId}') then
            return
        end

        if startSpectating(source, target) then
            startInputCapture(source, target)
        end
    end)
end, false)

RegisterCommand(getCommandName('spectateOff', 'specoff'), function(source)
    if not inGameOnly(source) then
        return
    end

    CreateThread(function()
        stopSpectating(source, 'Spectate stopped.')
    end)
end, false)

RegisterCommand(getCommandName('inputCaptureOff', 'inputcapoff'), function(source)
    if not inGameOnly(source) then
        return
    end

    CreateThread(function()
        stopInputCapture(source, 'Input capture stopped.')
    end)
end, false)

RegisterCommand(getCommandName('monitorOff', 'monitoroff'), function(source)
    if not inGameOnly(source) then
        return
    end

    CreateThread(function()
        stopAll(source, 'Monitor stopped.')
    end)
end, false)

RegisterNetEvent('spec:inputUpdate', function(keys, timestamp)
    local target = source
    local watchers = InputWatchersByTarget[target]

    if type(keys) ~= 'table' then
        return
    end

    if not watchers or inputWatcherCount(target) <= 0 then
        debugPrint(('drop input target=%s reason=no_watchers'):format(target))
        return
    end

    local payload = {
        playerId = target,
        -- playerName = playerName(target),
        keys = keys,
        timestamp = timestamp
    }

    for admin in pairs(watchers) do
        if InputTargetsByAdmin[admin] == target and playerExists(admin) then
            TriggerClientEvent('spec:updateKeys', admin, payload)
        end
    end
end)

RegisterNetEvent('spec:spectateFailed', function()
    local admin = source

    if not Spectators[admin] then
        return
    end

    Spectators[admin] = nil
    restoreSpectateBucket(admin)
    debugPrint(('spectate failed admin=%s state=cleared'):format(admin))
end)

RegisterNetEvent('sunset_monitor:spectate:start', function(target)
    local admin = source

    if not inGameOnly(admin) then
        return
    end

    CreateThread(function()
        startSpectating(admin, target)
    end)
end)

RegisterNetEvent('sunset_monitor:spectate:end', function()
    local admin = source

    if not inGameOnly(admin) then
        return
    end

    CreateThread(function()
        stopAll(source, 'Monitor stopped.')
    end)
end)

AddEventHandler('playerDropped', function()
    local dropped = source

    stopSpectating(dropped, nil, true)
    stopInputCapture(dropped, nil, true)

    local spectatingAdmins = {}
    for admin, target in pairs(Spectators) do
        if target == dropped then
            spectatingAdmins[#spectatingAdmins + 1] = admin
        end
    end

    for _, admin in ipairs(spectatingAdmins) do
        Spectators[admin] = nil
        restoreSpectateBucket(admin)

        if playerExists(admin) then
            TriggerClientEvent('spec:endSpectate', admin, 'Target disconnected.')
        end
    end

    local inputWatchers = InputWatchersByTarget[dropped]
    if inputWatchers then
        InputWatchersByTarget[dropped] = nil

        for admin in pairs(inputWatchers) do
            if InputTargetsByAdmin[admin] == dropped then
                InputTargetsByAdmin[admin] = nil

                if playerExists(admin) then
                    TriggerClientEvent('spec:hideMonitor', admin, 'Target disconnected.')
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    for admin in pairs(Spectators) do
        restoreSpectateBucket(admin)

        if playerExists(admin) then
            TriggerClientEvent('spec:endSpectate', admin, 'Resource stopped.')
        end
    end

    for admin in pairs(InputTargetsByAdmin) do
        if playerExists(admin) then
            TriggerClientEvent('spec:hideMonitor', admin, 'Resource stopped.')
        end
    end

    for target in pairs(InputWatchersByTarget) do
        setTargetCapture(target, false, 0)
    end

    Spectators = {}
    InputTargetsByAdmin = {}
    InputWatchersByTarget = {}
end)
