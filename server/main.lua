local Spectators = {}
local WatchingAdmins = {}

local function debugPrint(message)
    if Config.Debug then
        print(('[spec-monitor] %s'):format(message))
    end
end

local function notify(player, message)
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

local function playerExists(player)
    return player and GetPlayerName(tostring(player)) ~= nil
end

local function playerName(player)
    return GetPlayerName(tostring(player)) or ('Player ' .. player)
end

local function watcherTableCount(target)
    local watchers = WatchingAdmins[target]
    local count = 0

    if not watchers then
        return count
    end

    for _ in pairs(watchers) do
        count = count + 1
    end

    return count
end

local function watcherCount(target)
    local watchers = WatchingAdmins[target]
    local count = 0

    if not watchers then
        return count
    end

    for admin in pairs(watchers) do
        if Spectators[admin] == target then
            count = count + 1
        end
    end

    return count
end

local function setTargetCapture(target, enabled, count)
    if playerExists(target) then
        TriggerClientEvent('spec:setInputCapture', target, enabled, count or 0)
        debugPrint(('capture target=%s enabled=%s watchers=%s'):format(target, tostring(enabled), count or 0))
    else
        debugPrint(('capture skipped target=%s enabled=%s reason=target_missing'):format(tostring(target), tostring(enabled)))
    end
end

local function removeWatcher(admin, target)
    if not target then
        debugPrint(('remove watcher skipped admin=%s reason=no_target'):format(tostring(admin)))
        return
    end

    local watchers = WatchingAdmins[target]
    if not watchers then
        debugPrint(('remove watcher skipped admin=%s target=%s reason=no_watchers'):format(admin, target))
        return
    end

    local before = watcherTableCount(target)
    watchers[admin] = nil
    local after = watcherTableCount(target)
    debugPrint(('remove watcher admin=%s target=%s before=%s after=%s'):format(admin, target, before, after))

    if after <= 0 then
        WatchingAdmins[target] = nil
        setTargetCapture(target, false, 0)
    end
end

local function stopSpectating(admin, reason, silent)
    local target = Spectators[admin]
    if not target then
        if not silent then
            notify(admin, 'You are not spectating anyone.')
        end
        return
    end

    removeWatcher(admin, target)
    Spectators[admin] = nil

    if playerExists(admin) then
        TriggerClientEvent('spec:endSpectate', admin, reason or 'Spectate stopped.')
    end
end

local function startSpectating(admin, target)
    if not hasAdminPermission(admin) then
        notify(admin, 'You are not allowed to use this command.')
        return
    end

    if not target then
        notify(admin, 'Usage: /spec {playerId}')
        return
    end

    if admin == target then
        notify(admin, 'You cannot spectate yourself.')
        return
    end

    if not playerExists(target) then
        notify(admin, 'Target player is not online.')
        return
    end

    stopSpectating(admin, nil, true)

    Spectators[admin] = target
    WatchingAdmins[target] = WatchingAdmins[target] or {}
    local before = watcherCount(target)
    WatchingAdmins[target][admin] = true
    local after = watcherCount(target)

    if before <= 0 and after > 0 then
        setTargetCapture(target, true, after)
    elseif after > 0 then
        debugPrint(('capture target=%s already enabled watchers=%s'):format(target, after))
    end

    TriggerClientEvent('spec:beginSpectate', admin, {
        id = target,
        name = playerName(target)
    })
end

RegisterCommand('spec', function(source, args)
    if source == 0 then
        print('This command can only be used in game.')
        return
    end

    CreateThread(function()
        startSpectating(source, tonumber(args[1]))
    end)
end, false)

RegisterCommand('specoff', function(source)
    if source == 0 then
        print('This command can only be used in game.')
        return
    end

    CreateThread(function()
        stopSpectating(source, 'Spectate stopped.')
    end)
end, false)

RegisterNetEvent('spec:inputUpdate', function(keys, timestamp)
    local target = source
    local watchers = WatchingAdmins[target]

    if type(keys) ~= 'table' then
        return
    end

    if not watchers or watcherCount(target) <= 0 then
        debugPrint(('drop input target=%s reason=no_watchers'):format(target))
        return
    end

    local payload = {
        playerId = target,
        playerName = playerName(target),
        keys = keys,
        timestamp = timestamp
    }

    for admin in pairs(watchers) do
        if Spectators[admin] == target and playerExists(admin) then
            TriggerClientEvent('spec:updateKeys', admin, payload)
        end
    end
end)

AddEventHandler('playerDropped', function()
    local dropped = source

    if Spectators[dropped] then
        stopSpectating(dropped, nil, true)
    end

    local watchers = WatchingAdmins[dropped]
    if watchers then
        local admins = {}
        for admin in pairs(watchers) do
            admins[#admins + 1] = admin
        end

        WatchingAdmins[dropped] = nil

        for _, admin in ipairs(admins) do
            if Spectators[admin] == dropped then
                Spectators[admin] = nil
                if playerExists(admin) then
                    TriggerClientEvent('spec:endSpectate', admin, 'Target disconnected.')
                    notify(admin, 'Target disconnected.')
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
        if playerExists(admin) then
            TriggerClientEvent('spec:endSpectate', admin, 'Resource stopped.')
        end
    end

    for target in pairs(WatchingAdmins) do
        setTargetCapture(target, false, 0)
    end

    Spectators = {}
    WatchingAdmins = {}
end)
