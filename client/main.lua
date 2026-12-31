local isOpen = false
local lastData = nil

local function notify(message, kind)
    lib.notify({ title = 'Aimeri Info', description = message, type = kind or 'inform' })
end

local function round(value, places)
    local mult = 10 ^ (places or 0)
    return math.floor((value * mult) + 0.5) / mult
end

local function vectorData(coords)
    return { x = round(coords.x, 3), y = round(coords.y, 3), z = round(coords.z, 3) }
end

local function collectClientInfo()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local street = GetStreetNameFromHashKey(streetHash)
    local crossing = crossingHash ~= 0 and GetStreetNameFromHashKey(crossingHash) or nil
    local zone = GetNameOfZone(coords.x, coords.y, coords.z)
    local vehicleInfo
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle ~= 0 then
        local model = GetEntityModel(vehicle)
        local display = GetDisplayNameFromVehicleModel(model)
        local make = GetMakeNameFromVehicleModel(model)
        vehicleInfo = {
            inVehicle = true, model = display, make = make,
            label = GetLabelText(display), hash = model,
            plate = GetVehicleNumberPlateText(vehicle), class = GetVehicleClass(vehicle),
            seat = (function() for seat = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do if GetPedInVehicleSeat(vehicle, seat) == ped then return seat end end end)(),
            engineHealth = round(GetVehicleEngineHealth(vehicle), 1),
            bodyHealth = round(GetVehicleBodyHealth(vehicle), 1),
            tankHealth = round(GetVehiclePetrolTankHealth(vehicle), 1),
            fuel = GetVehicleFuelLevel(vehicle), dirt = round(GetVehicleDirtLevel(vehicle), 1),
            speed = round(GetEntitySpeed(vehicle) * 3.6, 1),
            rpm = round(GetVehicleCurrentRpm(vehicle), 2), gear = GetVehicleCurrentGear(vehicle),
            locked = GetVehicleDoorLockStatus(vehicle)
        }
    else
        vehicleInfo = { inVehicle = false }
    end

    local weapon = GetSelectedPedWeapon(ped)
    local weaponName = weapon ~= `WEAPON_UNARMED` and tostring(weapon) or 'Unarmed'
    local _, currentAmmo = GetAmmoInClip(ped, weapon)
    local streetText = street ~= '' and street or nil
    if crossing and crossing ~= '' then streetText = (streetText or '') .. ' / ' .. crossing end

    return {
        live = {
            health = GetEntityHealth(ped), maxHealth = GetEntityMaxHealth(ped),
            armor = GetPedArmour(ped), stamina = round(GetPlayerSprintStaminaRemaining(PlayerId()), 1),
            underwater = IsPedSwimmingUnderWater(ped), swimming = IsPedSwimming(ped),
            inCombat = IsPedInMeleeCombat(ped) or IsPedShooting(ped),
            wantedLevel = GetPlayerWantedLevel(PlayerId()),
            dead = IsEntityDead(ped), ragdoll = IsPedRagdoll(ped),
            pedModel = GetEntityModel(ped), weapon = weaponName,
            ammoInClip = currentAmmo, coords = vectorData(coords),
            heading = round(GetEntityHeading(ped), 1), street = streetText,
            zone = zone, zoneLabel = GetLabelText(zone),
            interior = GetInteriorFromEntity(ped), dimension = GetPlayerServerId(PlayerId()),
            vehicle = vehicleInfo
        },
        client = {
            resource = GetCurrentResourceName(), gameBuild = GetGameBuildNumber(),
            playerId = PlayerId(), serverId = GetPlayerServerId(PlayerId()),
            pauseMenu = IsPauseMenuActive(), voice = NetworkIsPlayerTalking(PlayerId())
        }
    }
end

local function closeUI()
    if not isOpen then return end
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function openUI()
    if isOpen then return end
    if not exports.aimeri_bridge:IsLoggedIn() then
        notify('Your character data is not ready yet.', 'error')
        return
    end

    local character = lib.callback.await('aimeri_info:server:getInfo', false)
    if not character then
        notify('Unable to retrieve character information from aimeri_bridge.', 'error')
        return
    end

    lastData = character
    local clientData = collectClientInfo()
    character.live = clientData.live
    character.client = clientData.client
    isOpen = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({ action = 'open', data = character })
end

RegisterCommand(Config.Command, openUI, false)
TriggerEvent('chat:addSuggestion', '/' .. Config.Command, Config.CommandDescription)

if Config.RefreshCommand and Config.RefreshCommand ~= '' then
    RegisterCommand(Config.RefreshCommand, function()
        if not isOpen then return openUI() end
        local character = lib.callback.await('aimeri_info:server:getInfo', false)
        if character then
            local live = collectClientInfo()
            character.live, character.client = live.live, live.client
            lastData = character
            SendNUIMessage({ action = 'update', data = character })
            notify('Character information refreshed.', 'success')
        else
            notify('Unable to refresh character information.', 'error')
        end
    end, false)
end

RegisterNUICallback('close', function(_, cb)
    closeUI()
    cb({ ok = true })
end)

RegisterNUICallback('refresh', function(_, cb)
    local character = lib.callback.await('aimeri_info:server:getInfo', false)
    if character then
        local live = collectClientInfo()
        character.live, character.client = live.live, live.client
        lastData = character
        SendNUIMessage({ action = 'update', data = character })
        cb({ ok = true })
    else cb({ ok = false }) end
end)

RegisterNUICallback('copy', function(data, cb)
    if type(data.value) == 'string' then lib.setClipboard(data.value); cb({ ok = true }) else cb({ ok = false }) end
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', closeUI)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() lastData = nil end)
AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then SetNuiFocus(false, false) end
end)
