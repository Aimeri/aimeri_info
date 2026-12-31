local function debugPrint(message)
    if Config.Debug then print(('[aimeri_info] %s'):format(message)) end
end

local function safeValue(value, depth, budget)
    local kind = type(value)
    if kind == 'nil' then return nil end
    if kind == 'string' or kind == 'boolean' then return value end
    if kind == 'number' then
        if value ~= value or value == math.huge or value == -math.huge then return tostring(value) end
        return value
    end
    if kind ~= 'table' then return tostring(value) end
    if depth >= Config.MaxRawDepth or budget.count >= Config.MaxRawEntries then return '[truncated]' end
    local result = {}
    for key, item in pairs(value) do
        budget.count = budget.count + 1
        if budget.count > Config.MaxRawEntries then result['...'] = '[entry limit reached]'; break end
        local safeKey = tostring(key)
        local safe = safeValue(item, depth + 1, budget)
        if safe ~= nil then result[safeKey] = safe end
    end
    return result
end

local function getCharacterInfo(src)
    local player = exports.aimeri_bridge:GetPlayer(src)
    local data = player and player.PlayerData or exports.aimeri_bridge:GetPlayerData(src)
    if not data then return nil end

    local char = data.charinfo or {}
    local job = data.job or {}
    local gang = data.gang or {}
    local money = data.money or {}
    local metadata = data.metadata or {}
    local name = (('%s %s'):format(char.firstname or '', char.lastname or '')):gsub('^%s*(.-)%s*$', '%1')

    local accounts = {}
    for account, amount in pairs(money) do accounts[tostring(account)] = amount end
    for _, account in ipairs({ 'cash', 'bank', 'crypto' }) do
        if accounts[account] == nil then
            local ok, amount = pcall(function() return exports.aimeri_bridge:GetMoney(data.citizenid or src, account) end)
            if ok and amount ~= nil then accounts[account] = amount end
        end
    end

    local rawMetadata = Config.ShowRawMetadata and safeValue(metadata, 0, { count = 0 }) or nil
    local rawPlayerData = Config.ShowRawPlayerData and safeValue(data, 0, { count = 0 }) or nil

    return {
        identity = {
            name = name ~= '' and name or GetPlayerName(src),
            firstName = char.firstname, lastName = char.lastname,
            citizenId = data.citizenid, cid = data.cid,
            birthdate = char.birthdate, gender = char.gender,
            nationality = char.nationality, phone = char.phone,
            account = data.account, license = data.license
        },
        employment = {
            job = job.name, jobLabel = job.label, jobType = job.type,
            grade = job.grade, gradeName = type(job.grade) == 'table' and (job.grade.name or job.grade.label) or nil,
            onDuty = job.onduty, isBoss = job.isboss,
            gang = gang.name, gangLabel = gang.label, gangGrade = gang.grade,
            gangIsBoss = gang.isboss
        },
        finances = accounts,
        metadata = {
            hunger = metadata.hunger, thirst = metadata.thirst, stress = metadata.stress,
            isDead = metadata.isdead, inLastStand = metadata.inlaststand,
            armor = metadata.armor, jail = metadata.jail, jailed = metadata.ishandcuffed,
            tracker = metadata.tracker, callsign = metadata.callsign,
            fingerprint = metadata.fingerprint, bloodtype = metadata.bloodtype,
            walletid = metadata.walletid, licences = metadata.licences or metadata.licenses,
            phone = metadata.phone, inside = metadata.inside, apartment = metadata.apartment,
            status = metadata.status
        },
        permissions = {
            permission = data.permission, group = data.group,
            optin = data.optin, isLoggedIn = data.isLoggedIn
        },
        rawMetadata = rawMetadata,
        rawPlayerData = rawPlayerData,
        session = {
            serverId = src, playerName = GetPlayerName(src), ping = GetPlayerPing(src),
            endpoint = GetPlayerEndpoint(src)
        },
        collectedAt = os.date('!%Y-%m-%dT%H:%M:%SZ')
    }
end

lib.callback.register('aimeri_info:server:getInfo', function(source)
    if source <= 0 then return nil end
    local result = getCharacterInfo(source)
    if not result then debugPrint(('No bridge player data for source %s'):format(source)) end
    return result
end)

print('^2[aimeri_info]^7 Server module loaded. Framework data is provided by aimeri_bridge.')
