local deathThreshold = 30
local painThreshold  = 25
local rareChance     = 24 
local soundLevel     = 500

local addonName = "soundboxgmod"
local workshop = "RSoundbox"
local isLocal = file.IsDir("addons/" .. addonName, "MOD")
    or file.Exists("addons/" .. addonName .. ".gma", "MOD")

local mainDirectory = isLocal and "GAME" or workshop --whopeeeeee
print(isLocal and "RSoundBox: Local (Test Build)" or "RSoundBox: Workshop")

local function getFingerprint(rootPath, searchPath)
    local parts = {}
    local function scan(folder)
        local files, folders = file.Find(rootPath .. folder .. "/*", searchPath)

        for _, fileName in ipairs(files or {}) do
            local filePath = rootPath .. folder .. "/" .. fileName
            local detail = folder == "lua" or string.StartsWith(folder, "lua/")
            local value = detail and util.CRC(file.Read(filePath, searchPath) or "") or file.Size(filePath, searchPath)
            table.insert(parts, folder .. "/" .. fileName .. ":" .. value)
        end

        for _, folderName in ipairs(folders or {}) do
            scan(folder .. "/" .. folderName)
        end
    end
    scan("lua")
    scan("sound")
    return util.CRC(table.concat(parts, "|"))
end

local hasFolder = file.IsDir("addons/" .. addonName, "MOD")
local rootPath = hasFolder and "addons/" .. addonName .. "/" or ""
local searchPath = hasFolder and "MOD" or workshop

local fingerprint = getFingerprint(rootPath, searchPath)
local versionData = util.JSONToTable(file.Read("rsoundbox_version.txt", "DATA") or "") or {}

local baseVersion = "1.0"
if versionData.baseVersion ~= baseVersion then
    versionData.baseVersion = baseVersion
    versionData.build = 0
end

if versionData.fingerprint ~= fingerprint then
    versionData.fingerprint = fingerprint
    if isLocal then
        versionData.build = (versionData.build or 0) + 1
    end
    file.Write("rsoundbox_version.txt", util.TableToJSON(versionData))
end

local addonVersion = isLocal and (baseVersion .. "-dev" .. versionData.build) or baseVersion
local sourceLabel = isLocal and "local" or "workshop"
local loadMessage = "RSoundBox v" .. addonVersion .. " Loaded! (" .. sourceLabel .. ")"
print(loadMessage)

local workshopId = ""
local previousTime = versionData.updateTime

local function checkForUpdate(ply)
    if isLocal or workshopId == "" then return end
    http.Post("https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/", {
        itemcount = "1",
        ["publishedfileids[0]"] = workshopId
    }, function(body)
        local data = util.JSONToTable(body)
        local details = data and data.response and data.response.publishedfiledetails
        local updateTime = details and details[1] and details[1].time_updated

        if not updateTime then return end
        if previousTime and updateTime > previousTime and IsValid(ply) then
           loadMessage= loadMessage.." (OUTDATED)" -- poops
        end

        versionData.updateTime = updateTime
        file.Write("rsoundbox_version.txt", util.TableToJSON(versionData))
    end)
end

hook.Add("PlayerInitialSpawn", "rSoundBoxVersion", function(ply)
    timer.Simple(5, function()
        if IsValid(ply) then
            ply:ChatPrint(loadMessage)
            checkForUpdate(ply)
        end
    end)
end)

local timescale = GetConVar("host_timescale")
local loadedFolders = {}

local function loadSounds(folder, searchPath)
    loadedFolders[#loadedFolders + 1] = string.lower(folder) .. "/"
    local files, directories = file.Find("sound/" .. folder .. "/*", searchPath or mainDirectory)
    local wavFiles = {}
    for _, name in ipairs(files or {}) do
        if string.EndsWith(string.lower(name), ".wav") then
            wavFiles[#wavFiles + 1] = name
        end
    end
    local set = { folder = folder, files = wavFiles }
    for _, directory in ipairs(directories or {}) do
        set[directory] = loadSounds(folder .. "/" .. directory, searchPath)
    end
    return set
end
local function isCustomSound(name)
    for _, prefix in ipairs(loadedFolders) do
        if string.StartWith(name, prefix) then return true end
    end
    return false
end

local livePatches = {}
local maxTrackedSounds = 8
local function trackSound(ent, snd)
    ent.ActiveSounds = ent.ActiveSounds or {}
    ent.ActiveSounds[#ent.ActiveSounds + 1] = snd
    if #ent.ActiveSounds > maxTrackedSounds then
        table.remove(ent.ActiveSounds, 1)
    end
end

local function stopTrackedSounds(ent)
    for _, entry in ipairs(livePatches) do
        if entry.ent == ent and entry.isTracked then
            entry.patch:Stop()
            entry.remaining = 0
        end
    end
    if not ent.ActiveSounds then return end
    for _, snd in ipairs(ent.ActiveSounds) do
        ent:StopSound(snd)
    end
    ent.ActiveSounds = nil
end

local voicesEnabled = CreateConVar("rsoundbox_voices_enabled", "1", FCVAR_ARCHIVE)
local npcintEnabled = CreateConVar("rsoundbox_npc_interactions", "1", FCVAR_ARCHIVE)
local soundsEnabled = CreateConVar("rsoundbox_sounds_enabled", "1", FCVAR_ARCHIVE)
local overrideVanilla = CreateConVar("rsoundbox_override_vanilla", "1", FCVAR_ARCHIVE + FCVAR_NOTIFY)
local overrideRules = {
    { patterns = { "pl_fallpain", "player/damage" }, set = loadSounds("replace/fall") },
    { patterns = { "physics/flesh/" }, set = loadSounds("replace/flesh") },
    { patterns = { "physics/body/" }, set = loadSounds("replace/body") },
    { patterns = { "player/footsteps/" }, set = loadSounds("replace/footsteps") },
}
for _, rule in ipairs(overrideRules) do
    rule.lookup = {}
    for _, fileName in ipairs(rule.set.files) do
        rule.lookup[string.lower(fileName)] = fileName
    end
end

local sounds = {
    headshot = loadSounds("player/headshot"),

    falling = loadSounds("falling/screams"),
    falling_short = loadSounds("falling/screams_short"),

    critical = loadSounds("death/critical"),
    minimal  = loadSounds("death/minimal"),
    suicide  = loadSounds("death/suicide"),
    rare     = loadSounds("raredeath"),
    byType = {
        blast   = loadSounds("player/death/blast"),
        bullet  = loadSounds("player/death/bullet"),
        vehicle = loadSounds("player/death/vehicle"),
        crush = loadSounds("player/death/crush"),
        fall = loadSounds("player/death/fall"),
        generic = loadSounds("player/death/generic"),
        melee = loadSounds("player/death/melee"),
    },

    painMinor = loadSounds("pain/minor"),
    painMajor = loadSounds("pain/major"),
    byTypePain = {
        bullet = loadSounds("player/pain/bullet"),
        generic = loadSounds("player/pain/generic"),
    },

    -- npc voice lines down here --
}

local humanClasses = {
    npc_citizen = true,
    npc_combine_s = true,
    npc_metropolice = true,
    npc_barney = true,
    npc_alyx = true,
    npc_eli = true,
    npc_kleiner = true,
    npc_mossman = true,
    npc_breen = true,
    npc_monk = true,
    npc_gman = true,
}
local humanModelPatterns = { "/humans/", "police", "combine_soldier", "combine_super_soldier" }
local function isHuman(ent)
    if not IsValid(ent) then return false end
    if ent:IsPlayer() then return true end
    if not ent:IsNPC() then return false end
    if humanClasses[ent:GetClass()] then return true end
    local model = string.lower(ent:GetModel() or "")
    for _, pattern in ipairs(humanModelPatterns) do
        if string.find(model, pattern, 1, true) then return true end
    end
    return false
end

local resolvedDamageTypes = {
    { flag = DMG_BLAST,   name = "blast"   },
    { flag = DMG_BULLET,  name = "bullet"  },
    { flag = DMG_VEHICLE, name = "vehicle" },
    { flag = DMG_CRUSH, name = "crush" },
    { flag = DMG_FALL, name = "fall" },
    { flag = DMG_GENERIC, name = "generic" },
}
local function resolveDamageType(mask)
    mask = mask or 0
    for _, entry in ipairs(resolvedDamageTypes) do
        if bit.band(mask, entry.flag) ~= 0 then
            return entry.name
        end
    end
    return "generic" -- quick fallback
end

local melees = {
    weapon_crowbar = true,
    weapon_stunstick = true,
    weapon_fists = true,
}
local meleeflags = bit.bor(DMG_CLUB, DMG_SLASH)
function checkMeleeContact(ent,mask)
    if not IsValid(ent) then return false end
    if melees[ent.LastWeaponClass] then return true end
    return bit.band(mask or 0, meleeflags) ~= 0
end

local damageMemory = 3
local function hasRecentDamage(ent)
    return ent.LastDmgType ~= nil
        and ent.LastDmgTime ~= nil
        and CurTime() - ent.LastDmgTime <= damageMemory
end

local pitchVariance = 10  -- range of the base pitch
local function getPitch(lowOnly)
    local offset = lowOnly and math.random(-pitchVariance, 0) or math.random(-pitchVariance, pitchVariance)
    return 100 + offset
end
local function scalePitch(basePitch)
    return math.Clamp(basePitch * timescale:GetFloat(), 1, 255)
end

local function pickUnique(set)
    local count = #set.files
    if count == 1 then return set.files[1] end
    local index = math.random(count - 1)
    if set.lastIndex and index >= set.lastIndex then
        index = index + 1
    end
    set.lastIndex = index
    return set.files[index]
end

local liveMinDuration = 1.2
local lastTimescale = timescale:GetFloat()
local lastTick = SysTime()

local function playSound(ent, snd, level, basePitch, isTracked, forceLive)
    basePitch = basePitch or getPitch()
    util.PrecacheSound(snd)
    local duration = SoundDuration(snd)
    local isLive = forceLive or duration >= liveMinDuration

    if not isLive then
        ent:EmitSound(Sound(snd), level or soundLevel, scalePitch(basePitch))
        return nil
    end

    local patch = CreateSound(ent, snd)
    patch:SetSoundLevel(level or soundLevel)
    patch:PlayEx(1, scalePitch(basePitch))
    livePatches[#livePatches + 1] = {
        patch = patch,
        ent = ent,
        basePitch = basePitch,
        remaining = math.max(duration, 0.1),
        isTracked = isTracked
    }
    return patch
end

timer.Create("rSoundBoxTimescaleSync", 0.1, 0, function()
    local now = SysTime()
    local delta = now - lastTick
    lastTick = now

    local current = timescale:GetFloat()
    local hasChanged = current ~= lastTimescale
    lastTimescale = current

    for index = #livePatches, 1, -1 do
        local entry = livePatches[index]
        entry.remaining = entry.remaining - delta * (entry.basePitch * current / 100)

        if entry.remaining <= 0 or not IsValid(entry.ent) then
            entry.patch:Stop()
            table.remove(livePatches, index)
        elseif hasChanged then
            entry.patch:ChangePitch(scalePitch(entry.basePitch), 0.1)
        end
    end
end)

local function playRandom(ent, set, customSoundLevel, pitch, isUntracked)
    if not set or #set.files == 0 then return false end
    local snd = set.folder .. "/" .. pickUnique(set)
    playSound(ent, snd, customSoundLevel, pitch, not isUntracked)
    if not isUntracked then trackSound(ent, snd) end
    return true
end

local mutedPainPatterns = { "pain", "hurt", "wound", "/ow%d", "/my%a+%d" }
local mutedDeathPatterns = { "death", "dying", "[%./_]die" }
local function matchesAny(name, patterns)
    for _, pattern in ipairs(patterns) do
        if string.find(name, pattern) then return true end
    end
    return false
end

hook.Add("EntityEmitSound", "muteNpcVoice", function(data)
    local ent = data.Entity
    if not IsValid(ent) or not ent:IsNPC() or not isHuman(ent) then return end
    local name = string.lower(data.OriginalSoundName)
    if isCustomSound(name) then return end

    if matchesAny(name, mutedPainPatterns) or matchesAny(name, mutedDeathPatterns) then
        return false
    end
end)
hook.Add("EntityEmitSound", "rSoundBoxReplaceVanilla", function(data)
    if not overrideVanilla:GetBool() or not soundsEnabled:GetBool() then return end
    local name = string.lower(data.SoundName)
    name = string.gsub(name, "^[%*#@<>%^%)%(}$!?~`]+", "")
    if isCustomSound(name) then return end

    local baseName = string.GetFileFromFilename(name)
    for _, rule in ipairs(overrideRules) do
        local replacement = rule.lookup[baseName]
        if replacement and matchesAny(name, rule.patterns) then
            data.SoundName = rule.set.folder .. "/" .. replacement
            data.Pitch = scalePitch(data.Pitch)
            return true
        end
    end
end)

-- tracking
local function isTracked(ent)
    return IsValid(ent) and (ent:IsPlayer() or ent:IsNPC())
end
local function stampHitGroup(ent, hitGroup)
    ent.LastHitGroup = hitGroup
    ent.HitGroupTime = CurTime()
end

hook.Add("ScalePlayerDamage", "trackPlayerHitGroup", function(ply, hitGroup)
    stampHitGroup(ply, hitGroup)
end)
hook.Add("ScaleNPCDamage", "trackNpcHitGroup", function(npc, hitGroup)
    stampHitGroup(npc, hitGroup)
end)

local spotChance = 2
local spotCooldown = 1.5

local function playPain(ent, damage, customSoundLevel)
    if not voicesEnabled:GetBool() or not isHuman(ent) then return end
    if ent.NextPainSound and ent.NextPainSound > CurTime() then return end
    ent.NextPainSound = CurTime() + 0.45
    local severitySet = damage < painThreshold and sounds.painMinor or sounds.painMajor
    playRandom(ent, severitySet, customSoundLevel)
end
local function playHeadshot(ent)
    if soundsEnabled:GetBool() then
        if ent.LastHeadshotTick == CurTime() then return end
        ent.LastHeadshotTick = CurTime()
        if hook.Run("rSoundBoxHeadshot", ent) == true then return end
        playRandom(ent,sounds.headshot,soundLevel,getPitch(),true)
    end
end

local function playVoiceEvent(ent, eventName, cooldown) -- npcs only brobro
    if not voicesEnabled:GetBool() or not npcintEnabled:GetBool() then return false end
    if not IsValid(ent) or not isHuman(ent) then return false end

    ent.VoiceCooldowns = ent.VoiceCooldowns or {}
    local now = CurTime()
    if (ent.VoiceCooldowns[eventName] or 0) > now then return false end

    local group = assignVoiceGroup(ent)
    local set = group and group[eventName]
    if not set or #set.files == 0 then return false end

    ent.VoiceCooldowns[eventName] = now + (cooldown or spotCooldown)
    return playRandom(ent, set, soundLevel, 100)
end

hook.Add("PostEntityTakeDamage", "rSoundBoxTrackDamage", function(ent, dmginfo)
    if not isTracked(ent) then return end
    local dmg = dmginfo:GetDamage()
    local inflictor = dmginfo:GetInflictor()
    local attacker = dmginfo:GetAttacker()
    local weapon = IsValid(inflictor) and inflictor:IsWeapon() and inflictor
        or (IsValid(attacker) and attacker:IsPlayer() and attacker:GetActiveWeapon())
    ent.LastDmgType = dmginfo:GetDamageType()
    ent.LastDamage  = dmg
    ent.LastDmgTime = CurTime()
    ent.LastWeaponClass = IsValid(weapon) and weapon:GetClass() or nil

    if ent.HitGroupTime ~= CurTime() then
        ent.LastHitGroup = nil
    end
    if ent.LastHitGroup == HITGROUP_HEAD and soundsEnabled:GetBool() then
        playHeadshot(ent)
    end
    local typeName = resolveDamageType(dmginfo:GetDamageType())
    print("trackDamage", ent, typeName, ent.LastDamage)
    if soundsEnabled:GetBool() then
        playRandom(ent, sounds.byTypePain[typeName], customSoundLevel, getPitch(),true)
    end

    if ent:Health() - dmg > 0 then
        if hook.Run("rSoundBoxPain", ent, damage) == true then return end
        playPain(ent, dmg, 140)
    end

    if ent:IsNPC() and ent:Health() > 0 and ent:Health() <= ent:GetMaxHealth() * 0.25 then
        playVoiceEvent(ent, "lowHealth", 8) -- reaction
    end
end)

hook.Add("PlayerHurt", "PainSounds_Hurt", function(ply, att, hpLeft, damage)
    if not ply:Alive() then return end
    playPain(ply, damage)
end)
hook.Add("PlayerSpawn", "clearDamageType", function(ply)
    ply.LastDmgType = nil
    ply.LastDamage  = nil
    ply.LastDmgTime = nil
    ply.LastWeaponClass = nil
end)

local fallWindRange = 600
local fallWindMinVolume = 125
local fallWindMinPitch = 90
local fallWindMaxPitch = 170

local function getGroundDistance(ent)
    local trace = util.TraceLine({
        start = ent:GetPos(),
        endpos = ent:GetPos() - Vector(0, 0, 16384),
        filter = ent,
        mask = MASK_PLAYERSOLID_BRUSHONLY
    })
    return ent:GetPos().z - trace.HitPos.z
end

local function stopnearFall(ent)
    if ent.FallWindPatch then
        ent.FallWindPatch:FadeOut(0.2)
        ent.FallWindPatch = nil
    end
end

local fallWindSound = "falling/fallnear.wav"
local function updateFallWind(ent, distance)
    local closeness = 1 - math.Clamp(distance / fallWindRange, 0, 1)
    local volume = Lerp(closeness, fallWindMinVolume, 1)
    local pitch = scalePitch(Lerp(closeness, fallWindMinPitch, fallWindMaxPitch))

    if not ent.FallWindPatch then
        ent.FallWindPatch = CreateSound(ent, fallWindSound)
        ent.FallWindPatch:SetSoundLevel(soundLevel)
        ent.FallWindPatch:PlayEx(volume,pitch)
    else
        ent.FallWindPatch:ChangeVolume(volume, 0.1)
        ent.FallWindPatch:ChangePitch(pitch, 0.1)
    end
end

local fallScreamSpeed = 600
local fallStartSpeed = 250
local fallMidDistance = 200
local nearDeathHealth = 50

local function cancelFallScream(ent)
    if ent.FallScreamPatch then
        ent.FallScreamPatch:Stop()
        ent.FallScreamPatch = nil
    end
end

local function resetFall(ent)
    stopnearFall(ent)
    cancelFallScream(ent)
    ent.FallStartZ = nil
    ent.FallShortPlayed = nil
end

local function predictLandingDamage(ent, speed)
    local trace = util.TraceLine({
        start = ent:GetPos(),
        endpos = ent:GetPos() - Vector(0, 0, 16384),
        filter = ent,
        mask = MASK_PLAYERSOLID_BRUSHONLY
    })
    local distance = ent:GetPos().z - trace.HitPos.z
    local gravity = math.abs(physenv.GetGravity().z)
    local landingSpeed = math.sqrt(speed * speed + 2 * gravity * distance)

    if ent:IsPlayer() then
        return hook.Run("GetFallDamage", ent, landingSpeed) or 0
    end
    return math.max(0, (landingSpeed - 580) * (100 / 444))
end

local function initFallScream(ent, set)
    if #set.files == 0 then return end
    ent.FallScreamPatch = playSound(ent, set.folder .. "/" .. pickUnique(set), soundLevel, getPitch(true), false, true)
end

local extraFallScreams = {}
local extraFallScreamsShort = {}
local function pickFallSet(baseSet, extraSets)
    local candidates = { baseSet }
    for _, set in ipairs(extraSets) do
        candidates[#candidates + 1] = set
    end

    local total = 0
    for _, set in ipairs(candidates) do
        total = total + #set.files
    end
    if total == 0 then return baseSet end

    local roll = math.random(total)
    for _, set in ipairs(candidates) do
        roll = roll - #set.files
        if roll <= 0 then return set end
    end
    return baseSet
end

local function checkFalling(ent)
    if not IsValid(ent) or not isHuman(ent) then return end
    local isAlive = not ent:IsPlayer() or ent:Alive()
    local speed = -ent:GetVelocity().z
    local isFalling = isAlive
        and not ent:IsOnGround()
        and ent:WaterLevel() == 0
        and not (ent:IsPlayer() and (ent:InVehicle() or ent:GetMoveType() == MOVETYPE_NOCLIP))
        and speed >= fallStartSpeed

    if not isFalling then
        resetFall(ent)
        return
    end
    if soundsEnabled:GetBool() then
        updateFallWind(ent, getGroundDistance(ent))
    end
    if not voicesEnabled:GetBool() then return end

    ent.FallStartZ = ent.FallStartZ or ent:GetPos().z
    local fallen = ent.FallStartZ - ent:GetPos().z
    local predicted = predictLandingDamage(ent, speed)
    local remaining = ent:Health() - predicted
    local isLethal = remaining <= 0

    if speed >= fallScreamSpeed then
        if not ent.FallScreamPatch then
            local longSet = hook.Run("rSoundBoxFallScream", ent, false)
            if longSet ~= false then
                initFallScream(ent, longSet or pickFallSet(sounds.falling, extraFallScreams))
            end
        end
    elseif isLethal and fallen >= fallMidDistance and not ent.FallShortPlayed then
        ent.FallShortPlayed = true
        local longSet = hook.Run("rSoundBoxFallScream", ent, false)
        if longSet ~= true then
            initFallScream(ent, pickFallSet(sounds.falling_short,extraFallScreamsShort))
        end
    end
end

timer.Create("rSoundBoxFallScreams", 0.1, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        checkFalling(ply)
    end
    --[[for _, npc in ipairs(ents.FindByClass("npc_*")) do
        checkFalling(npc)
    end]]
end)

local function playDeath(ent, isSuicide, attempt)
    if not isHuman(ent) then return end
    stopnearFall(ent)
    attempt = attempt or 0
    if ent:IsNPC() and not ent.LastDmgType and attempt < 6 then
        timer.Simple(0.05, function()
            if IsValid(ent) then
                playDeath(ent, isSuicide, attempt + 1)
            end
        end)
        return
    end

    stopTrackedSounds(ent)
    local dmgType = ent.LastDmgType
    local damage  = ent.LastDamage or 0

    if isSuicide then
        if soundsEnabled:GetBool() then
            ent:EmitSound(Sound("fleshbreak"), soundLevel, getPitch())
        end
        if voicesEnabled:GetBool() then
            playRandom(ent, sounds.suicide)
        end
        return
    end
    local typeName = checkMeleeContact(ent, dmgType) and "melee" or resolveDamageType(dmgType)
    if hook.Run("rSoundBoxPlayDeath", ent, typeName, damage) == true then return end

    print("playDeath", ent, typeName, ent.LastDamage)
    if typeName and soundsEnabled:GetBool() then
        playRandom(ent, sounds.byType[typeName])
    end

    if damage > 0 and voicesEnabled:GetBool() then
        if math.random(rareChance) == 1 then
            playRandom(ent, sounds.rare, 140)
        elseif damage < deathThreshold then
            playRandom(ent, sounds.minimal, 140)
        else
            playRandom(ent, sounds.critical, 140)
        end
    end
end

-- annoying npc additions
local attackGroups = {
    -- tf2
    scout  = loadSounds("voices/npcs/scout"),
    engie = loadSounds("voices/npcs/engie"),

    -- gta
    joe = loadSounds("voices/npcs/joe"),
    niko=loadSounds("voices/npcs/niko"),
    johnny=loadSounds("voices/npcs/johnny"),
    luis=loadSounds("voices/npcs/luis"),
    michael=loadSounds("voices/npcs/michael"),
    lamar=loadSounds("voices/npcs/lamar"),

    -- generic use
    tourettesguy= loadSounds("voices/npcs/tourettes"),
    --gangmember_a = loadSounds("voices/npcs/gangmembera"),
    --gangmember_b = loadSounds("voices/npcs/gangmemberb"), soon...... o_O
    brit=loadSounds("voices/npcs/brit"),
    generic = loadSounds("voices/npcs/generic"), -- "Yelling At Cats" lawl
    wm_postal = loadSounds("voices/npcs/wm_postal"),
    jackblack = loadSounds("voices/npcs/jackblack"),
}
local attackGroupNames = table.GetKeys(attackGroups)

local combineAttackGroups={
    sniper = loadSounds("voices/npcs/sniper"),
    spy = loadSounds("voices/npcs/spy"),
    demo = loadSounds("voices/npcs/demo"),
    engie = loadSounds("voices/npcs/engie"),

    brit=loadSounds("voices/npcs/brit"),
    generic = loadSounds("voices/npcs/generic"),
    suits = loadSounds("voices/npcs/suits"),
    cops=loadSounds("voices/npcs/cops"),
    cops_payne=loadSounds("voices/npcs/cops_payne"),

    wm_postal = loadSounds("voices/npcs/wm_postal"),
    soldier=loadSounds("voices/npcs/soldier"),
    mob = loadSounds("voices/npcs/mob"),
}
local combineGroupNames= table.GetKeys(combineAttackGroups)
local combineClasses = {
    npc_combine_s = true,
    npc_metropolice = true,
}

local function assignVoiceGroup(ent)
    if ent.VoiceGroup then return ent.VoiceGroup end
    local customGroup = hook.Run("rSoundBoxVoiceGroup", ent)
    if customGroup then
        ent.VoiceGroup = customGroup
        return customGroup
    end
    
    if combineClasses[ent:GetClass()] then
        ent.VoiceGroup = combineAttackGroups[table.Random(combineGroupNames)]
    else
        ent.VoiceGroup = attackGroups[table.Random(attackGroupNames)]
    end -- will leave this commented out in case if i want to test shit out
   -- ent.VoiceGroup = attackGroups[table.Random(attackGroupNames)]
    return ent.VoiceGroup
end

-- Module Support
RSoundBox = RSoundBox or {}
RSoundBox.sounds = sounds
RSoundBox.playRandom = playRandom
RSoundBox.pickUnique = pickUnique
RSoundBox.isHuman = isHuman
RSoundBox.getPitch = getPitch
RSoundBox.apiVersion = 1
RSoundBox.playVoiceEvent = playVoiceEvent
RSoundBox.assignVoiceGroup = assignVoiceGroup
RSoundBox.playSound = playSound

local registeredModules = {}
function RSoundBox.registerModule(name, version)
    registeredModules[name] = version or "unknown"
end

concommand.Add("rsoundbox_modules", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then return end
    print("RSoundBox API " .. RSoundBox.apiVersion)
    for name, version in SortedPairs(registeredModules) do
        print(" - " .. name .. " " .. tostring(version))
    end
end)

function RSoundBox.requireVersion(minVersion, moduleName)
    if RSoundBox.apiVersion >= minVersion then return true end
    ErrorNoHalt("RSoundBox module " .. tostring(moduleName) .. " needs API version " .. minVersion .. " or newer, this is " .. RSoundBox.apiVersion .. "\n")
    return false
end

function RSoundBox.addDamageType(name, flag, deathFolder, painFolder)
    table.insert(resolvedDamageTypes, 1, { flag = flag, name = name })
    if deathFolder then sounds.byType[name] = RSoundBox.loadSounds(deathFolder) end
    if painFolder then sounds.byTypePain[name] = RSoundBox.loadSounds(painFolder) end
end

function RSoundBox.addOverride(patterns, folder)
    local rule = { patterns = patterns, set = RSoundBox.loadSounds(folder), lookup = {} }
    for _, fileName in ipairs(rule.set.files) do
        rule.lookup[string.lower(fileName)] = fileName
    end
    overrideRules[#overrideRules + 1] = rule
end

function RSoundBox.addMutedPattern(pattern, isDeath)
    local list = isDeath and mutedDeathPatterns or mutedPainPatterns
    list[#list + 1] = pattern
end

function RSoundBox.addFallScream(folder, isShort)
    local set = RSoundBox.loadSounds(folder)
    local list = isShort and extraFallScreamsShort or extraFallScreams
    list[#list + 1] = set
    return set
end

function RSoundBox.loadSounds(folder)
    return loadSounds(folder, "GAME")
end

-- classification

function RSoundBox.addHumanClass(className)
    humanClasses[className] = true
end

function RSoundBox.addHumanModelPattern(pattern)
    humanModelPatterns[#humanModelPatterns + 1] = pattern
end

function RSoundBox.addCombineClass(className)
    combineClasses[className] = true
end

function RSoundBox.addMeleeWeapon(className)
    melees[className] = true
end

function RSoundBox.addVoiceGroup(name, folder, isCombine)
    local set = RSoundBox.loadSounds(folder)
    if isCombine then
        combineAttackGroups[name] = set
        combineGroupNames = table.GetKeys(combineAttackGroups)
    else
        attackGroups[name] = set
        attackGroupNames = table.GetKeys(attackGroups)
    end
    return set
end

local function isArmedAtEnemy(npc)
    if not IsValid(npc:GetActiveWeapon()) then return false end
    local enemy = npc:GetEnemy()
    return IsValid(enemy) and npc:Visible(enemy)
end
timer.Create("npcSpotCheck", 0.5, 0, function()
    if not voicesEnabled:GetBool() then return end
    if not npcintEnabled:GetBool() then return end

    local now = CurTime()
    for _, npc in ipairs(ents.GetAll()) do
        if npc:IsNPC() and isHuman(npc) then
            local isArmed = isArmedAtEnemy(npc)

            if isArmed and not npc.HasDrawnWeapon then
                npc.HasDrawnWeapon = true
                local isReady = not npc.NextSpotVoice or npc.NextSpotVoice <= now
                if isReady and math.random(spotChance) == 1 then
                    npc.NextSpotVoice = now + spotCooldown
                    local spotSet = hook.Run("rSoundBoxSpotVoice", npc)
                    if spotSet ~= false then
                        playRandom(npc, spotSet or assignVoiceGroup(npc).firing, soundLevel, 100)
                    end
                end
            elseif not isArmed then
                npc.HasDrawnWeapon = false
            end
        end
    end
end)

hook.Add("PlayerDeath", "rSoundBoxPlayerDeath", function(ply, inflictor, attacker)
    playDeath(ply, not hasRecentDamage(ply))
    ply.LastDmgType = nil
    ply.LastDamage  = nil
    ply.LastDmgTime = nil
    ply.LastWeaponClass = nil
end)

hook.Add("OnNPCKilled", "rSoundBoxNpcKilled", function(npc, attacker, inflictor)
    if not npc.LastDmgType then -- fallback
        local weapon = IsValid(inflictor) and inflictor:IsWeapon() and inflictor
            or (IsValid(attacker) and attacker:IsPlayer() and attacker:GetActiveWeapon())
        npc.LastWeaponClass = IsValid(weapon) and weapon:GetClass() or nil
        npc.LastDmgType = melees[npc.LastWeaponClass] and DMG_CLUB or DMG_GENERIC
        npc.LastDamage = deathThreshold
    end
    playDeath(npc, false)
end)

hook.Add("PlayerDeathSound", "rSoundBoxDeFlatline", function() return true end)

local moduleFiles = file.Find("rsoundbox/modules/*.lua", "LUA")
table.sort(moduleFiles)
for _, fileName in ipairs(moduleFiles) do
    local isLoaded, errorMessage = pcall(include, "rsoundbox/modules/" .. fileName)
    if not isLoaded then
        ErrorNoHalt("RSoundBox module " .. fileName .. " failed: " .. tostring(errorMessage) .. "\n")
    end
end
hook.Run("rSoundBoxLoaded")