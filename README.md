# RSoundBox v2.0
The meaning of the "R" could be up to your imagination.

A Garry's Mod Addon that overexaggerates gameplay like in a Garry's Mod Machinima.

[Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3866274833) | [Quick API Guide](rsb-guide.lua) | [TroubleShooting](https://github.com/YourLocalFarmer/rsoundbox-support/issues)

## What it does

- Death sounds that depend on damage scaling; the higher the damage, the longer an entity will scream.
- Pain sounds that change with how hard you were hit
- Headshot sounds
- Separate male and female sets for death, pain and fall screams. Female vanilla models are detected automatically
- Fall screams that start by speed, with a shorter scream when the landing would kill, and wind that builds near the ground
- NPC emotions: every NPC has a fear meter that moves it from calm to uneasy, scared and terrified, and each stage has its own voice lines
- NPC voice lines when an armed NPC spots an enemy, and on kills, low health, burning, panic, calling for help, answering a call and calming down
- Optional replacements for vanilla fall, flesh, body and footstep sounds
- Sound pitch that follows the game's timescale

It works on the server. Players need the addon's sounds downloaded, so servers should add it to their collection.

## Install

Subscribe on the [Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3866274833), or for a local copy put the addon folder in `garrysmod/addons`.

## Settings

| Console variable | Default | What it does |
|---|---|---|
| `rsoundbox_sounds_enabled` | 1 | Obnoxious Damage Sounds, Fall wind when airborne, Headshot Sounds  |
| `rsoundbox_voices_enabled` | 1 | NPC Voices, Pain/Death Noises and Falling Screams |
| `rsoundbox_npc_interactions` | 1 | NPC Voices |
| `rsoundbox_override_vanilla` | 1 | Replaces vanilla sounds with RSoundBox ones |

`rsoundbox_modules` lists the loaded modules in the server console.

## Make your own content pack

A module is one Lua file in `lua/rsoundbox/modules/` inside any addon. RSoundBox finds it when the server starts, and nothing in RSoundBox itself needs editing. A module that errors is skipped and reported in the console, and the others still load.

See the [example module pack](rsndexmple) for a working addon you can copy.

# RSoundBox Base: Insides

### Resolved Damage Strings (For creating new damage sounds or On-Death sounds):
These are the only supported damage types added.

```
    DMG_BULLET = "bullet"
    DMG_GENERIC = "generic"
    DMG_FALL = "fall"
    MELEE = "melee"
    DMG_VEHICLE = "vehicle"
    DMG_CRUSH = "crush"
    DMG_BLAST = "blast"
    DMG_BULLET = "bullet"
    DMG_DISSOLVE = "dissolve"
```
`DMG_CLUB` and `DMG_SLASH` are both resolved as "melee" only.

### Current layout of where to start;
Will possibly change in further updates on RSoundBox.

```
rsoundbox/
    addon.json
    lua/autorun/handler.lua
    lua/rsoundbox/modules/*.lua
    sound/fleshbreak.wav
    sound/death/male/critical/*.wav
    sound/death/male/minimal/*.wav
    sound/death/male/suicide/*.wav
    sound/death/female/critical/*.wav
    sound/death/female/minimal/*.wav
    sound/death/female/suicide/*.wav
    sound/raredeath/male/*.wav
    sound/raredeath/female/*.wav
    sound/falling/fallnear.wav
    sound/falling/screams/male/*.wav
    sound/falling/screams/female/*.wav
    sound/falling/screams_short/male/*.wav
    sound/falling/screams_short/female/*.wav
    sound/pain/male/minor/*.wav
    sound/pain/male/major/*.wav
    sound/pain/female/minor/*.wav
    sound/pain/female/major/*.wav
    sound/player/headshot/*.wav
    sound/player/death/DMG_TYPE/*.wav
    sound/player/pain/DMG_TYPE/*.wav
    sound/replace/body/*.wav
    sound/replace/fall/*.wav
    sound/replace/flesh/*.wav
    sound/replace/footsteps/*.wav
    sound/voices/caughtfire.wav
    sound/voices/npcs/male/*voicegroup_folder
    sound/voices/npcs/female/*voicegroup_folder
```




### Custom-Addon: Layout

```
yourPack/
    addon.json
    lua/rsoundbox/modules/yourPack.lua
    lua/autorun/server/yourPackDownload.lua
    sound/voices/npcs/(female/male)/yourVoice/firing/*.wav
```



Name the module file after your pack. Two files with the same name in different addons will clash, and only one will load. The same goes for hook names, so give yours a prefix.

Add this to the download file so players receive your sounds, with your own Workshop ID:

```lua
local workshopId = "0000000000"
local addonName = "Your Pack Name"

resource.AddWorkshop(workshopId)

hook.Add("Initialize", "yourPackCheckBase", function()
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

Sounds can be `.wav`, `.mp3` or `.ogg`, but `.wav` is the most reliable. Folders are written relative to `sound/`, and folder names must be lowercase, because Workshop addons store every path in lowercase. Also list RSoundBox as a required item on your Workshop page.

### Minimal module

```lua
if not RSoundBox.requireVersion(2, "My Pack") then return end
RSoundBox.registerModule("My Pack", "1.0")

RSoundBox.addVoiceGroup("myVoice", "voices/npcs/myVoice", false)
```

### Versions

`RSoundBox.apiVersion` is currently **2**. It only goes up for breaking changes, such as a renamed function or changed arguments. New functions and hooks don't change it, so check for those directly, for example `if RSoundBox.addDamageType then`.

**Changes in version 2**

- `RSoundBox.sounds` now holds a set per gender. `RSoundBox.sounds.critical` is now `RSoundBox.sounds.male.critical`, and the same goes for `minimal`, `suicide`, `rare`, `painMinor`, `painMajor`, `falling` and `falling_short`, each with a matching `female` set. Use `RSoundBox.getVoiceSounds(ent, key)` to get the right one for an entity.
- The subfolders of a set are now stored in lowercase, so `set.Taunt` is now `set.taunt`.

Modules that only call functions and hooks keep working, and `requireVersion(1, ...)` still passes on a version 2 base. Require 2 if your module reads `RSoundBox.sounds` or uses the new functions.

### Voice groups

Each folder inside a voice group is an event. If a group has no folder for an event, that NPC stays quiet for it.

| Folder | When it plays |
|---|---|
| `firing` | An armed NPC spots an enemy |
| `kill` | After the NPC kills something |
| `lowhealth` | The NPC is badly hurt |
| `onfire` | Loops while the NPC is burning |
| `prehelp` | The NPC's first reaction to being hurt or threatened |
| `panic` | The NPC is scared, or saw an ally die |
| `help` | The NPC is terrified and calls for help |
| `respond` | A nearby ally answers a call for help |
| `relief` | The NPC calms down after being scared |

Any other folder name is yours to play with `RSoundBox.playVoiceEvent`.

```
sound/voices/npcs/(female/male)/yourVoice/firing/
sound/voices/npcs/(female/male)/yourVoice/kill/
sound/voices/npcs/(female/male)/yourVoice/lowhealth/
sound/voices/npcs/(female/male)/yourVoice/onfire/
sound/voices/npcs/(female/male)/yourVoice/prehelp/
sound/voices/npcs/(female/male)/yourVoice/panic/
sound/voices/npcs/(female/male)/yourVoice/help/
sound/voices/npcs/(female/male)/yourVoice/respond/
sound/voices/npcs/(female/male)/yourVoice/relief/
sound/voices/npcs/(female/male)/yourVoice/taunt/
```

Female NPCs pick from their own groups. Add one with `RSoundBox.addFemaleVoiceGroup`, and it uses the same folder layout.

### NPC emotions

Every human NPC has a fear meter from 0 to 1. Damage, bullets from hostile shooters passing close, and allies dying add to it, and it drains over time. Low health, fleeing and retreating from an enemy keep it from dropping below a minimum. Some NPCs are braver than others.

| State | What the NPC does |
|---|---|
| `calm` | Nothing. Plays `relief` when coming back from scared or terrified |
| `uneasy` | Plays `prehelp` once |
| `scared` | Plays `panic` and repeats it |
| `terrified` | Plays `help` (or `panic` with no enemy in sight) and calls nearby allies, who answer with `respond` if they can see or are near the caller |

Allies' gunfire and friendly damage don't add much fear. Only hostile shooters and enemies count in full. Modules can add fear with `RSoundBox.addFear`, change how brave a class is with `RSoundBox.setBravery` and react to a change with the `rSoundBoxFearState` hook.

### Functions

| Function | What it does |
|---|---|
| `RSoundBox.loadSounds(folder)` | Loads every sound file in the folder and its subfolders and returns a set. Subfolders are stored in lowercase |
| `RSoundBox.addVoiceGroup(name, folder, isCombine)` | Adds a voice group for NPC lines and returns its set. Set `isCombine` to true for Combine NPCs |
| `RSoundBox.addFemaleVoiceGroup(name, folder)` | Adds a voice group that only female NPCs pick from, and returns its set |
| `RSoundBox.addHumanClass(className)` | Makes an NPC class count as human, so it gets pain, death and voice sounds. Recommended for custom models |
| `RSoundBox.addHumanModelPattern(pattern)` | Makes any NPC whose model path contains the text count as human |
| `RSoundBox.addFemaleModelPattern(pattern)` | Makes any entity whose model path contains the text count as female |
| `RSoundBox.addCombineClass(className)` | Gives an NPC class the Combine voice groups |
| `RSoundBox.addMeleeWeapon(className)` | Makes kills with this weapon count as melee for death sounds |
| `RSoundBox.addFallScream(folder, isShort)` | Adds screams to the fall pool. Short ones play when a fall will be lethal |
| `RSoundBox.addDamageType(name, flag, deathFolder, painFolder)` | Adds a damage type with its own death and pain sounds. The folders are optional |
| `RSoundBox.addOverride(patterns, folder)` | Replaces vanilla sounds whose names match a pattern with files of the same file name from the folder |
| `RSoundBox.addMutedPattern(pattern, isDeath)` | Mutes vanilla NPC pain sounds that match, or death sounds if `isDeath` is true |
| `RSoundBox.addFear(npc, amount, source, cooldown)` | Adds fear to an NPC, divided by its bravery. `source` is a name used to stop the same thing adding fear too often, and `cooldown` is how long in seconds before that source counts again |
| `RSoundBox.getFear(npc)` | Returns the NPC's fear from 0 to 1 |
| `RSoundBox.setBravery(className, multiplier)` | Sets how brave an NPC class is. Above 1 feels less fear, below 1 feels more |
| `RSoundBox.playVoiceEvent(ent, eventName, cooldown)` | Plays a random line from the matching folder in the NPC's voice group. Returns false if there isn't one or it is on cooldown |
| `RSoundBox.assignVoiceGroup(ent)` | Returns the NPC's voice group, picking one if it has none |
| `RSoundBox.getVoiceSounds(ent, key)` | Returns the male or female set for the entity, falling back to the male set if the female one is empty |
| `RSoundBox.isFemale(ent)` | Returns true if the entity's model counts as female |
| `RSoundBox.playRandom(ent, set, soundLevel, pitch, isUntracked)` | Plays a random sound from a set without repeating the last one |
| `RSoundBox.playSound(ent, snd, level, basePitch, isTracked, forceLive)` | Plays one specific sound file. Long sounds follow the game's timescale while they play |
| `RSoundBox.pickUnique(set)` | Returns a random file name from a set, never the same twice in a row |
| `RSoundBox.isHuman(ent)` | Returns true if RSoundBox treats the entity as human |
| `RSoundBox.getPitch(lowOnly)` | Returns a base pitch with random variance |
| `RSoundBox.requireVersion(minVersion, moduleName)` | Returns true if the base is new enough, otherwise prints an error and returns false |
| `RSoundBox.registerModule(name, version)` | Lists the module in the `rsoundbox_modules` console command |
| `RSoundBox.sounds` | The built-in sound sets, split into `male` and `female` |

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
| `rSoundBoxFearState` | `npc, newState, oldState` | Runs when an NPC's emotional state changes. State names are `calm`, `uneasy`, `scared` and `terrified` |
