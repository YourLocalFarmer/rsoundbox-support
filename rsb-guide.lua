-- list of hooks;
-- rSoundBoxVoiceGroup; loads custom voice groups for npc interactions
-- rSoundBoxPlayDeath; return 'true' to replace base death noises
-- rSoundBoxLoaded; runs after all modules load. use it if this module is depending on another module
-- rSoundBoxPain(ent, damage); return 'true' to replace the base pain noises
-- rSoundBoxHeadshot(ent); return 'true' to replace the base headshot noise
-- rSoundBoxSpotVoice(npc); runs when an armed NPC spots an enemy. return 'false' to stay silent, or a set to play that instead of the voice group's firing lines
-- rSoundBoxFallScream(ent, isShort); return 'false' to cancel the scream, or a set to play that instead


-- functions;
-- RSoundBox.loadSounds(folder); loads every soundfile in referenced folder (including subfolders), returning a set back
-- RSoundBox.addVoiceGroup(name, folder, isCombine); adds a voice group for NPC lines and returns its set. Set `isCombine` to true for Combine NPCs
-- RSoundBox.addHumanClass(className); Makes an NPC class count as human, so it gets pain, death and voice sounds. (recommended for custom models)
-- RSoundBox.addFallScream(folder, isShort); Adds screams to the fall pool. Short ones play when a fall will be lethal
-- RSoundBox.playRandom(ent, set, soundLevel, pitch, isUntracked); Plays a random sound from a set on an entity without repeating the last one 
-- RSoundBox.pickUnique(set); Returns a random file name from a set, never the same twice in a row
-- RSoundBox.isHuman(ent); Returns true if RSoundBox treats the entity as human 
-- RSoundBox.getPitch(lowOnly); Returns a base pitch with random variance
-- RSoundBox.sounds; built in table for all base sounds loaded.
-- RSoundBox.apiVersion; number that goes up only when something breaks, such as a renamed function or changed arguments
-- RSoundBox.requireVersion(minVersion, moduleName); returns true if the base is new enough, otherwise prints an error and returns false. use it on the first line of a module
-- RSoundBox.registerModule(name, version); lists the module in the 'rsoundbox_modules' console command
-- RSoundBox.playVoiceEvent(ent, eventName, cooldown); plays a random line from a folder named after the event in the NPC's voice group (e.g. kill, lowHealth, or your own). returns false if the group has no such folder or it is on cooldown
-- RSoundBox.assignVoiceGroup(ent); returns the NPC's voice group, picking one if it has none yet
-- RSoundBox.playSound(ent, snd, level, basePitch, isTracked, forceLive); plays one specific sound file. long sounds follow the game's timescale while they play
-- RSoundBox.addDamageType(name, flag, deathFolder, painFolder); adds a damage type (like burn or drowning) with its own death and pain sounds. folders are optional
-- RSoundBox.addOverride(patterns, folder); replaces vanilla sounds whose names match one of the patterns with files of the same file name from the folder
-- RSoundBox.addMutedPattern(pattern, isDeath); mutes vanilla NPC pain sounds that match the pattern, or death sounds if 'isDeath' is true
-- RSoundBox.addHumanModelPattern(pattern); makes any NPC whose model path contains the pattern count as human
-- RSoundBox.addCombineClass(className); gives an NPC class the Combine voice groups
-- RSoundBox.addMeleeWeapon(className); makes kills with this weapon count as melee for death sounds


-- LUA Example;
-- Note; You can organize whereever you want, it isn't as strict as it looks lawl.

if not RSoundBox.requireVersion(1, "RSB Example Pack") then return end
RSoundBox.registerModule("RSB Example Pack", "1.1")

local fallDeath = RSoundBox.loadSounds("death/fall")
local exmplePain = RSoundBox.loadSounds("pain/exmple")
local exmpleClass = "npc_exmple"

RSoundBox.addDamageType("buckshot", DMG_BUCKSHOT, "death/buckshot", "player/pain/bullet")
RSoundBox.addDamageType("dissolve", DMG_DISSOLVE, "death/dissolve", "player/pain/dissolve")

local exmpleSet = RSoundBox.addVoiceGroup("exmple", "voices/npcs/exmple", false)
local exmpleCombineSet = RSoundBox.addVoiceGroup("exmpleCombine", "voices/npcs/exmpleCombine", true)

RSoundBox.addFallScream("falling/exmple")
RSoundBox.addFallScream("falling/exmpleShort", true)

RSoundBox.addHumanClass(exmpleClass)
RSoundBox.addHumanModelPattern("models/examplepack/")
RSoundBox.addCombineClass("npc_exmple")
RSoundBox.addMeleeWeapon("weapon_example")

RSoundBox.addMutedPattern("*path/painline", false)
RSoundBox.addMutedPattern("*path/deathline", true)

RSoundBox.addOverride({ "vo/alyx/" }, "replace/alyx")

hook.Add("rSoundBoxVoiceGroup", "rsbExampleVoiceGroup", function(ent)
    if ent:GetClass() == "npc_citizen" and math.random(4) == 1 then
        return exmpleSet
    end
end)

hook.Add("rSoundBoxPlayDeath", "rsbExampleDeath", function(ent, typeName, damage)
    if typeName == "fall" then
        RSoundBox.playRandom(ent, fallDeath, 140)
    end
end)

hook.Add("rSoundBoxPain", "rsbExamplePain", function(ent, damage)
    if ent:GetClass() == exmpleClass then
        RSoundBox.playRandom(ent, exmplePain, 140)
        return true
    end
end)

hook.Add("rSoundBoxHeadshot", "rsbExampleHeadshot", function(ent)
    if ent:GetClass() == exmpleClass then
        return true
    end
end)

hook.Add("rSoundBoxSpotVoice", "rsbExampleSpot", function(npc)
    if npc:GetClass() == exmpleClass then
        return false
    end
end)

hook.Add("rSoundBoxFallScream", "rsbExampleFall", function(ent, isShort)
    if ent:GetClass() == exmpleClass then
        return false
    end
end)

hook.Add("PlayerDeath", "rsbExampleTaunt", function(ply, inflictor, attacker)
    if IsValid(attacker) and attacker:IsNPC() then
        RSoundBox.playVoiceEvent(attacker, "taunt", 3)
    end
end)

hook.Add("rSoundBoxLoaded", "rsbExampleLoaded", function()
    
end)