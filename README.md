# RSoundBox v1.0
The meaning of the "R" could be up to your imagination.

A Garry's Mod Addon that overexaggerates gameplay like in a Garry's Mod Machinima.

[Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3866274833) | [Example Module-Pack](rsb-guide.lua) | [TroubleShooting](https://github.com/YourLocalFarmer/rsoundbox-support/issues)

## What it does

- Death sounds that depend on damage scaling; the higher the damage, the longer a entity will scream.
- Pain sounds that change with how hard you were hit
- Headshot sounds
- Fall screams that start by speed, with a shorter scream when the landing would kill, and wind that builds near the ground
- NPC voice lines when an armed NPC spots an enemy, and on kills and low health
- Optional replacements for vanilla fall, flesh, body and footstep sounds
- Sound pitch that follows the game's timescale

It works on the server. Players need the addon's sounds downloaded, so servers should add it to their collection.

## Install

Subscribe on the [Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3866274833), or for a local copy put the addon folder in `garrysmod/addons`.

## Settings

| Console variable | Default | What it does |
|---|---|---|
| `rsoundbox_sounds_enabled` | 1 | Damage type, headshot and fall sounds |
| `rsoundbox_voices_enabled` | 1 | Pain, death and fall scream voices |
| `rsoundbox_npc_interactions` | 1 | NPC voice lines |
| `rsoundbox_override_vanilla` | 1 | Replaces vanilla sounds with RSoundBox ones |

`rsoundbox_modules` lists the loaded modules in the server console.

## Make your own content pack

A module is one Lua file in `lua/rsoundbox/modules/` inside any addon. RSoundBox finds it when the server starts, and nothing in RSoundBox itself needs editing. A module that errors is skipped and reported in the console, and the others still load.

See the [example module pack](rsb-guide.lua) for a working addon you can copy.

### Addon layout

```
yourPack/
    addon.json
    lua/rsoundbox/modules/yourPack.lua
    lua/autorun/server/yourPackDownload.lua
    sound/voices/npcs/yourVoice/firing/*.wav
```

Name the module file after your pack. Two files with the same name in different addons will clash, and only one will load. The same goes for hook names, so give yours a prefix.

Add this to the download file so players receive your sounds, with your own Workshop ID:

```lua
local addonName = "Workshop Addon Name"
resource.AddWorkshop(0000000000)
hook.Add("Initialize", "rsbCheckBase", function()
    if RSoundBox then return end
    for _, addon in ipairs(engine.GetAddons()) do
        if addon.wsid == workshopId then
            addonName = addon.title
            break
        end
    end
    ErrorNoHalt(addonName .. " needs RSoundBox mounted\n")
end)
```

Sounds must be `.wav` files. Folders are written relative to `sound/`. Also list RSoundBox as a required item on your Workshop page.

### Minimal module

```lua
if not RSoundBox.requireVersion(1, "My Pack") then return end
RSoundBox.registerModule("My Pack", "1.0")

RSoundBox.addVoiceGroup("myVoice", "voices/npcs/myVoice", false)
```

### Versions

`RSoundBox.apiVersion` is currently **1.0**. It only goes up for breaking changes, such as a renamed function or changed arguments. New functions and hooks don't change it, so check for those directly, for example `if RSoundBox.addDamageType then`.

### Voice groups

Each folder inside a voice group is an event. `firing` plays when an armed NPC spots an enemy, `kill` after it kills something and `lowHealth` when it is badly hurt. Any other folder name is yours to play with `RSoundBox.playVoiceEvent`.

```
sound/voices/npcs/yourVoice/firing/
sound/voices/npcs/yourVoice/kill/
sound/voices/npcs/yourVoice/lowHealth/
sound/voices/npcs/yourVoice/taunt/
```

### Functions

| Function | What it does |
|---|---|
| `RSoundBox.loadSounds(folder)` | Loads every `.wav` in the folder and its subfolders and returns a set |
| `RSoundBox.addVoiceGroup(name, folder, isCombine)` | Adds a voice group for NPC lines and returns its set. Set `isCombine` to true for Combine NPCs |
| `RSoundBox.addHumanClass(className)` | Makes an NPC class count as human, so it gets pain, death and voice sounds. Recommended for custom models |
| `RSoundBox.addHumanModelPattern(pattern)` | Makes any NPC whose model path contains the text count as human |
| `RSoundBox.addCombineClass(className)` | Gives an NPC class the Combine voice groups |
| `RSoundBox.addMeleeWeapon(className)` | Makes kills with this weapon count as melee for death sounds |
| `RSoundBox.addFallScream(folder, isShort)` | Adds screams to the fall pool. Short ones play when a fall will be lethal |
| `RSoundBox.addDamageType(name, flag, deathFolder, painFolder)` | Adds a damage type with its own death and pain sounds. The folders are optional |
| `RSoundBox.addOverride(patterns, folder)` | Replaces vanilla sounds whose names match a pattern with files of the same file name from the folder |
| `RSoundBox.addMutedPattern(pattern, isDeath)` | Mutes vanilla NPC pain sounds that match, or death sounds if `isDeath` is true |
| `RSoundBox.playVoiceEvent(ent, eventName, cooldown)` | Plays a random line from the matching folder in the NPC's voice group. Returns false if there isn't one or it is on cooldown |
| `RSoundBox.assignVoiceGroup(ent)` | Returns the NPC's voice group, picking one if it has none |
| `RSoundBox.playRandom(ent, set, soundLevel, pitch, isUntracked)` | Plays a random sound from a set without repeating the last one |
| `RSoundBox.playSound(ent, snd, level, basePitch, isTracked, forceLive)` | Plays one specific sound file. Long sounds follow the game's timescale while they play |
| `RSoundBox.pickUnique(set)` | Returns a random file name from a set, never the same twice in a row |
| `RSoundBox.isHuman(ent)` | Returns true if RSoundBox treats the entity as human |
| `RSoundBox.getPitch(lowOnly)` | Returns a base pitch with random variance |
| `RSoundBox.requireVersion(minVersion, moduleName)` | Returns true if the base is new enough, otherwise prints an error and returns false |
| `RSoundBox.registerModule(name, version)` | Lists the module in the `rsoundbox_modules` console command |
| `RSoundBox.sounds` | The table of all built-in sound sets |

### Hooks

| Hook | Arguments | What returning does |
|---|---|---|
| `rSoundBoxLoaded` | none | Runs after all modules load. Use it if your module depends on another |
| `rSoundBoxVoiceGroup` | `ent` | Return a voice set to give that NPC your voice |
| `rSoundBoxPlayDeath` | `ent, typeName, damage` | Return `true` to replace the base death sounds |
| `rSoundBoxPain` | `ent, damage` | Return `true` to replace the base pain sounds |
| `rSoundBoxHeadshot` | `ent` | Return `true` to replace the base headshot sound |
| `rSoundBoxSpotVoice` | `npc` | Return `false` to stay silent, or a set to play instead of the group's `firing` lines |
| `rSoundBoxFallScream` | `ent, isShort` | Return `false` to cancel the scream, or a set to play instead |

