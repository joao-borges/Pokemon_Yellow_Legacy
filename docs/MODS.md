# What Pokémon Yellow Legacy changes

This document lists what Yellow Legacy changes compared with the original Pokémon Yellow.

**What was compared.** "Original" is the [pokeyellow](https://github.com/pret/pokeyellow) disassembly at commit `abc34756` (2023-11-23), the version this project was forked from. "Legacy" is this repository at commit `15169d1`. Later changes in pokeyellow are not mods and are not listed. In total, 885 files differ, with about 13,500 lines added and 3,600 removed.

**Where the facts come from.** Everything was read from the current code, not from the README or commit messages. Where those disagree with the code, the code is reported. File paths are relative to the repository root, and the names after them are labels in that file.

## The main changes

| Area | Change |
|---|---|
| Difficulty | Choice of Normal or Hard at the start. Hard forces Set mode, blocks items in trainer battles and adds level caps by badge count |
| Pokémon | 27 species have changed stats, all with a higher total. 142 have changed level-up moves. Kadabra, Graveler, Machoke and Haunter evolve by level |
| Moves | 112 of 165 changed. Ghost is super effective on Psychic and uses Special |
| Battle rules | Poison, burn and Leech Seed take 1/8 per turn instead of 1/16. Focus Energy works. Several original bugs are fixed |
| Catching | All balls are more effective than in the original |
| Trainers | 302 of 396 parties changed and 26 were added. Smarter AI. Gym leaders and the Elite Four no longer use items |
| Wild Pokémon | 56 of 59 map files changed. Every species has a source in the data, compared with 137 of 151 in the original |
| Postgame | Rematches with seven gym leaders, the Elite Four and the Champion, battles with Oak, Joy and Jenny, and a catchable level 70 Mew |
| New trainers | Smith, Craig, Weebra, Janine, Joy and Jenny |
| Movement | Hold B to run, faster surfing and cycling. Surf, Cut and Strength work by pressing A |
| Items | 59 bag slots, sorting (automatic in this clone, see Part 6), item descriptions, move names on TMs |
| Services | Move Relearner and Move Deleter in the Cinnabar Lab. HM moves can be forgotten |
| Screens | Experience bar, DVs and Stat Experience, Pokédex move lists, an icon for each species |
| Player | Boy or girl |

## Contents

- **Part 1:** mechanics and systems
- **Part 2:** world, events and postgame
- **Part 3:** data tables (stats, moves, learnsets, trainers, wild Pokémon, shops)
- **Part 4:** possible issues in the hack
- **Part 5:** what was not verified
- **Part 6:** local tweaks made in this clone on top of V1.0.10

## Part 1: Mechanics and systems

### Difficulty modes

#### Normal and Hard

The original has one mode. Legacy asks for NORMAL or HARD at the start of a new game (see "New game and intro"). The choice is stored in `wDifficulty` (0 normal, 1 hard) and no code changes it later. A second flag, `wGameStage`, goes from 0 to 1 when the player enters the Hall of Fame (`scripts/HallOfFame.asm`).

This is every place where the mode matters:

| Rule | Normal | Hard | Location |
|---|---|---|---|
| Battle style | Shift/Set follows the option | Always Set, whatever the option says | `engine/battle/core.asm`, `EnemySendOutFirstMon` |
| Bag in trainer battles | Allowed | Refused, for every item | `engine/battle/core.asm`, `BagWasSelected` |
| Bag in wild battles | Allowed | Allowed | same |
| Experience | Stops at level 100 | Stops at the level cap | `engine/battle/experience.asm`, `GainExperience` |
| Rare Candy | Refused at 100 | Refused at the cap | `engine/items/item_effects.asm`, `.useRareCandy` |
| Daycare growth | Stops at 100 | Stops at the cap | `scripts/Daycare.asm` |
| Own Pokémon above the cap | Always obey | May disobey | `engine/battle/core.asm`, `CheckForDisobedience` |
| 100% accurate moves | Never miss on accuracy | Keep the original 1/256 miss | `engine/battle/core.asm`, `MoveHitTest` |
| Maximum critical rate | Guaranteed critical | Keeps the original 1/256 failure | `engine/battle/core.asm`, `CriticalHitTest` |
| Hall of Fame label | "YELLOW LEGACY" | "LEGACY HARD" | `engine/movie/hall_of_fame.asm`, `HoFDisplayPlayerStats` |

#### Level caps (Hard only)

The cap depends on how many badges the player has, not which ones (`GetBadgesObtained` in `engine/battle/experience.asm`).

| Badges | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | After the Champion |
|---|---|---|---|---|---|---|---|---|---|---|
| Cap | 12 | 21 | 24 | 35 | 43 | 50 | 53 | 55 | 65 | 100 |

The same table is written out four times: experience, Rare Candy, Daycare and obedience. Experience past the cap is discarded, not stored.

### Battle rules

#### Accuracy

In Normal mode a move whose final accuracy is 255 always hits. The original compares with a random byte and misses 1 time in 256. Hard mode keeps the original behaviour. (`engine/battle/core.asm`, `MoveHitTest`)

#### Critical hits

- The base rates are unchanged: half the base Speed out of 256, or four times the base Speed (maximum 255) for Karate Chop, Razor Leaf, Crabhammer and Slash.
- Focus Energy and Dire Hit now multiply the rate by 4, maximum 255. In the original they divide it by 4 because of a bug.
- In Normal mode a rate of 255 is a guaranteed critical hit.

(`engine/battle/core.asm`, `CriticalHitTest`)

#### Move priority

The original hard-codes Quick Attack and Counter. Legacy uses a table (`data/battle/priority_moves.asm`, read by `HandleMovePriority`).

| Move | Priority |
|---|---|
| Quick Attack | 8 |
| Transform (new) | 8 |
| All others | 7 |
| Counter | 1 |

A higher number moves first. Equal priority is decided by Speed, then by a coin flip.

#### Ghost moves use Special

Damage category still depends on type. Ghost is now counted as Special, so Ghost moves use the Special stat for attack and defence. In the original they use Attack and Defense. The internal type numbers did not change. (`constants/type_constants.asm`)

#### Poison, burn, Leech Seed and Toxic

- Poison, burn and Leech Seed take 1/8 of maximum HP per turn instead of 1/16, with a minimum of 1. The Leech Seed user heals the same amount.
- Toxic starts at 1/8 and grows by 1/8 each turn, where the original uses 1/16 steps.

The comment above the routine still says 1/16. (`engine/battle/core.asm`, `HandlePoisonBurnLeechSeed_DecreaseOwnHP`)

#### Psywave

Damage is random from the user's level up to one less than 1.5 times the level. A level 50 user deals 50 to 74. The original goes from 1 (player) or 0 (enemy) up to the same maximum. (`engine/battle/core.asm`)

#### Enemy stat-lowering moves

In the original, an enemy's stat-lowering move has an extra 25% chance to fail against the player. Legacy removes that chance. (`engine/battle/effects.asm`, `StatModifierDownEffect`)

#### Stronger badge boosts for Pikachu

Badge boosts were meant to raise a stat by 1/4 for Pikachu and keep 1/8 for the rest, as the code comment says. The code does the opposite: it shifts the stat right twice (1/4) and adds a third shift only when the active Pokémon is a Pikachu. So every species gains 1/4 per badge boost, and Pikachu (any Pikachu) gains the original 1/8. Listed in Part 4. (`engine/battle/core.asm`, `ApplyBadgeStatBoosts`)

#### Original battle bugs fixed

| Original problem | Legacy | Location |
|---|---|---|
| Absorb-type moves and Dream Eater could hit through a Substitute | They miss, as intended | `core.asm`, `MoveHitTest` |
| A Pokémon stayed untouchable if paralysis or confusion interrupted Fly or Dig | The state is cleared, for both sides | `core.asm` |
| Recover, Softboiled and Rest failed when missing HP was exactly 255 or 511 | They work | `move_effects/heal.asm` |
| "Super effective" text could be wrong against dual types | Text matches the combined result; damage is unchanged | `core.asm`, `AdjustDamageForMoveType` |
| Freezing the player's Pokémon left its Hyper Beam recharge pending | The recharge is cleared | `effects.asm`, `.freeze2` |
| Bide kept the low byte of stored damage after the enemy fainted | Both bytes are cleared | `core.asm` |
| Victory music played in a wild battle even if the whole party had fainted | It does not play | `core.asm`, `FaintEnemyPokemon` |

Paths are under `engine/battle/`. The original Substitute bug, which can leave the user at 0 HP, is **not** fixed. Only its comment was removed (`move_effects/substitute.asm`).

#### Safari Zone

| Action | Original flee chance | Legacy flee chance |
|---|---|---|
| Bait | divided by 4 | divided by 8 |
| Rock | multiplied by 2 | multiplied by 1.5 |

The effect on catch rate is unchanged: bait halves it, a rock doubles it. (`engine/battle/core.asm`, `StartBattle`)

#### Obedience

- **Normal:** unchanged.
- **Hard:** your own Pokémon can disobey when they are above the level cap. Only the first of the two Trainer ID bytes is compared to decide whether a Pokémon is yours.
- **Traded Pokémon, both modes:** original limits by specific badge: 10, then 30 (Cascade), 50 (Rainbow), 70 (Marsh), no limit (Earth).

(`engine/battle/core.asm`, `CheckForDisobedience`)

### Catching Pokémon

#### Every ball uses the same HP factor

The first random roll per ball is unchanged: Poké Ball 0–255, Great Ball 0–200, Ultra and Safari Ball 0–150. What changed is the "ball factor" in the HP check, where a lower number makes catching easier.

| Ball | Original | Legacy code |
|---|---|---|
| Great Ball | 8 | 4 |
| Poké, Ultra, Safari | 12 | 4 |

The code looks like an attempt to buff only some balls, and the commit message says "Buffed safari/ultra balls". The comparisons use a register that was already overwritten, so every ball ends up with 4. The HP value is therefore 2 times better for Great Balls and 3 times better for the others. The number of shakes still uses the original values. (`engine/items/item_effects.asm`, `ItemUseBall`)

#### Other catching changes

- A wild Pokémon that has used Transform is no longer always caught as a Ditto.
- When a catch fills the current box, the game says the box is full and tells you to change it.
- In wild battles, an icon next to the enemy's HUD shows that you already own the species (`engine/battle/core.asm`, `DrawEnemyHUDAndHPBar`).

### Experience and levelling

#### Experience bar

Battles show a 64-pixel experience bar under the player's HP. It fills with a sound when the active Pokémon gains experience. It does not animate again after a level-up: the routines for that (`AnimateEXPBarAgain`, `KeepEXPBarFull`) exist but nothing calls them. (`engine/battle/core.asm`, `PrintEXPBar`, `CalcEXPBarPixelLength`; `engine/battle/experience.asm`, `AnimateEXPBar`)

#### Exp. All

The shared experience is announced once ("Party gained ... EXP. Points!") instead of once per Pokémon. The amount shown is the total exp shared by the party, before it is divided by the party size (trainer bonus and x5 included; the traded 1.5x is not included). Each member receives the total divided by the party size, fighters included; fainted members' shares are not paid out. The split is applied to the base exp first, so a member's amount can be a little lower than the total divided by the party size because of rounding. The amounts are not halved (local tweak, see the Exp. All row in Part 6), and level-up messages still appear. (`engine/battle/experience.asm`, `GainExperience`)

#### Moves are no longer skipped

- Gaining several levels at once now offers the moves of every level in between. The original checks only the final level.
- If a species learns two moves at the same level, both are offered.

(`engine/battle/experience.asm`, `GainExperience`; `engine/pokemon/evos_moves.asm`, `LearnMoveFromLevelUp`)

#### HM moves can be forgotten

The "HM techniques can't be deleted" check is disabled when a Pokémon learns a new move. (`engine/pokemon/learn_move.asm`)

#### Move Relearner and Move Deleter

| Service | Cost | Rule |
|---|---|---|
| Relearner | ¥1000, charged only if a move is learned | Offers level-up moves up to the current level, plus the species' starting moves, that the Pokémon does not know |
| Deleter | Free | The Pokémon must know at least two moves |

(`scripts/move_relearner.asm`; `engine/pokemon/evos_moves.asm`, `PrepareRelearnableMoveList`)

### Trainer AI

#### How a move is chosen

Each move starts with a score of 10, and the lowest score wins. Ties are random. A trainer class uses up to four "layers" that change the scores.

| Layer | Original | Legacy |
|---|---|---|
| 1. Avoid pointless moves | Adds 5 to status-only moves if the player already has a status | Adds 5 in many more cases (listed below) |
| 2. Set up early | Subtracts 1 from stat and setup moves on the second turn | Same idea on the **first** turn, with a new move list |
| 3. Type matchups | Also rates status moves by type | Rates damaging moves only; HP-draining moves get an extra bonus below half HP |
| 4. Status and healing | Empty, does nothing | New (below) |

**Layer 1** now also avoids:

- poisoning a Poison type, or paralysing a Ground type with an Electric move
- Dream Eater on a target that is awake
- one-hit KO moves when slower
- Disable, Leech Seed, confusion, Focus Energy, Light Screen, Reflect or Mist when already active
- Leech Seed on a Grass type
- healing at full HP
- Mirror Move when it has nothing to copy

**Layer 2** favours Leech Seed, Focus Energy, Reflect, Light Screen, Substitute and all stat-raising or stat-lowering moves. The turn counter restarts when a fainted Pokémon is replaced, but not when the AI switches.

**Layer 4** subtracts 1 from sleep, poison, paralysis and confusion moves, subtracts 1 from healing below half HP, and subtracts 2 from Dream Eater if the player is asleep.

(`engine/battle/trainer_ai.asm`, `AIMoveChoiceModification1` to `4`)

#### Layers by trainer class

Only classes that changed are listed (`data/trainers/move_choices.asm`).

| Class | Original | Legacy |
|---|---|---|
| Youngster, Cue Ball | none | 1 |
| Prof. Oak, Rival (final), Lance | 1, 3 | 1, 2, 3, 4 |
| Lorelei | 1, 2, 3 | 1, 2, 3, 4 |
| Bruno, Agatha | 1 | 1, 2, 3, 4 |
| Misty, Erika, Koga | 1, 3 | 1, 3, 4 |
| Sabrina | 1 | 1, 3, 4 |
| Lt. Surge, Blaine | 1 | 1, 2, 3 |
| Giovanni | 1, 3 | 1, 2, 3 |
| Smith, Craig, Weebra, Joy, Jenny | new | 1, 2, 3, 4 |
| Janine | new | 1, 3, 4 |

#### Items and switching

| Trainer | Original | Legacy |
|---|---|---|
| Gym leaders, Giovanni, Elite Four, Rival (second and final) | Use healing items, X items or Guard Spec.; Agatha may switch | No items, no switching |
| Blackbelt | May use X Attack | Nothing |
| Juggler | 25% chance to switch | Unchanged |
| Cooltrainer M | 25% chance of X Attack | See below |
| Cooltrainer F | Potion below 1/10 HP, switch below 1/5 HP | See below |

Both Cooltrainers now act on 25% of turns: Hyper Potion below 1/10 HP, otherwise switch if not at full HP and another Pokémon is able to fight. The limit per Pokémon is 2 uses for the male class and 1 for the female class. A commit message says "1 hyper potion", which is not true for the male class.

The AI can no longer use an item or switch while it is recharging, charging, thrashing, trapping or invulnerable. Bide and Rage no longer block it. (`TrainerAI`; `data/trainers/ai_pointers.asm`)

#### AI code that is present but has no effect

- **Predicting the player:** the logic that reacts to the player switching or curing a status reads `wAIMoveSpamAvoider` and `wAITargetMonStatus`, which nothing sets. As written it never triggers.
- **Mirror Move:** it depends on `wPlayerLastSelectedMove`, which is also never set, so layer 1 always discourages it.
- **Priority moves when slower:** described in a comment, not implemented.
- **Full Heal and Full Restore:** the routines were improved, but no active trainer uses them.

### Trainers in battle

- **New classes:** Smith, Craig, Weebra, Janine, Joy and Jenny. Two unused classes (Unused Juggler, Chief) were removed and later classes were renumbered. (`constants/trainer_constants.asm`)
- **Pictures:** Smith and Craig share one picture (`chris.png`). Weebra uses `kris.png`. Janine, Joy and Jenny have their own.
- **Prize money base:** 9900 for Smith, Craig, Weebra, Joy and Jenny; 3500 for Janine. Every trainer battle pays at least ¥5000 (local tweak, see Part 6).
- **Nicknames:** Craig's team has fixed names. The first five match species names; the sixth is FURBALL. (`engine/battle/core.asm`, `LoadEnemyMonData`)
- **Music:** Lorelei, Bruno and Agatha now use the gym leader theme, as Lance already did. Prof. Oak uses the final battle theme. (`audio/play_battle_music.asm`)

### Moving around

#### Speed

| Movement | Original | Legacy |
|---|---|---|
| Walking | 1x | 1x |
| Holding B | 1x | 2x (running) |
| Surfing | 1x | 2x, always |
| Bicycle | 2x | 4x |

There is no item to find, and running also works indoors. It is disabled during a ledge jump and for the next tile. The player's animation speeds up and Pikachu keeps pace. (`home/overworld.asm`; `engine/overworld/movement.asm`; `engine/pikachu/pikachu_follow.asm`)

#### Field moves by pressing A

| Move | How it works | Needs |
|---|---|---|
| Surf | Face water: "The water is calm. Would you like to SURF?" | A party Pokémon with Surf, Soul Badge |
| Cut | Face a tree: "This tree can be CUT!", then a yes/no question | A party Pokémon with Cut, Cascade Badge |
| Strength | Talk to a boulder: it activates at once, with no question | A party Pokémon with Strength, Rainbow Badge |

The Cut message appears even if you cannot use Cut. Flash and Fly have no shortcut. The party menu still works for all of them. (`engine/overworld/field_moves.asm`, `TryFieldMove`; `home/overworld_text.asm`, `BoulderText`)

#### Ledges

- You cannot jump if the landing tile is blocked (`engine/overworld/ledges.asm`, `.checkCollision`).
- There are no random encounters for three steps after a jump (`engine/overworld/player_animations.asm`, `_HandleMidJump`).

#### Repel

When a Repel runs out and you have another of the same kind, the game asks "Use another?" and uses one from the bag. (`home/text_script.asm`, `DisplayRepelWoreOffText`)

#### Fishing

The Old Rod always caught a level 5 Magikarp. It now bites about 1 time in 3 and catches Goldeen or Poliwag, both level 5, with equal chance. (`engine/items/item_effects.asm`; `data/wild/old_rod.asm`)

#### Pokémon Center

The full dialogue, including the yes/no question, plays until your first completed heal. After that the nurse heals without asking. One delay went from 64 to 34 frames. (`engine/events/pokecenter.asm`)

#### Playing with no Pokémon

With an empty party there are no wild encounters, trainers do not start battles, and the Pokémon Center says "You don't have any #MON!". The original has none of these checks. (`engine/battle/wild_encounters.asm`; `home/trainers.asm`)

#### Other overworld changes and fixes

| Change | Location |
|---|---|
| Spinner tiles animate faster and have new graphics | `engine/overworld/spinners.asm` |
| Victory Road boulder switches play a sound | `engine/overworld/push_boulder.asm` |
| Vermilion Gym: a wrong second can no longer resets the puzzle here, and the second can is chosen from the intended list | `engine/events/hidden_objects/vermilion_gym_trash.asm`, `vermilion_gym_trash2.asm` |
| Hidden 40-coin spots give 40 coins; the original gave 20 | `engine/events/hidden_items.asm` |
| The found-item jingle is no longer cut off by a music fade | `engine/events/hidden_items.asm` |
| Cut trees are re-read from video memory, which the commit describes as a fix for a tree that could return and block the player | `engine/overworld/player_state.asm`, `ReadTileFromVram` |
| Walking past a map edge with no connection no longer loads a bad map | `home/overworld.asm`, `CheckMapConnections` |
| A trainer's second end-of-battle text is now read | `home/trainers.asm`, `ReadTrainerHeaderInfo` |
| The cry plays when the picture appears at the Route 15 binoculars; fossils have no cry | `engine/events/hidden_objects/museum_fossils2.asm`, `route_15_binoculars.asm` |
| Slot machine wheels 1 and 2 stop early when intended | `engine/slots/slot_machine.asm` |

Overworld poison damage is unchanged.

### Items, bag and PC

- **Bag size:** 59 different items instead of 20. The PC still holds 50. (`constants/menu_constants.asm`)
- **Sorting:** automatic, in the bag and in the PC (local tweak, see Part 6). V1.0.10 sorted the bag by category when START was pressed; that option is gone, and so is the original SELECT swap of two items.
- **Descriptions:** the item menu is now USE / INFO / TOSS, and INFO describes the item. The Bicycle opens this menu too. (`engine/menus/item_descriptions.asm`)
- **Quantities:** Left and Right change the amount by 10. (`home/list_menu.asm`, `DisplayChooseQuantityMenu`)
- **TM and HM names:** the move is part of the name, for example "TM13 ICEBEAM". (`text/tmhm_names.asm`)
- **TMs:** still single-use.
- **HMs:** cannot be stored in the PC. (`engine/menus/players_pc.asm`)
- **Max Ether and Max Elixir:** fixed for moves that have had PP Ups. (`engine/items/item_effects.asm`)
- **Card Key:** its own use routine, which did not work, was removed. Doors still open by interacting with them.

### Menus and screens

#### Pokédex

- **MOVE replaces PRNT.** It lists level-up moves, then TM and HM moves, five per page. Pokédex printing can no longer be reached.
- **AREA shows more.** It adds fishing spots, and a fixed list of gift, trade, fossil, Game Corner and static encounters.

(`engine/menus/pokedex.asm`; `engine/items/item_effects.asm`, `AddStaticEncounters`; `data/wild/super_rod.asm`, `CheckMapForFishingMon`)

#### Status screen

Hold SELECT while the stats are drawn to see Stat Experience, or START to see DVs, including HP. (`engine/pokemon/status_screen.asm`)

#### Saving

The "Would you like to SAVE?" question and the "Now saving" message are gone, and the delays are shorter. The warning about overwriting a different save file remains. (`engine/menus/save.asm`)

#### Other screens

- Each of the 151 species has its own party icon. The original shares a small set. (`data/pokemon/menu_icons.asm`; `engine/gfx/mon_icons.asm`)
- The move menu in battle has a "PP" label.
- The Trainer Card and Hall of Fame show the chosen character. (`engine/menus/start_sub_menus.asm`; `engine/movie/hall_of_fame.asm`)
- The options menu is unchanged.

### New game and intro

Oak's speech now starts with two questions (`engine/movie/oak_speech/oak_speech.asm`, `OakSpeech`):

1. **Difficulty.** Each mode has a short description and a yes/no confirmation; "no" returns to the choice. Hard is described as "Set mode, no items in battle, gym level caps."
2. **Boy or girl.** This changes the intro, walking, cycling, fishing, battle, Trainer Card and Hall of Fame pictures. It is stored in `wPlayerGender`.

| Character | Preset names |
|---|---|
| Boy | YELLOW, ASH, JACK (unchanged) |
| Girl | GREEN, LEAF, AMANDA |
| Rival | BLUE, GARY, JOHN (unchanged) |

### Graphics and sound

- **Back sprites:** 142 files in `gfx/pokemon/back/` are new or changed.
- **Front sprites:** Jynx, Ninetales and Porygon changed.
- **Overworld sprites:** 40 files in `gfx/sprites/`, mostly new: gym leaders, Pokémon, and the female player.
- **Party icons:** 153 images in `gfx/icons/`. Four shared icons (bug, plant, quadruped, snake) were deleted.
- **Other images:** title logo, main font, battle HUD, spinners and fishing rod.
- **Palette:** the Seafoam Islands use a cyan palette instead of the cave palette. (`engine/gfx/palettes.asm`)
- **Audio fix:** a pitch-slide calculation in `audio/engine_1.asm` is corrected. The other three audio engines are unchanged.

### Saves, linking and printing

#### Original Yellow saves are not compatible

This comes from comparing the save layouts, not from a test. The larger bag takes 78 extra bytes. Legacy removed 78 unused bytes further on, so the saved data has the same total size.

- The checksum still passes, so the game would accept an original save without a warning.
- Everything between the bag and `wDifficulty` is 78 bytes out of place: money, rival name, options, badges, Trainer ID, current map, coins and script progress.
- The party, boxes and Pokédex are stored before or outside that range, so their positions match.

The result would be a broken game, not a clean import. (`ram/wram.asm`; `engine/menus/save.asm`)

#### Link play

The link code in `engine/link/` is unchanged, and so is the structure of a Pokémon. Battle rules are different, so battles against an original game, or between a Normal and a Hard player, could fall out of step. Not tested.

#### Printing, minigame and debug

The printer, Surfing Pikachu minigame and debug code are unchanged, apart from the lost Pokédex print option. In this clone the PRINT BOX entry of Bill's PC is replaced by SORT BOXES (local tweak, see Part 6).

### Technical changes

#### RAM

Most new variables use bytes that were free. Notable ones in `ram/wram.asm`:

| Purpose | Variables |
|---|---|
| Saved game state | `wDifficulty`, `wPlayerGender`, `wGameStage` |
| Level-up and Daycare | `wTempLevelStore`, `wMaxDaycareLevel` |
| Move lists | `wMoveBuffer` / `wRelearnableMoves` (164 bytes), `wMoveListCounter` |
| Experience bar | `wEXPBar...` |
| AI | `wAIMoveSpamAvoider`, `wAITargetMonStatus`, `wAITargetMonType1`, `wAITargetMonType2`, `wPlayerLastSelectedMove` |
| Overworld | `wRepelType`, `wRepelTypeSteps`, `wNoSprintSteps`, `wBoulderSFXCheck`, `wTempColCoords` |
| Map scripts | `wRoute1CurScript`, `wFuchsiaPokecenterCurScript` |

`hstemp` in `ram/hram.asm` holds the stack pointer during fast tile copies.

#### ROM layout (`layout.link`, `main.asm`)

- Bank $3B was empty. It now holds "Battle Engine 10", "Trainer Pics 3" and "NPC Sprites 3".
- New sections: "Engine Spillover", "Trainer Pics 1" to "3" (replacing "Pics 6"), "NPC Sprites 4" to "6", "Mon Icons 1" and "2".
- Far calls use `rst` instead of `call`, which saves space at every call. (`macros/farcall.asm`; `home/header.asm`)
- Mart data and the water and flower animations moved out of the home bank. (`home.asm`; `home/vcopy.asm`; `engine/gfx/animated_tiles_code.asm`)

#### Constants

- New entries in `constants/`: `event_constants.asm`, `hide_show_constants.asm`, `sprite_constants.asm` (37 new), `icon_constants.asm`, `credits_constants.asm`, `trainer_constants.asm` and `menu_constants.asm`.
- TM04 is Flamethrower instead of Whirlwind (`constants/item_constants.asm`).
- The unused trade `TRADE_FOR_MARTY` became `TRADE_FOR_LOLA` (`constants/script_constants.asm`).

### Changed only in code, no gameplay effect

| Change | Location |
|---|---|
| Unused functions removed: `OverwritewMoves`, `GetwMoves`, `WideYesNoChoice` | `home/pokemon.asm`, `home/yes_no.asm` |
| Japanese leftovers removed: "used move" grammar variants, accent marks on the naming screen, blank leader names | `engine/battle/core.asm`, `engine/menus/naming_screen.asm`, `engine/menus/draw_badges.asm`, `gfx/trainer_card.asm` |
| `SaveTrainerName` moved to the home bank; its old file is no longer included | `home/trainers.asm`, `engine/battle/save_trainer_name.asm` |
| Name lookup rewritten for the new TM and HM names | `home/names.asm`, `home/names2.asm`, `constants/list_constants.asm` |
| Bold "P" tile moved into the battle font | `constants/charmap.asm`, `gfx/font/font_battle_extra.png` |
| Trade animation, party menu and title screen adjusted for the new icons and palettes | `engine/movie/trade.asm`, `engine/menus/party_menu.asm`, `engine/movie/title.asm` |
| Small visual timing and tile fixes | `engine/battle/animations.asm`, `engine/menus/main_menu.asm` |
| Prize window numbering follows a changed text order | `engine/events/prize_menu.asm` |
| Starter Pokédex entry resets the move page counter | `engine/events/starter_dex.asm` |
| TM move list helper for the Pokédex | `engine/items/tms.asm` |
| Cut gained a second entry point for the A-button shortcut | `engine/overworld/cut.asm`, `engine/overworld/field_move_messages.asm` |
| New picture and tile includes | `gfx/pics.asm`, `gfx/player.asm`, `gfx/fishing.asm`, `gfx/font.asm`, `gfx/sprites.asm`, `home/load_font.asm` |
| Battle start stores party levels that nothing reads, and picks the trainer picture bank by class | `engine/battle/init_battle.asm` |
| Name lists for the intro | `engine/movie/oak_speech/oak_speech2.asm` |
| File permissions only | scripts in `tools/` |

`Makefile`, `vc/` and `roms.sha1` are identical to the original.

## Part 2: World, events and postgame

`wGameStage` is 0 until the player first enters the Hall of Fame, then 1. "After the game" below means it is 1. `HS_*` names are the show/hide flags of map objects.

### Summary of what changes in the world

| Area | Change |
|---|---|
| Postgame | New. Entering the Hall of Fame sets `wGameStage=1`, which unlocks rematches with the Elite Four and Champion, seven gym leaders, Joy and Jenny, a post-game Oak and a post-game shop clerk. |
| New special trainers | Oak (Route 1 and Pokemon Mansion 2F), Mew (Mansion B1F), Smith (Cerulean Cave B1F), Craig (Power Plant), Weebra (Seafoam B4F), Janine (Fuchsia Gym), Joy and Jenny (postgame), four extra Victory Road 1F trainers. |
| Gifts and trades | Fuchsia fossil gift, new trade LOLA, higher gift levels, free Exp. All, rods moved, S.S. Anne cash gift. |
| New services | Move Relearner and Move Deleter (Cinnabar Lab), coin seller (Game Corner prize room), post-game TM shop (Indigo Plateau; in this clone that clerk sells the general item list instead, see Part 6). |
| Gyms | First fights scale with badge count in Erika, Koga and Sabrina. Rematches in seven gyms. |
| Quality of life | Forced walks run, soft-lock fixes, Daycare level cap in Hard mode, boulder switch sound, faster spinners. |
| Text | Most NPC and sign text rewritten to describe Legacy mechanics, DRUG STORE renamed POWER ZONE, new credits. |
| Not changed | Map headers, connections, warps, tilesets, music assignments, town map and every other `.blk` file. The only map-data change is one block in `maps/FuchsiaCity.blk`. |

### Player-visible content by topic

#### The postgame (`wGameStage`)

Entering the Hall of Fame runs `HallOfFameResetEventsAndSaveScript` in `scripts/HallOfFame.asm`. The original only saves and shows credits. Legacy additionally does the following, in this order of effect:

1. Sets `wGameStage` to 1.
2. Runs `ResetEventRange INDIGO_PLATEAU_EVENTS_START, INDIGO_PLATEAU_EVENTS_END`. This range includes the Elite Four room trainer events (including the new `EVENT_BEAT_*_ROOM_TRAINER_1` events), `EVENT_BEAT_LANCE` and `EVENT_BEAT_CHAMPION_RIVAL`. So the Elite Four and Champion fight again after every Hall of Fame entry.
3. Hides `HS_OAKS_LAB_OAK_1`, `HS_CHAMPIONS_ROOM_OAK` and `HS_CERULEAN_CAVE_GUY`.
4. Shows `HS_ROUTE_1_OAK` and `HS_INDIGO_PLATEU_LOBBY_CLERK_HS` (the post-game shop clerk).
5. Swaps Lorelei, Bruno, Agatha and Lance for their `*_REMATCH` objects.
6. Shows the Jolteon, Flareon or Vaporeon object in the Champions Room according to `wRivalStarter`.
7. Uses the new text `_HallOfFameRematchOakText` for the rematch Oak.

Every place that reads `wGameStage` (checked with grep over the Legacy tree):

| Place | File | Effect |
|---|---|---|
| Lorelei, Bruno, Agatha, Lance, Champions rooms | `scripts/LoreleisRoom.asm`, `BrunosRoom.asm`, `AgathasRoom.asm`, `LancesRoom.asm`, `ChampionsRoom.asm` | Rematch objects, rematch parties, exit logic |
| Gyms: Pewter, Cerulean, Vermilion, Celadon, Fuchsia, Saffron, Cinnabar | `scripts/PewterGym.asm`, `CeruleanGym.asm`, `VermilionGym.asm`, `CeladonGym.asm`, `FuchsiaGym.asm`, `SaffronGym.asm`, `CinnabarGym.asm` | Leader rematch offer |
| Vermilion City | `scripts/VermilionCity_2.asm` | Jenny battle |
| Fuchsia Pokecenter | `scripts/FuchsiaPokecenter.asm` | Joy battle |
| Red's House 1F | `scripts/RedsHouse1F_2.asm` | Mom congratulates the champion |
| Daycare | `scripts/Daycare.asm` | Removes the Hard-mode level cap |
| Engine | `engine/battle/core.asm`, `engine/battle/experience.asm`, `engine/items/item_effects.asm` | Level-cap behaviour (see engine section) |

There is no Viridian Gym (Giovanni) rematch. `scripts/ViridianGym.asm` does not read `wGameStage`.

#### Elite Four and Champion rematches

Original: one fight each, never repeated.

Legacy: each Elite Four room holds a second object at the same coordinates with a stronger party. The first object is hidden and the rematch object shown by the Hall of Fame script. Each rematch has its own event (`EVENT_BEAT_<X>_ROOM_TRAINER_1`) so it can be fought once per Hall of Fame entry. The exit-block logic switches to the `_TRAINER_1` event after the game, and the "do not run away" forced walk uses `D_UP | B_BUTTON`.

| Room | Object | Class and party | Position | Rematch team (levels, species) |
|---|---|---|---|---|
| Lorelei | `LORELEISROOM_LORELEI_REMATCH` | `OPP_LORELEI`, 2 | (5,2) | 70-72: Wigglytuff, Starmie, Cloyster, Omastar, Exeggutor, Lapras |
| Bruno | `BRUNOSROOM_BRUNO_REMATCH` | `OPP_BRUNO`, 2 | (5,2) | 70-73: Clefable, Muk, Slowbro, Hitmonlee, Rhydon, Machamp |
| Agatha | `AGATHASROOM_AGATHA_REMATCH` | `OPP_AGATHA`, 2 | (5,2) | 71-73: Jynx, Gyarados, Alakazam, Venusaur, Arbok, Gengar |
| Lance | `LANCESROOM_LANCE_REMATCH` | `OPP_LANCE`, 2 | (6,1) | 72-75: Arcanine, Electabuzz, Snorlax, Charizard, Kangaskhan, Dragonite |
| Champion (rival) | in `scripts/ChampionsRoom.asm` | `OPP_RIVAL3`, `wTrainerNo`=4 | n/a | 74-77: Alakazam, Machamp, Gyarados, Pidgeot, Exeggutor, Arcanine |

Parties are in `data/trainers/parties.asm` (Part 3). The hide/show rows are in `data/maps/hide_show_data.asm` (`LoreleisRoomHS`, `BrunosRoomHS`, `AgathasRoomHS`, `LancesRoomHS`, `ChampionsRoomHS`) and match the constant order.

Champions Room (`scripts/ChampionsRoom.asm`):

- The rematch uses new rival and Oak texts. Oak (`HS_CHAMPIONS_ROOM_OAK`) is hidden by the Hall of Fame script and the rematch dialogue is `_HallOfFameRematchOakText`.
- A fourth Eevee evolution NPC stands at (5,2): Jolteon, Flareon or Vaporeon, only the one that matches the rival's starter (`wRivalStarter`), shown by the Hall of Fame script. It is only scenery.
- The rematch does not set `EVENT_BEAT_CHAMPION_RIVAL` (the original victory event). Music for the rematch is covered in Part 1.

#### Gym leaders: rematches and badge scaling

The full teams are in Part 3 under "Bosses".

**Rematches.** Original: none. Legacy: once `wGameStage` is 1 and the leader is already beaten, talking to the leader asks yes/no. Yes starts a rematch battle with no TM and a post-battle text. No prints `_GymRematchRefusedText`.

| Gym | Script | `wTrainerNo` of the rematch | Notes |
|---|---|---|---|
| Pewter (Brock) | `scripts/PewterGym.asm` | 2 | 64-65: Omastar, Onix, Kabutops, Golem, Ninetales, Aerodactyl |
| Cerulean (Misty) | `scripts/CeruleanGym.asm` | 2 | |
| Vermilion (Surge) | `scripts/VermilionGym.asm` | 2 | |
| Celadon (Erika) | `scripts/CeladonGym.asm` | 4 | |
| Fuchsia (Koga) | `scripts/FuchsiaGym.asm` | 3 | |
| Saffron (Sabrina) | `scripts/SaffronGym.asm` | 3 | |
| Cinnabar (Blaine) | `scripts/CinnabarGym.asm`, `CinnabarGymStartRematchScript` | 2 | |

**Badge scaling of the first fight.** `GetBadgesObtained` writes the count to `wNumSetBits` and the leader script chooses the party:

| Leader | Rule | Party and level range |
|---|---|---|
| Erika | fewer than 4 badges | party 1, levels 31-35 |
| Erika | exactly 4 badges | party 2, levels 41-43 |
| Erika | 5 or more badges | party 3, levels 48-50 |
| Koga | 5 or more badges | party 2, levels 48-50 |
| Koga | fewer than 5 | party 1, levels 41-43 |
| Sabrina | 5 or more badges | party 1, the strong 48-50 team |
| Sabrina | fewer than 5 | party 2, levels 42-43 |

Sabrina's two parties are in the reverse order of Koga's. This is intentional in the code (the script picks the number explicitly) but easy to misread when editing parties.

Other gym changes:

- Fuchsia Gym: a new trainer, Janine, at (1,12), `SPRITE_JANINE`, `OPP_JANINE` party 1, sight range 4, level 40: Golbat, Venomoth, Nidoqueen. She replaces the original Rocker/Juggler 8 object.
- Viridian Gym: Giovanni's first fight plays `MUSIC_YELLOW_UNUSED_SONG` before his battle text.
- Vermilion Gym: the trash-can text no longer says the locks were reset (see "Vermilion City trash-can puzzle").
- Cinnabar Gym: super nerds 1, 2, 4, 5, 6 and 7 now use one Pikachu movement branch after a wrong quiz answer (`CinnabarGymDefaultScript`). The original only handled super nerd 3.
- Gym leaders have their own overworld sprites (Brock, Misty, Surge, Erika, Sabrina, Blaine, Koga, Janine). Gym guide texts now describe each leader's team.

#### Special trainers and static encounters

| Who | Where and position | Class, party | Condition to appear | Event | Team |
|---|---|---|---|---|---|
| Oak (Route 1) | Route 1 (10,25), facing right | `OPP_PROF_OAK`, 1 | Hidden until the Hall of Fame (`HS_ROUTE_1_OAK`) | `EVENT_BEAT_ROUTE_1_OAK` | Tauros 69, Charizard 70, Venusaur 70, Blastoise 70, Snorlax 69, Nidoking 70 |
| Oak (Mansion) | Pokemon Mansion 2F (17,2), facing right | `OPP_PROF_OAK`, 8 in the object, `wTrainerNo=2` set by the script | Oak's Lab Oak text: Pokedex owned count at least 150 and the fight not yet won | `EVENT_BEAT_POKEMONMANSION2F_OAK` | 77-81: Tauros, Zapdos, Articuno, Moltres, Snorlax, Nidoking |
| Mew | Pokemon Mansion B1F (4,12) | `MEW` level 70 (`MewTrainerHeader`) | Shown after Mansion Oak is beaten (`HS_POKEMON_MANSION_B1F_MEW`) | `EVENT_BEAT_MEW` | Mew level 70, plays its cry text |
| Smith | Cerulean Cave B1F (24,2), facing left, sight 5 | `OPP_SMITH`, 1 | Always present | `EVENT_BEAT_SMITH` | Level 65: Aerodactyl, Gengar, Tentacruel, Alakazam, Tauros, Starmie |
| Craig | Power Plant (2,5), facing right | `OPP_CRAIG`, 1 | Always present | `EVENT_BEAT_CRAIG` | Level 55: Jolteon, Aerodactyl, Exeggutor, Snorlax, Cloyster, Arcanine |
| Weebra | Seafoam Islands B4F (7,2), facing down | `OPP_WEEBRA`, 1 | Always present | `EVENT_BEAT_WEEBRA` | Level 55: Snorlax, Gengar, Charizard, Vaporeon, Onix, Machamp |
| Janine | Fuchsia Gym (1,12) | `OPP_JANINE`, 1 | Always present | normal trainer event | Level 40: Golbat, Venomoth, Nidoqueen |
| Joy | Fuchsia Pokecenter | `OPP_JOY`, 1 | After the game, after the heal | `EVENT_BEAT_NURSE_JOY` | Level 65: Kangaskhan, Snorlax, Starmie, Porygon, Exeggutor, Chansey |
| Jenny | Vermilion City (19,15) | `OPP_JENNY`, 1 | After the game, after the Squirtle gift is taken | `EVENT_BEAT_JENNY` | Level 65: Pidgeot, Blastoise, Tangela, Gengar, Parasect, Arcanine |

Details:

**Oak on Route 1** (`scripts/Route1.asm`). Hidden until the Hall of Fame. Talking to him asks yes/no. Winning sets `EVENT_BEAT_ROUTE_1_OAK`, shows `HS_OAKS_LAB_OAK_1` and hides `HS_ROUTE_1_OAK`. A loss resets the script so the fight can be repeated. Oak's Lab Oak is hidden by the Hall of Fame script so only one Oak is visible at a time.

**Oak in the Mansion** (`scripts/OaksLab.asm` for the trigger, `scripts/PokemonMansion2F.asm` for the fight). In Oak's Lab the Oak text checks the owned count (Pokedex owned must be at least `NUM_POKEMON-1`, 150). If `EVENT_BEAT_POKEMONMANSION2F_OAK` is not set, it prints `CompletedDexText`, hides `HS_OAKS_LAB_OAK_1` and shows `HS_POKEMON_MANSION_2F_OAK`. The Mansion object carries party 8 but the script sets `wTrainerNo` to 2; the party actually used is 2 (see "Possible issues noticed"). Winning sets the event, shows Oak in the Lab again, hides the Mansion Oak and shows `HS_POKEMON_MANSION_B1F_MEW`.

**Mew** (`scripts/PokemonMansionB1F.asm`, `data/maps/objects/PokemonMansionB1F.asm`). `SPRITE_MEW` at (4,12). The object is `MEW, 70` with sight range 0 in `MewTrainerHeader`, so the player must talk to it. Its text script calls `TalkToTrainer`, prints the cry text and then fights; `EVENT_BEAT_MEW` is set when the fight ends. Because `MEW` is a species and not a trainer class, `InitBattleEnemyParameters` (`home/trainers.asm`) starts a normal wild battle at level 70, as for the legendary birds, so Mew can be caught. `EndTrainerBattle` sets the event and removes the sprite after any result except a loss, so running away or defeating Mew also uses up the encounter.

**Smith** (`scripts/CeruleanCaveB1F.asm`). `SPRITE_RED`, `OPP_SMITH`, sight range 5. The text id constant is spelled `TEXT_CCERULEANCAVEB1F_SMITH`. The spelling is used consistently, so it resolves.

**Craig** (`scripts/PowerPlant.asm`). A normal trainer fight. His text says the winner gets "the bird" (Zapdos), but no script gives anything for beating him. The Zapdos object is unchanged (level 50 at (4,9)).

**Weebra** (`scripts/SeafoamIslandsB4F.asm`). After the fight he walks three tiles right if the player stands at (7,2) or (7,3) (`WeebraFightCheckCoords`). The post-battle logic is script index `SCRIPT_SEAFOAMISLANDSB4F_WEEBRA_POST_BATTLE` (`WeebraPostBattleScript`). A loss kicks the player out and the fight can be repeated. Once beaten, he also offers a rematch (local tweak "Trainer rematches", Part 6).

**Joy** (`scripts/FuchsiaPokecenter.asm`). After the game, after healing, Joy asks for a battle. A new `wFuchsiaPokecenterCurScript` is used; script 1 is `JoyPostBattleScript`. The fight can be repeated.

**Jenny** (`scripts/VermilionCity_2.asm`). After the Squirtle gift (`EVENT_GOT_SQUIRTLE_FROM_OFFICER_JENNY`) and after the game, she offers a battle every time (`SCRIPT_VERMILIONCITY_JENNY_POST_BATTLE`). The gift Squirtle is now level 15 (original: 10).

**Victory Road 1F** (`data/maps/objects/VictoryRoad1F.asm`, `scripts/VictoryRoad1F.asm`). Four new trainers, events `EVENT_BEAT_VICTORY_ROAD_1_TRAINER_2` to `_5`:

| Trainer | Position | Facing | Class, party |
|---|---|---|---|
| Bug Catcher | (6,10) | down | `OPP_BUG_CATCHER`, 16 |
| Beauty | (12,12) | up | `OPP_BEAUTY`, 16 |
| Burglar | (15,5) | left | `OPP_BURGLAR`, 10 |
| Blackbelt (Hiker sprite) | (19,8) | up | `OPP_BLACKBELT`, 9 |

**Victory Road 2F** (`data/maps/objects/VictoryRoad2F.asm`). Existing trainers changed class: the Hiker moves from `OPP_BLACKBELT` 9 to `OPP_HIKER` 15; Super Nerd 1 becomes a Juggler (`OPP_JUGGLER` 2, rocker sprite); Cooltrainer M becomes a Tamer (`OPP_TAMER` 5, rocker sprite); Super Nerd 2 becomes a Pokemaniac (`OPP_POKEMANIAC` 6); Super Nerd 3 becomes a Juggler (`OPP_JUGGLER` 5, rocker sprite). Their texts are rewritten, some with hints (for example about boulders).

**Rock Tunnel** (`data/maps/objects/RockTunnel1F.asm`, `RockTunnelB1F.asm`). Sight ranges only: 1F Pokemaniac range reduced by 1, B1F Cooltrainer F1 reduced by 1 (4 to 3) and B1F Pokemaniac 3 (3 to 2). No parties or classes changed in these objects.

#### Gifts, trades, services and the economy of events

**Pokemon gifts**

| Gift | Original | Legacy | File |
|---|---|---|---|
| Squirtle (Jenny) | Lv 10 | Lv 15 | `scripts/VermilionCity_2.asm` |
| Charmander (Route 24) | Lv 10 | Lv 13, new "weak" dialogue | `scripts/Route24.asm` |
| Lapras (Silph Co 7F) | Lv 15 | Lv 35 | `scripts/SilphCo7F.asm` |
| Revived fossil (Cinnabar Lab) | Lv 30 | Lv 40 | `scripts/CinnabarLabFossilRoom.asm` |
| Fossil mon (Fuchsia Good Rod house) | Good Rod | Level 10 Omanyte (if `EVENT_GOT_DOME_FOSSIL`) else Kabuto | `scripts/FuchsiaGoodRodHouse.asm` |
| Unchanged | Eevee Lv 25, Bulbasaur Lv 10, Magikarp Lv 5 | same | |

**Fuchsia fossil gift.** The old man in the Fuchsia Good Rod house no longer gives the Good Rod. If `EVENT_GOT_FUCHSIA_FOSSIL_GIFT` is not set he asks yes/no and calls `GivePokemon` for a level 10 Omanyte (when the player has `EVENT_GOT_DOME_FOSSIL`) or Kabuto. If `GivePokemon` fails (box full), nothing is set and he asks again later. His speech `_FuchsiaGoodRodHouseFishingGuruReceivedGiftText` is never printed (see issues).

**Rods.** Old Rod: now given by a new Fishing Guru in the Viridian Mart at (7,2) facing left (`scripts/ViridianMart.asm`, `ViridianCityFishingGuruText`, `TEXT_VIRIDIANCITY_FISHING_GURU`, flag `wd728` bit 3). Good Rod: now given in the Vermilion house that used to give the Old Rod (`scripts/VermilionOldRodHouse.asm`, `wd728` bit 4, texts `_VermilionGoodRodHouse*`). Super Rod is unchanged.

**Mr. Mime (scenery, not a gift).** `CeladonGymReceiveTM21` shows `HS_REDS_HOUSE_2F_MR_MIME` the first time Erika is beaten. The object sits in Red's House 1F at (1,2), facing down, text `_RedsHouse1FMrMimeText`. The hide/show constant and table row match.

**Oak's aide, Route 15 Gate 2F.** The Exp. All is now free with no owned-count requirement. Original: needed 50 owned.

**S.S. Anne.** `scripts/SSAnneBow.asm`: a Super Nerd at (11,2) facing down gives 500 yen once (`EVENT_SS_ANNE_PARTOFTHEGAME`, "It's part of the game!"). `wAmountMoneyWon` byte 0 is not cleared (see issues).

**In-game trade LOLA.** `scripts/SaffronPidgeyHouse.asm`: a Gambler at (7,5) facing left (`SaffronPidgeyHouseGamblerText`) calls `DoInGameTradeDialogue` with `TRADE_FOR_LOLA`. In `data/events/trades.asm` the row is `db POLIWHIRL, JYNX, TRADE_DIALOGSET_EVOLUTION, "LOLA@@@@@@@"`. It replaces the unused MARTY slot (`TRADE_FOR_MARTY` in `constants/script_constants.asm`, was marked unused). The table header says "give mon, get mon", so the player gives a Poliwhirl and gets a Jynx.

**Game Corner prizes** (`data/events/prizes.asm`, `data/events/prize_mon_levels.asm`; see also Part 3):

| Slot | Original | Legacy |
|---|---|---|
| Mon 1 | Abra 230 (Lv 15) | Abra 230 (Lv 15) |
| Mon 1 | Vulpix 1000 (Lv 18) | Seel 500 (Lv 20) |
| Mon 1 | Wigglytuff 2680 (Lv 22) | Magmar 1500 (Lv 22) |
| Mon 2 | Scyther 6500 (Lv 30) | Electabuzz 1500 (Lv 22) |
| Mon 2 | Pinsir 6500 (Lv 30) | Dratini 3000 (Lv 25) |
| Mon 2 | Porygon 9999 (Lv 26) | Porygon 4500 (Lv 30) |
| TM | Dragon Rage 3300 | 1000 |
| TM | Hyper Beam 5500 | 5000 |
| TM | Substitute 7700 | 3000 |

The pairing of slots to species follows the order in the data files; the in-menu order was not looked at on screen. The prize menu code is in Part 1.

**Coin seller** (`scripts/GameCornerPrizeRoom.asm`). A new clerk at (9,5), `SPRITE_BIKE_SHOP_CLERK`, facing left. He sells 500 coins for 11000 yen. Requirements: Coin Case in the bag, room in the case (`Has9990Coins`), 11000 yen (`hMoney` bytes 01 10 00). The player sees the text "11000 for 500 coins"; the code comments say 1000 and 50 (stale comments, see issues).

**Game Corner slot machine** (`scripts/GameCorner.asm`, `GameCornerSelectLuckySlotMachine`): a small original bug is fixed. Entering the Game Corner picks one lucky machine, numbered 1 to 31. In the original, one random value in 256 gave 0, which matches no machine, so no machine was lucky on that visit. Legacy always picks one.

**Move Relearner and Move Deleter** (Cinnabar Lab Fossil Room, `maps.asm` includes `scripts/move_relearner.asm` and `scripts/move_deleter.asm`; texts in `text/move_relearner.asm`, `text/move_deleter.asm` via "Text 9" in `text.asm`).

| Service | NPC | Cost | Rules |
|---|---|---|---|
| Move Relearner | Scientist at (3,2) facing up, `TEXT_CINNABARLABFOSSILROOM_MOVE_RELEARNER`, `MoveRelearnerText1` | 1000 yen | Needs at least 1000 yen (compared as `00 0A 00`, which works with the BCD compare); charges with `SubBCDPredef` only after `LearnMove` succeeds; prints a "no moves" text if the list is empty. The list comes from `PrepareRelearnableMoveList` through `Bankswitch`. |
| Move Deleter | Scientist at (0,2) facing up, `MoveDeleterText1` | Free | Needs at least 2 moves; `DeleteMove` shifts the remaining moves and PP up. |

Both NPCs sit in the Fossil Room, which also contains the two original scientists at (5,2) and (7,6). The Fossil Room object file adds the two new scientists; the text pointer table was extended.

**TM and item changes.** Route 4 ball (57,3): TM_WHIRLWIND becomes TM_RAZOR_WIND. Rocket Hideout B4F ball (9,4): TM_RAZOR_WIND becomes TM_FLAMETHROWER. The hide/show tables (`Route4HS`, the Rocket Hideout B4F row at `data/maps/hide_show_data.asm:76`) were updated to match. The Power Plant HP UP ball at (28,3) is commented out of both the object file and the text pointer table. TM received messages now name the move (`text/tmhm_names.asm`, for example "TM11 BBLBEAM"). In the Celadon Mart roof the `text_far` explanations for TM13, TM48 and TM49 are commented out.

**Shops.** This paragraph describes Legacy data; this clone changes the stock of most shops (see Part 6). All `script_mart` additions (Viridian, Pewter, Cerulean, Vermilion, Lavender, Celadon 2F, 4F, 5F, Fuchsia, Saffron, Cinnabar, plus the new Indigo Plateau Lobby clerks) are stock data and belong to Part 3. For reference, the Indigo Plateau Lobby has the normal clerk at (0,5) and a new post-game clerk at (0,7) facing right (`INDIGOPLATEAULOBBY_POST_GAME_CLERK`), hidden until the Hall of Fame. The post-game stock is TM_SWORDS_DANCE, TM_TOXIC, TM_HORN_DRILL, TM_BODY_SLAM, TM_DOUBLE_EDGE, TM_BLIZZARD, TM_THUNDER, TM_EARTHQUAKE, TM_FISSURE, TM_PSYCHIC_M, TM_FIRE_BLAST, TM_SKY_ATTACK, TM_EXPLOSION, PP_UP. The normal clerk sells ULTRA_BALL, HYPER_POTION, FULL_RESTORE, REVIVE, FULL_HEAL, MAX_REPEL and eight TMs (Flamethrower, Ice Beam, Submission, Mega Drain, Solarbeam, Thunderbolt, Dream Eater, Rock Slide).

**Mom.** `scripts/RedsHouse1F_2.asm`, `RedsHouse1FPrintMomText`: after the game she congratulates the player once (`EVENT_MOM_CONGRATULATE_CHAMPION`).

#### Daycare

`scripts/Daycare.asm`. In Hard mode, before the game, the Daycare experience cap depends on the badge count (new `wMaxDaycareLevel`): 0 badges 12, 1: 21, 2: 24, 3: 35, 4: 43, 5: 50, 6: 53, 7: 55, 8: 65. In Normal mode, or after the game, the cap is `MAX_LEVEL`. The same table is used by the engine rules (see Part 1).

#### Vermilion City trash-can puzzle

Original: the trash-can reset ran in the gym trash-can hidden-object code (`engine/events/hidden_objects/vermilion_gym_trash.asm`, "Reset the cans"). Legacy comments that out and instead `VermilionCity_Script` in `scripts/VermilionCity.asm`, which runs every frame in the city, and calls `ResetEvent EVENT_1ST_LOCK_OPENED` and sets `wFirstLockTrashCanIndex` to `Random & $e`. So the first-lock puzzle is re-rolled whenever the player is in the city, and keeps its state inside the gym. The matching hidden-object code in `engine/events/hidden_objects/vermilion_gym_trash.asm` had its reset commented out (`; ; Reset the cans.`), and `vermilion_gym_trash2.asm` fixes the three-can sampling bug by jumping to `.setZero`/`.setOne`. Both are engine-side (see Part 1). The trash fail text no longer says the locks were reset.

#### Dialogue that describes Legacy mechanics

Most NPC, trainer and sign texts were rewritten. The ones that tell the player about Legacy rules:

- Gym guides and trainer hints describe each leader's team (Brock: Geodude, Onix; Misty: three Pokemon with psychic moves; Surge: one Pokemon with a strong water move; Erika: Solar Beam, dual poison; Koga: poison types; Sabrina; Blaine; Giovanni's guide mentions TMs).
- Badge text: the Thunder Badge text says DEFENSE (original SPEED) and the Soul Badge says SPEED (original DEFENSE). This matches `ApplyBadgeStatBoosts` in `engine/battle/core.asm`: Boulder attack, Thunder defense, Soul speed, Volcano special.
- NPC lines state Legacy rules: running shoes, the triple bag with sorting by START (reworded by a local tweak: the bag sorts itself, see Part 6), DVs shown by holding START and pressing A on the STATS page, Poison strong vs Bug and Bug not strong vs Poison, Ghost super effective on Psychic and Ghost damage is special, CUT is Bug-type, Hyper Beam recharge skipped on a faint, stat experience, HMs can be forgotten, evolution without trading, Safari bait text, the box-full call, and habitats that moved. The mechanics themselves are in Part 1.
- Celadon "DRUG STORE" is renamed "POWER ZONE" (Mart 5F, Diner, directory).
- Route 17 Biker 5 now names ELECTRODE.
- The Safari east sign says "AREA 1". Pokedex rating texts (`text/pokedex_ratings.asm`) were rewritten.
- Rewritten trainer texts for Smith, Craig, Weebra, Joy, Jenny and Janine; the Victory Road 2F texts; Charmander's "weak" dialogue on Route 24; the Fuchsia, Cerulean and Celadon trainer tips.

#### Quality of life and bug fixes in scripts

- Forced walks now run: `| B_BUTTON` was added to the simulated joypad lists in Mt Moon B2F, Museum 1F (deny), Oak's Lab (several), Pallet Town, Cinnabar Island, Route 5, 6, 7, 8 gates, Route 16 and 18 gates, Route 22 gate, Route 23, Route 24, Seafoam B3F (current RLE), Seafoam B4F, Viridian City (three places), Vermilion City and the Elite Four rooms. The B-run feature itself is in Part 1.
- Pallet Town, `PalletTownPlayerFollowsOakScript`: if `EVENT_FOLLOWED_OAK_INTO_LAB` is not set, the player is nudged one tile left (fixes the stuck-in-wall bug).
- Oak's Lab: a `DelayFrame` before `PlayDefaultMusic` (music fix).
- Pewter City: the youngster's `hSpriteScreenXCoord` changed from `$40` to `$50`.
- Pokemon Tower 2F: the rival coordinate table terminator changed from `$0F` to `-1`.
- Pokemon Tower 6F: the Marowak ghost is level 35 (original 30).
- Victory Road 1F, 2F, 3F: the boulder switch sets `wBoulderSFXCheck`, which plays a switch sound.
- Seafoam Islands B3F: strong-current RLE movement fixed so forced movement runs.
- Cinnabar Island: the map script zeroes `wOpponentAfterWrongAnswer` on every run.
- Vermilion Dock: two background events at (20,0) and (21,0) show a truck text ("it's just a DITTO"); no actual Ditto is given.

### Map by map changes

Maps are listed alphabetically by the file stem under `scripts/` or `data/maps/objects/`. "Text" means `text/<Map>.asm` and the text pointers. Sprite changes replace a generic sprite with an individual Pokemon sprite and need the sprite set changes in `data/maps/sprite_sets.asm` (Vermilion, Celadon, Saffron and Fuchsia sets) and the sprite list in `data/sprites/sprites.asm`.

| Map | Changes |
|---|---|
| Agatha's Room | Rematch object at (5,2) (`OPP_AGATHA` party 2), `EVENT_BEAT_AGATHAS_ROOM_TRAINER_1`, hide/show rows, B-run forced walk. |
| Bill's House | Kabuto sprite for Bill's Pokemon. |
| Bruno's Room | Rematch object at (5,2), second trainer event, B-run walk. |
| Celadon City | Poliwrath individual sprite; texts rewritten; POWER ZONE rename. |
| Celadon Diner | Texts; POWER ZONE rename. |
| Celadon Gym | Erika scales by badge count (parties 1-3), rematch (party 4), `CeladonGymReceiveTM21` shows Mr. Mime. |
| Celadon Mansion 1F | Individual Meowth and Nidoran F sprites. |
| Celadon Mart 1F, 3F | Texts. |
| Celadon Mart 2F, 4F, 5F | Texts; clerk stock (Part 3). 5F renamed POWER ZONE. |
| Celadon Mart Roof | TM13, TM48, TM49 explanation texts commented out. |
| Cerulean Cave B1F | New trainer Smith at (24,2); Mewtwo individual sprite. |
| Cerulean City | Texts and tips. |
| Cerulean Gym | Rematch with Misty. |
| Cerulean Mart | Stock (Part 3). |
| Champions Room | Rival rematch (`OPP_RIVAL3` #4), new rematch texts, Oak hidden after the game, Eevee evolution NPC at (5,2), hide/show rows. |
| Cinnabar Gym | Blaine rematch (`CinnabarGymStartRematchScript`), quiz Pikachu branch for six more super nerds. |
| Cinnabar Island | B-run walk; `wOpponentAfterWrongAnswer` zeroed each run. |
| Cinnabar Lab Fossil Room | Move Relearner and Move Deleter added; revived fossil is level 40. |
| Cinnabar Mart | Stock (Part 3). |
| Copycat's House 2F | Individual Doduo sprite. |
| Daycare | Hard-mode level cap by badges (`wMaxDaycareLevel`). |
| Fuchsia City | Individual Kangaskhan, Slowpoke, Lapras sprites; Erik now `SPRITE_COOLTRAINER_M`; one block changed in `maps/FuchsiaCity.blk` (the byte 'P' replaced by 'R' in one row; what that tile looks like was not examined). |
| Fuchsia Good Rod House | Gives a level 10 fossil Pokemon instead of the Good Rod. |
| Fuchsia Gym | Janine added; Koga scales by badge count; rematch (party 3). |
| Fuchsia Mart | Stock (Part 3). |
| Fuchsia Pokecenter | Joy post-game battle. |
| Game Corner | A lucky slot machine is now always chosen (see "Game Corner slot machine"). |
| Game Corner Prize Room | Coin seller clerk at (9,5). Prize tables are in Part 3. |
| Hall of Fame | Sets `wGameStage`, postgame hide/show swaps (see "The postgame"). |
| Indigo Plateau Lobby | Post-game clerk at (0,7), hidden until the Hall of Fame; normal clerk stock changed (both replaced by the local tweak in Part 6). |
| Lance's Room | Rematch object at (6,1), `EVENT_BEAT_LANCE` reset, B-run walk. |
| Lavender Cubone House | Individual Cubone sprite. |
| Lavender Mart | Stock (Part 3). |
| Lorelei's Room | Rematch object at (5,2), second trainer event. |
| Mr. Fuji's House | Individual Psyduck and Nidorino sprites. |
| Mt Moon B2F | B-run walk. |
| Museum 1F, 2F | B-run walk on the deny script (1F); text edits. |
| Oak's Lab | Oak hidden after the game; Oak shows the completed-Pokedex text and sends the player to the Mansion; B-run walks; `DelayFrame` before music. |
| Pallet Town | Follow-Oak soft-lock fix; B-run walk. |
| Pewter City | Youngster screen X fix. |
| Pewter Gym | Brock rematch (party 2); gym guide text. |
| Pewter Mart | Stock (Part 3). |
| Pewter Nidoran House | Individual Nidoran sprite. |
| Pokemon Fan Club | Individual Seel sprite (`SPRITE_SEEL2`). |
| Pokemon Mansion 2F | Hidden Oak trainer at (17,2). |
| Pokemon Mansion B1F | Hidden Mew at (4,12). |
| Pokemon Tower 1F, 2F, 6F | Texts; 2F rival table terminator; 6F Marowak level 35. |
| Power Plant | Craig at (2,5); HP UP removed; texts. |
| Red's House 1F | Mr. Mime NPC at (1,2); Mom congratulation text (`RedsHouse1F_2.asm`). |
| Rocket Hideout B4F | Item ball changed to TM_FLAMETHROWER; hide/show row updated. |
| Rock Tunnel 1F, B1F | Sight ranges reduced. |
| Route 1 | Oak at (10,25), hidden until the Hall of Fame. |
| Route 3, 4 | Route 4 item ball is TM_RAZOR_WIND; texts. |
| Route 5, 6, 7, 8 gates | B-run walk. |
| Route 8, 9, 12 Gate 2F, 14, 17 | Trainer and sign text rewrites; Route 17 Biker 5 mentions ELECTRODE; Route 9 youngster labels swapped (see issues). |
| Route 15 Gate 2F | Oak's aide gives a free Exp. All. |
| Route 16 Fly House | Individual Fearow sprite. |
| Route 16, 18 gates | B-run walk. |
| Route 22, 22 Gate, 23 | B-run walk and text. |
| Route 24 | Charmander gift level 13 with new text; B-run walk. |
| Safari Zone East, West Rest House | Sign and text changes. |
| Saffron City | Individual Pidgeot sprite. |
| Saffron Gym | Sabrina scales by badge count; rematch (party 3). |
| Saffron Mart | Stock (Part 3). |
| Saffron Pidgey House | New Gambler at (7,5) and the LOLA trade; individual Pidgey sprite. |
| Seafoam Islands B3F | Strong-current movement fix (B-run walk). |
| Seafoam Islands B4F | Weebra at (7,2); Articuno, Moltres, Zapdos individual sprites; a dead `ret` added. |
| Silph Co 5F, 7F | Texts; Lapras gift level 35. |
| S.S. Anne 1F rooms, B1F rooms | Individual Wigglytuff and Machoke sprites; texts. |
| S.S. Anne Bow | Super Nerd at (11,2) gives 500 yen once. |
| Vermilion City | Jenny's Squirtle level 15 and the postgame fight; trash-can reset every frame; Machop individual sprite; B-run walk. |
| Vermilion Dock | Truck texts at (20,0) and (21,0). |
| Vermilion Gym | Trash-can text; Surge rematch. |
| Vermilion Mart | Stock (Part 3). |
| Vermilion Old Rod House | Now gives the Good Rod. |
| Vermilion Pidgey House | Individual Pidgey sprite. |
| Victory Road 1F | Four new trainers; boulder switch sound; B-run. |
| Victory Road 2F | Five trainers retyped and rewritten; boulder switch sound. |
| Victory Road 3F | Boulder switch sound. |
| Viridian City | Three forced-walk B-run changes; texts. |
| Viridian Forest, School House, Pokecenter | Text rewrites. |
| Viridian Gym | Giovanni's first fight plays the unused Yellow song. |
| Viridian Mart | New Fishing Guru at (7,2) gives the Old Rod; clerk stock; pre-parcel text table `const_def` changed from 4 to 5. |
| Viridian Nickname House | Individual Spearow sprite. |

### Changed only in code, no gameplay effect

| File | Change |
|---|---|
| `maps.asm`, `text.asm` | Includes for `move_deleter.asm`, `move_relearner.asm`, `tmhm_names.asm`, `item_descriptions.asm`; a new "Text 9" section; bank reshuffle. |
| `data/maps/hide_show_data.asm` | New rows and table pointers (Route1HS, RedsHouse1F, IndigoPlateauLobbyHS, PokemonMansion2F, PokemonMansionB1F, LancesRoomHS, ChampionsRoomHS, LoreleisRoomHS, BrunosRoomHS, AgathasRoomHS) and TM renames. Row order matches `constants/hide_show_constants.asm`. |
| `data/maps/sprite_sets.asm`, `data/sprites/sprites.asm` | Sprite sets updated so the new individual sprites load. |
| `data/predef_pointers.asm` | Added `TryFieldMove` (engine section). |
| `data/player_names.asm`, `data/player_names_list.asm` | Girl name list GREEN, LEAF, AMANDA (engine section). |
| `data/sgb/sgb_palettes.asm` | `PAL_GREYMON` color changed in the SGB and GBC base palettes. |
| `data/tilesets/spinner_tiles.asm` | Spinner arrows use `SpinnerArrowAnimTiles` 4-7 (faster spinners, see engine section). |
| `data/text/item_descriptions.asm` | New file for the item INFO menu (engine section). |
| `data/text/text_2.asm`, `text_3.asm`, `text_4.asm`, `text_6.asm`, `text_7.asm`, `text_8.asm`, `text_9.asm` | Burn text, de-duplicated "used"/exclamation texts, "Party gained" Exp. All text, difficulty and boy/girl text, sort text, "Use another?" Repel text, `_TemPokemonOuNao`, box-full reminder, `_TooImportantToDepositText`, save text removal. |
| `data/text_boxes.asm`, `data/yes_no_menu_strings.asm` | USE/INFO/TOSS and BOY/GIRL, NORMAL/HARD menu strings (engine section). |
| `data/credits/credits_text.asm`, `credits_order.asm`, `credits_mons.asm` | New credits (creator, developers, moderators, playtesters, tutorials, sprite artists, pret thanks), extra Pokemon on the credits roll (Pikachu, Starmie, Arcanine, Machamp, Eevee, Flareon, Bulbasaur, Alakazam, Vulpix, Porygon, Charizard, Raichu), title text "YELLOW LEGACY". |
| `data/events/prizes.asm`, `prize_mon_levels.asm`, `trades.asm` | Described above; the tables belong to Part 3. |
| `scripts/SeafoamIslandsB4F.asm` | Dead `ret` after `jp CallFunctionInTable`. |
| `scripts/PowerPlant.asm`, `data/maps/objects/PowerPlant.asm` | HP UP object and text pointer commented out. |
| `text/*.asm` | Text files that only carry the rewritten dialogue listed above. |

Verified unchanged (negative result): `data/maps/headers`, `constants/map_constants.asm`, `data/maps/songs.asm`, every `maps/*.blk` except `FuchsiaCity.blk`, `gfx/blocksets`, `gfx/tilesets`, and `data/tilesets` apart from `spinner_tiles.asm`. There are no new maps, warps, connections, tileset or music changes.

## Part 3: Data tables

Generated by script from both source trees. Only differences are listed; `old → new` marks a change. Shop stock comes from the `script_mart` lines in the map scripts, because Legacy no longer includes `data/items/marts.asm`.

### Biggest balance changes

- Base stats: 27 species gain stats (Onix 340 → 465 total, Pikachu 260 → 325, Hitmonlee 345 → 408, Farfetch'd 290 → 340, Eevee 280 → 325). None lose total stats. One notable swap: Hitmonchan Attack 105 → 50, Special 35 → 105. No type, catch rate, exp or growth rate changes.
- Level-up learnsets change for 142 of 151 species (434 moves added, 28 removed, 493 moved). Evolved forms lose their level-1 move slots and learn them by level instead (83 species).
- Kadabra, Graveler, Machoke and Haunter evolve by level (42, 38, 38, 42) instead of by trade. Poliwag evolves at 18 instead of 25.
- 112 of 165 moves change. Many get power or accuracy buffs (Solarbeam 120 → 180, Explosion 170 → 250, Selfdestruct 130 → 200, Night Shade becomes a 60-power attack). 38 status moves become type BIRD (displayed NORMAL, never affected by the type chart).
- Type chart: Ghost now hits Psychic for 2x (was 0x). Bug no longer hits Poison for 2x.
- TM04 is Flamethrower (was Whirlwind), price 1000 → 4000.
- Trainers: 302 of 396 parties change, 26 new, 1 removed; six new trainer classes; special-move table grows from 17 to 47 parties.
- Wild: 56 of the 59 wild maps change (373 slots, no encounter rate changes). 36 species become newly findable in the wild.
- Rods: Old Rod gives Goldeen or Poliwag (was Magikarp), Good Rod gives Horsea or Krabby L20 (was Goldeen or Poliwag L10), 27 of 31 Super Rod maps change.
- Shops: 13 of 15 shops change, 1 is new (Indigo Plateau post-game clerk), 1 is unchanged; X items, Dire Hit, Guard Spec move to Celadon 5F clerk 2; many TMs on sale; Repel price 350 → 10.
- Game Corner prizes: Seel, Magmar, Electabuzz, Dratini replace Vulpix, Wigglytuff, Scyther, Pinsir.

### 3.1 Base stats

Source: `data/pokemon/base_stats/*.asm` (119 files differ; 93 differ outside the TM/HM bytes). Species are in Pokédex order. Count: 93 species changed (27 stats, 0 types, 0 catch rate, 0 base exp, 0 growth rate, 83 level-1 move lists). Only changed species are shown. Level-1 moves are the starting move slots in the base stats; moves a species would otherwise know come from its level-up learnset (section 3.5).

| # | Species | HP | Atk | Def | Spd | Spc | Total | Types | Catch | Exp | Growth | Level-1 moves |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2 | IVYSAUR | 60 | 62 | 63 | 60 | 80 | 325 | GRASS/POISON | 45 | 141 | MEDIUM SLOW | TACKLE, GROWL, LEECH SEED → TACKLE, GROWL |
| 3 | VENUSAUR | 80 | 82 | 83 | 80 | 100 | 425 | GRASS/POISON | 45 | 208 | MEDIUM SLOW | TACKLE, GROWL, LEECH SEED, VINE WHIP → TACKLE, GROWL |
| 4 | CHARMANDER | 39 | 52 | 43 | 65 | 50 → 55 | 249 → 254 | FIRE | 45 | 65 | MEDIUM SLOW | SCRATCH, GROWL |
| 5 | CHARMELEON | 58 | 64 | 58 | 80 | 65 → 70 | 325 → 330 | FIRE | 45 | 142 | MEDIUM SLOW | SCRATCH, GROWL, EMBER → SCRATCH, GROWL |
| 6 | CHARIZARD | 78 | 84 | 78 | 100 | 85 → 95 | 425 → 435 | FIRE/FLYING | 45 | 209 | MEDIUM SLOW | SCRATCH, GROWL, EMBER, LEER → SCRATCH, GROWL |
| 9 | BLASTOISE | 79 | 83 | 100 | 78 | 85 | 425 | WATER | 45 | 210 | MEDIUM SLOW | TACKLE, TAIL WHIP, BUBBLE, WATER GUN → TACKLE, TAIL WHIP |
| 11 | METAPOD | 50 | 20 | 55 | 30 | 25 | 180 | BUG | 120 | 72 | MEDIUM FAST | HARDEN → TACKLE, HARDEN, STRING SHOT |
| 12 | BUTTERFREE | 60 | 45 | 50 | 70 | 80 | 305 | BUG/FLYING | 45 | 160 | MEDIUM FAST | CONFUSION → TACKLE, HARDEN, STRING SHOT |
| 14 | KAKUNA | 45 | 25 | 50 | 35 | 25 | 180 | BUG/POISON | 120 | 71 | MEDIUM FAST | HARDEN → POISON STING, STRING SHOT, HARDEN |
| 15 | BEEDRILL | 65 | 80 | 40 | 75 | 45 | 305 | BUG/POISON | 45 | 159 | MEDIUM FAST | FURY ATTACK → STRING SHOT, HARDEN, POISON STING |
| 17 | PIDGEOTTO | 63 | 60 | 55 | 71 | 50 | 299 | NORMAL/FLYING | 120 | 113 | MEDIUM SLOW | GUST, SAND-ATTACK → GUST |
| 18 | PIDGEOT | 83 | 80 | 75 | 91 | 70 | 399 | NORMAL/FLYING | 45 | 172 | MEDIUM SLOW | GUST, SAND-ATTACK, QUICK ATTACK → GUST |
| 20 | RATICATE | 55 | 81 | 60 | 97 | 50 | 343 | NORMAL | 90 | 116 | MEDIUM FAST | TACKLE, TAIL WHIP, QUICK ATTACK → TACKLE, TAIL WHIP |
| 22 | FEAROW | 65 | 90 | 65 | 100 | 61 | 381 | NORMAL/FLYING | 90 | 162 | MEDIUM FAST | PECK, GROWL, LEER → PECK, GROWL |
| 23 | EKANS | 35 | 60 | 44 | 55 | 40 | 234 | POISON | 255 | 62 | MEDIUM FAST | WRAP, LEER → LEER |
| 24 | ARBOK | 60 → 62 | 85 → 95 | 69 | 80 → 90 | 65 | 359 → 381 | POISON | 90 | 147 | MEDIUM FAST | WRAP, LEER, POISON STING → LEER |
| 25 | PIKACHU | 35 → 60 | 55 | 30 → 50 | 90 | 50 → 70 | 260 → 325 | ELECTRIC | 190 | 82 | MEDIUM FAST | THUNDERSHOCK, GROWL |
| 26 | RAICHU | 60 | 90 | 55 | 100 | 90 | 395 | ELECTRIC | 75 | 122 | MEDIUM FAST | THUNDERSHOCK, GROWL, THUNDER WAVE → THUNDERSHOCK, GROWL |
| 28 | SANDSLASH | 75 | 100 | 110 | 65 | 55 | 405 | GROUND | 90 | 163 | MEDIUM FAST | SCRATCH, SAND-ATTACK → SCRATCH |
| 31 | NIDOQUEEN | 90 | 82 | 87 | 76 | 75 | 410 | POISON/GROUND | 45 | 194 | MEDIUM SLOW | TACKLE, SCRATCH, TAIL WHIP, BODY SLAM → TACKLE, SCRATCH, DIG, BODY SLAM |
| 33 | NIDORINO | 61 | 72 | 57 | 65 | 55 | 310 | POISON | 120 | 118 | MEDIUM SLOW | LEER, TACKLE, HORN ATTACK → LEER, TACKLE |
| 34 | NIDOKING | 81 | 92 | 77 | 85 | 75 | 410 | POISON/GROUND | 45 | 195 | MEDIUM SLOW | TACKLE, HORN ATTACK, POISON STING, THRASH → TACKLE, THRASH, DIG |
| 36 | CLEFABLE | 95 | 70 | 73 | 60 | 85 → 95 | 383 → 393 | NORMAL | 25 | 129 | FAST | SING, DOUBLESLAP, MINIMIZE, METRONOME → SING, METRONOME, GROWL |
| 37 | VULPIX | 38 → 45 | 41 | 40 → 45 | 65 → 75 | 65 → 70 | 249 → 276 | FIRE | 190 | 63 | MEDIUM FAST | EMBER, TAIL WHIP |
| 38 | NINETALES | 73 | 76 | 75 | 100 | 100 | 424 | FIRE | 75 | 178 | MEDIUM FAST | EMBER, TAIL WHIP, QUICK ATTACK, ROAR → EMBER, TAIL WHIP |
| 40 | WIGGLYTUFF | 140 | 70 | 45 → 55 | 45 | 50 → 85 | 350 → 395 | NORMAL | 50 | 109 | FAST | SING, DISABLE, DEFENSE CURL, DOUBLESLAP → SING, DOUBLESLAP |
| 42 | GOLBAT | 75 | 80 | 70 | 90 → 100 | 75 | 390 → 400 | POISON/FLYING | 90 | 171 | MEDIUM FAST | LEECH LIFE, SCREECH, BITE → LEECH LIFE, SCREECH |
| 43 | ODDISH | 45 → 50 | 50 | 55 | 30 | 75 | 255 → 260 | GRASS/POISON | 255 | 78 | MEDIUM SLOW | ABSORB → TACKLE |
| 44 | GLOOM | 60 → 70 | 65 | 70 | 40 | 85 | 320 → 330 | GRASS/POISON | 120 | 132 | MEDIUM SLOW | ABSORB, POISONPOWDER, STUN SPORE → TACKLE, STUN SPORE |
| 45 | VILEPLUME | 75 → 90 | 80 | 85 | 50 | 100 | 390 → 405 | GRASS/POISON | 45 | 184 | MEDIUM SLOW | STUN SPORE, SLEEP POWDER, ACID, PETAL DANCE → TACKLE, STUN SPORE, SLEEP POWDER, ACID |
| 47 | PARASECT | 60 | 95 | 80 | 30 | 80 | 345 | BUG/GRASS | 75 | 128 | MEDIUM FAST | SCRATCH, STUN SPORE, LEECH LIFE → SCRATCH |
| 49 | VENOMOTH | 70 | 65 → 75 | 60 | 90 → 100 | 90 → 95 | 375 → 400 | BUG/POISON | 75 | 138 | MEDIUM FAST | TACKLE, DISABLE, SUPERSONIC, CONFUSION → TACKLE, DISABLE |
| 50 | DIGLETT | 10 | 55 → 70 | 25 | 95 | 45 | 230 → 245 | GROUND | 255 | 81 | MEDIUM FAST | SCRATCH |
| 51 | DUGTRIO | 35 | 80 → 90 | 50 | 120 | 70 | 355 → 365 | GROUND | 50 | 153 | MEDIUM FAST | SCRATCH, GROWL, DIG → SCRATCH |
| 53 | PERSIAN | 65 | 70 | 60 | 115 | 65 | 375 | NORMAL | 90 | 148 | MEDIUM FAST | SCRATCH, GROWL, BITE, SCREECH → SCRATCH, GROWL |
| 55 | GOLDUCK | 80 | 82 | 78 | 85 | 80 | 405 | WATER | 75 | 174 | MEDIUM FAST | SCRATCH, TAIL WHIP, DISABLE → SCRATCH |
| 57 | PRIMEAPE | 65 | 105 | 60 | 95 | 60 | 385 | FIGHTING | 75 | 149 | MEDIUM FAST | SCRATCH, LEER, LOW KICK, KARATE CHOP → SCRATCH, LEER |
| 59 | ARCANINE | 90 | 110 | 80 | 95 | 80 | 455 | FIRE | 75 | 213 | SLOW | ROAR, EMBER, LEER, TAKE DOWN → BITE, ROAR |
| 60 | POLIWAG | 40 | 50 | 40 | 90 | 40 | 260 | WATER | 255 | 77 | MEDIUM SLOW | BUBBLE → DOUBLESLAP |
| 61 | POLIWHIRL | 65 | 65 | 65 | 90 | 50 | 335 | WATER | 120 | 131 | MEDIUM SLOW | BUBBLE, HYPNOSIS, WATER GUN → BUBBLE, HYPNOSIS |
| 62 | POLIWRATH | 90 | 85 | 95 | 70 | 70 | 410 | WATER/FIGHTING | 45 | 185 | MEDIUM SLOW | HYPNOSIS, WATER GUN, DOUBLESLAP, BODY SLAM → HYPNOSIS, BODY SLAM |
| 66 | MACHOP | 70 | 80 | 50 | 35 | 35 | 270 | FIGHTING | 180 | 88 | MEDIUM SLOW | KARATE CHOP → LOW KICK |
| 68 | MACHAMP | 90 | 130 | 80 | 55 | 65 | 420 | FIGHTING | 45 | 193 | MEDIUM SLOW | KARATE CHOP, LOW KICK, LEER → KARATE CHOP, LOW KICK |
| 69 | BELLSPROUT | 50 | 75 | 35 | 40 | 70 | 270 | GRASS/POISON | 255 | 84 | MEDIUM SLOW | VINE WHIP, GROWTH → GROWTH, VINE WHIP |
| 70 | WEEPINBELL | 65 | 90 | 50 | 55 | 85 | 345 | GRASS/POISON | 120 | 151 | MEDIUM SLOW | VINE WHIP, GROWTH, WRAP → GROWTH, POISONPOWDER, VINE WHIP |
| 71 | VICTREEBEL | 80 | 105 | 65 | 70 | 100 | 420 | GRASS/POISON | 45 | 191 | MEDIUM SLOW | SLEEP POWDER, STUN SPORE, ACID, RAZOR LEAF → STUN SPORE, SLEEP POWDER, ACID, RAZOR LEAF |
| 72 | TENTACOOL | 40 | 40 | 35 | 70 | 100 | 285 | WATER/POISON | 190 | 105 | SLOW | ACID → POISON STING, BUBBLE |
| 73 | TENTACRUEL | 80 | 70 | 65 | 100 | 120 | 435 | WATER/POISON | 60 | 205 | SLOW | ACID, SUPERSONIC, WRAP → WRAP |
| 75 | GRAVELER | 55 | 95 | 115 | 35 | 45 | 345 | ROCK/GROUND | 120 | 134 | MEDIUM SLOW | TACKLE, DEFENSE CURL → TACKLE |
| 76 | GOLEM | 80 | 110 | 130 | 45 | 55 | 420 | ROCK/GROUND | 45 | 177 | MEDIUM SLOW | TACKLE, DEFENSE CURL → TACKLE |
| 77 | PONYTA | 50 | 85 | 55 | 90 → 100 | 65 | 345 → 355 | FIRE | 190 | 152 | MEDIUM FAST | EMBER |
| 78 | RAPIDASH | 65 | 100 | 70 | 105 → 115 | 80 | 420 → 430 | FIRE | 60 | 192 | MEDIUM FAST | EMBER, TAIL WHIP, STOMP, GROWL → EMBER, TAIL WHIP |
| 79 | SLOWPOKE | 90 | 65 | 65 | 15 | 40 | 275 | WATER/PSYCHIC | 190 | 99 | MEDIUM FAST | CONFUSION → TACKLE |
| 80 | SLOWBRO | 95 | 75 | 110 | 30 | 80 | 390 | WATER/PSYCHIC | 75 | 164 | MEDIUM FAST | CONFUSION, DISABLE, HEADBUTT → TACKLE, DISABLE, HEADBUTT |
| 82 | MAGNETON | 50 | 60 | 95 | 70 | 120 | 395 | ELECTRIC | 60 | 161 | MEDIUM FAST | TACKLE, SONICBOOM, THUNDERSHOCK → TACKLE |
| 83 | FARFETCH'D | 52 → 62 | 65 → 75 | 55 → 65 | 60 → 70 | 58 → 68 | 290 → 340 | NORMAL/FLYING | 45 | 94 | MEDIUM FAST | PECK, SAND-ATTACK |
| 85 | DODRIO | 60 | 110 | 70 | 100 | 60 | 400 | NORMAL/FLYING | 45 | 158 | MEDIUM FAST | PECK, GROWL, FURY ATTACK → PECK |
| 87 | DEWGONG | 90 | 70 | 80 | 70 | 95 | 405 | WATER/ICE | 75 | 176 | MEDIUM FAST | HEADBUTT, GROWL, AURORA BEAM → HEADBUTT |
| 89 | MUK | 105 | 105 | 75 | 50 | 65 → 85 | 400 → 420 | POISON | 75 | 157 | MEDIUM FAST | POUND, DISABLE, POISON GAS → POUND, DISABLE |
| 91 | CLOYSTER | 50 | 95 | 180 | 70 | 85 | 480 | WATER/ICE | 60 | 203 | SLOW | WITHDRAW, SUPERSONIC, CLAMP, AURORA BEAM → TACKLE, WITHDRAW, CLAMP, AURORA BEAM |
| 92 | GASTLY | 30 | 35 | 30 | 80 | 100 | 275 | GHOST/POISON | 190 | 95 | MEDIUM SLOW | LICK, CONFUSE RAY, NIGHT SHADE → LICK, CONFUSE RAY |
| 93 | HAUNTER | 45 | 50 | 45 | 95 | 115 | 350 | GHOST/POISON | 90 | 126 | MEDIUM SLOW | LICK, CONFUSE RAY, NIGHT SHADE → LICK, CONFUSE RAY |
| 94 | GENGAR | 60 | 65 | 60 | 110 | 130 | 425 | GHOST/POISON | 45 | 190 | MEDIUM SLOW | LICK, CONFUSE RAY, NIGHT SHADE → LICK, CONFUSE RAY |
| 95 | ONIX | 35 → 75 | 45 → 80 | 160 | 70 → 85 | 30 → 65 | 340 → 465 | ROCK/GROUND | 45 | 108 | MEDIUM FAST | TACKLE, SCREECH |
| 97 | HYPNO | 85 | 73 | 70 | 67 | 115 | 410 | PSYCHIC | 75 | 165 | MEDIUM FAST | POUND, HYPNOSIS, DISABLE, CONFUSION → POUND, HYPNOSIS |
| 99 | KINGLER | 55 | 130 | 115 | 75 | 50 | 425 | WATER | 60 | 206 | MEDIUM FAST | BUBBLE, LEER, VICEGRIP → BUBBLE, LEER |
| 101 | ELECTRODE | 60 | 50 | 70 | 140 | 80 | 400 | ELECTRIC | 60 | 150 | MEDIUM FAST | TACKLE, SCREECH, SONICBOOM → TACKLE, SCREECH |
| 105 | MAROWAK | 60 | 80 | 110 | 45 | 50 → 80 | 345 → 375 | GROUND | 75 | 124 | MEDIUM FAST | BONE CLUB, TAIL WHIP → GROWL |
| 106 | HITMONLEE | 50 → 65 | 120 | 53 → 70 | 87 → 93 | 35 → 60 | 345 → 408 | FIGHTING | 45 | 139 | MEDIUM FAST | DOUBLE KICK, MEDITATE |
| 107 | HITMONCHAN | 50 → 60 | 105 → 50 | 79 | 76 | 35 → 105 | 345 → 370 | FIGHTING | 45 | 140 | MEDIUM FAST | COMET PUNCH, AGILITY |
| 108 | LICKITUNG | 90 → 95 | 55 → 70 | 75 → 85 | 30 | 60 → 75 | 310 → 355 | NORMAL | 45 | 127 | MEDIUM FAST | WRAP, SUPERSONIC → LICK, SUPERSONIC |
| 110 | WEEZING | 65 | 90 | 120 | 60 | 85 | 420 | POISON | 60 | 173 | MEDIUM FAST | TACKLE, SMOG, SLUDGE → TACKLE, SMOG |
| 112 | RHYDON | 105 | 130 | 120 | 40 | 45 | 440 | GROUND/ROCK | 60 | 204 | SLOW | HORN ATTACK, STOMP, TAIL WHIP, FURY ATTACK → HORN ATTACK |
| 117 | SEADRA | 55 | 65 | 95 | 85 | 95 | 395 | WATER | 75 | 155 | MEDIUM FAST | BUBBLE, SMOKESCREEN → BUBBLE |
| 118 | GOLDEEN | 45 | 67 | 60 | 63 | 50 | 285 | WATER | 225 | 111 | MEDIUM FAST | PECK, TAIL WHIP → TAIL WHIP, BUBBLE |
| 119 | SEAKING | 80 | 92 | 65 | 68 | 80 | 385 | WATER | 60 | 170 | MEDIUM FAST | PECK, TAIL WHIP, SUPERSONIC → TAIL WHIP, BUBBLE |
| 121 | STARMIE | 60 | 75 | 85 | 115 | 100 | 435 | WATER/PSYCHIC | 60 | 207 | SLOW | TACKLE, WATER GUN, HARDEN → CONFUSION, SWIFT, BUBBLEBEAM |
| 122 | MR.MIME | 40 | 45 | 65 | 90 | 100 | 340 | PSYCHIC | 45 | 136 | MEDIUM FAST | CONFUSION, BARRIER → BARRIER |
| 123 | SCYTHER | 70 | 110 | 80 | 105 | 55 | 420 | BUG/FLYING | 45 | 187 | MEDIUM FAST | QUICK ATTACK → QUICK ATTACK, LEER |
| 126 | MAGMAR | 65 | 95 | 57 | 93 | 85 → 95 | 395 → 405 | FIRE | 45 | 167 | MEDIUM FAST | EMBER |
| 133 | EEVEE | 55 → 70 | 55 → 65 | 50 → 65 | 55 | 65 → 70 | 280 → 325 | NORMAL | 45 | 92 | MEDIUM FAST | TACKLE, TAIL WHIP → TACKLE |
| 134 | VAPOREON | 130 | 65 | 60 | 65 | 110 | 430 | WATER | 45 | 196 | MEDIUM FAST | TACKLE, TAIL WHIP, QUICK ATTACK, WATER GUN → TACKLE, TAIL WHIP, BUBBLE |
| 135 | JOLTEON | 65 | 65 | 60 | 130 | 110 | 430 | ELECTRIC | 45 | 197 | MEDIUM FAST | TACKLE, TAIL WHIP, QUICK ATTACK, THUNDERSHOCK → TACKLE, TAIL WHIP |
| 136 | FLAREON | 65 | 130 | 60 | 65 | 110 | 430 | FIRE | 45 | 198 | MEDIUM FAST | TACKLE, TAIL WHIP, QUICK ATTACK, EMBER → TACKLE, TAIL WHIP, EMBER |
| 137 | PORYGON | 65 → 75 | 60 → 70 | 70 | 40 | 75 → 95 | 310 → 350 | NORMAL | 45 | 130 | MEDIUM FAST | TACKLE, SHARPEN, CONVERSION → TACKLE, CONVERSION |
| 139 | OMASTAR | 70 | 60 | 125 | 55 | 115 | 425 | ROCK/WATER | 45 | 199 | MEDIUM FAST | WATER GUN, WITHDRAW, HORN ATTACK → WATER GUN, WITHDRAW |
| 141 | KABUTOPS | 60 | 115 | 105 | 80 | 70 | 430 | ROCK/WATER | 45 | 201 | MEDIUM FAST | SCRATCH, HARDEN, ABSORB → SCRATCH, HARDEN |
| 143 | SNORLAX | 160 | 110 | 65 | 30 | 65 | 430 | NORMAL | 25 | 154 | SLOW | HEADBUTT, AMNESIA, REST → AMNESIA |
| 144 | ARTICUNO | 90 | 85 | 100 | 85 | 125 | 485 | ICE/FLYING | 3 | 215 | SLOW | PECK, ICE BEAM → PECK |
| 145 | ZAPDOS | 90 | 90 | 85 | 100 | 125 | 490 | ELECTRIC/FLYING | 3 | 216 | SLOW | THUNDERSHOCK, DRILL PECK → THUNDERSHOCK, WING ATTACK |
| 146 | MOLTRES | 90 | 100 | 90 | 90 | 125 | 495 | FIRE/FLYING | 3 | 217 | SLOW | PECK, FIRE SPIN → PECK, EMBER |
| 148 | DRAGONAIR | 61 | 84 | 65 | 70 | 70 | 350 | DRAGON | 27 | 144 | SLOW | WRAP, LEER, THUNDER WAVE → WRAP, LEER |
| 149 | DRAGONITE | 91 | 134 | 95 | 80 | 100 | 500 | DRAGON/FLYING | 9 | 218 | SLOW | WRAP, LEER, THUNDER WAVE, AGILITY → WRAP, LEER |

### 3.2 TM and HM

Source: `constants/item_constants.asm` (`add_tm`, `add_hm`), `data/items/tm_prices.asm`, `data/pokemon/base_stats/*.asm` (`tmhm`). 50 TMs and 5 HMs in both trees. One slot changes.

| Slot | Original | Legacy | Price (original) | Price (Legacy) |
|---|---|---|---|---|
| TM04 | WHIRLWIND | FLAMETHROWER | 1,000 | 4,000 |

TM04 changed identity, so a species that could learn Whirlwind and now learns Flamethrower shows both a removal and an addition. 76 species change compatibility (84 moves added, 19 removed). Only changed species are shown. Compatibility is by move name.

| # | Species | Added | Removed |
|---|---|---|---|
| 3 | VENUSAUR | EARTHQUAKE, ROCK SLIDE | - |
| 4 | CHARMANDER | FLAMETHROWER | - |
| 5 | CHARMELEON | FLAMETHROWER | - |
| 6 | CHARIZARD | FLAMETHROWER | - |
| 10 | CATERPIE | CUT | - |
| 12 | BUTTERFREE | - | WHIRLWIND |
| 16 | PIDGEY | - | WHIRLWIND |
| 17 | PIDGEOTTO | - | WHIRLWIND |
| 18 | PIDGEOT | - | WHIRLWIND |
| 19 | RATTATA | SWORDS DANCE | - |
| 20 | RATICATE | SWORDS DANCE | - |
| 21 | SPEAROW | - | WHIRLWIND |
| 22 | FEAROW | - | WHIRLWIND |
| 25 | PIKACHU | SURF, CUT, FLY, STRENGTH | - |
| 31 | NIDOQUEEN | FLAMETHROWER | - |
| 34 | NIDOKING | FLAMETHROWER | - |
| 35 | CLEFAIRY | SOFTBOILED, FLAMETHROWER | - |
| 36 | CLEFABLE | SOFTBOILED, FLAMETHROWER | - |
| 37 | VULPIX | FLAMETHROWER | - |
| 38 | NINETALES | FLAMETHROWER, SOLARBEAM | - |
| 39 | JIGGLYPUFF | FLAMETHROWER | - |
| 40 | WIGGLYTUFF | FLAMETHROWER | - |
| 41 | ZUBAT | FLY | WHIRLWIND |
| 42 | GOLBAT | FLY | WHIRLWIND |
| 49 | VENOMOTH | - | WHIRLWIND |
| 51 | DUGTRIO | TRI ATTACK | - |
| 52 | MEOWTH | CUT | - |
| 53 | PERSIAN | CUT | - |
| 54 | PSYDUCK | PSYWAVE, PSYCHIC | - |
| 55 | GOLDUCK | PSYWAVE, PSYCHIC | - |
| 58 | GROWLITHE | FLAMETHROWER | - |
| 59 | ARCANINE | FLAMETHROWER | - |
| 60 | POLIWAG | DREAM EATER | - |
| 61 | POLIWHIRL | DREAM EATER | - |
| 62 | POLIWRATH | DREAM EATER | - |
| 77 | PONYTA | FLAMETHROWER | - |
| 78 | RAPIDASH | FLAMETHROWER | - |
| 80 | SLOWBRO | FLAMETHROWER | - |
| 82 | MAGNETON | TRI ATTACK | - |
| 83 | FARFETCH'D | - | WHIRLWIND |
| 84 | DODUO | - | WHIRLWIND, SKY ATTACK |
| 85 | DODRIO | - | WHIRLWIND, SKY ATTACK |
| 88 | GRIMER | FLAMETHROWER | - |
| 89 | MUK | FLAMETHROWER | - |
| 102 | EXEGGCUTE | SOFTBOILED, DREAM EATER, MEGA DRAIN | - |
| 103 | EXEGGUTOR | SOFTBOILED, DREAM EATER | - |
| 104 | CUBONE | CUT, SWORDS DANCE, FLAMETHROWER | - |
| 105 | MAROWAK | CUT, SWORDS DANCE, FLAMETHROWER, ROCK SLIDE | - |
| 106 | HITMONLEE | ROCK SLIDE | - |
| 107 | HITMONCHAN | ROCK SLIDE | - |
| 109 | KOFFING | FLAMETHROWER | - |
| 110 | WEEZING | FLAMETHROWER | - |
| 111 | RHYHORN | FLAMETHROWER | - |
| 112 | RHYDON | FLAMETHROWER | - |
| 113 | CHANSEY | FLAMETHROWER | - |
| 118 | GOLDEEN | SWORDS DANCE | - |
| 119 | SEAKING | SWORDS DANCE | - |
| 126 | MAGMAR | FLAMETHROWER | - |
| 128 | TAUROS | FLAMETHROWER | - |
| 130 | GYARADOS | FLY | - |
| 133 | EEVEE | DIG | - |
| 136 | FLAREON | FLAMETHROWER | - |
| 138 | OMANYTE | ROCK SLIDE | - |
| 139 | OMASTAR | ROCK SLIDE | - |
| 140 | KABUTO | ROCK SLIDE | - |
| 141 | KABUTOPS | ROCK SLIDE | - |
| 142 | AERODACTYL | FLAMETHROWER, EARTHQUAKE, ROCK SLIDE | WHIRLWIND |
| 143 | SNORLAX | FLAMETHROWER | - |
| 144 | ARTICUNO | - | WHIRLWIND |
| 145 | ZAPDOS | - | WHIRLWIND |
| 146 | MOLTRES | FLAMETHROWER | WHIRLWIND |
| 147 | DRATINI | FLAMETHROWER | - |
| 148 | DRAGONAIR | FLAMETHROWER | - |
| 149 | DRAGONITE | FLY, FLAMETHROWER | - |
| 150 | MEWTWO | FLAMETHROWER | - |
| 151 | MEW | FLAMETHROWER | WHIRLWIND |

### 3.3 Moves

Source: `data/moves/moves.asm`. 165 rows in both trees. 112 moves change (power 40, type 48, accuracy 37, PP 24, effect 10). Effect names are the constants; power 0 or 1 marks status or fixed-damage moves. BIRD is the unused type 6; `data/types/names.asm` now names it NORMAL, and it has no type chart rows, so it is neutral against everything and gets no same-type bonus. `data/battle/critical_hit_moves.asm` (high-crit list: Karate Chop, Razor Leaf, Crabhammer, Slash) and the unused list are unchanged. `data/battle/priority_moves.asm` is new (see engine section, "Move priority").

| # | Move | Power | Type | Accuracy | PP | Effect |
|---|---|---|---|---|---|---|
| 2 | KARATE CHOP | 50 | NORMAL → FIGHTING | 100 → 95 | 25 | NO_ADDITIONAL_EFFECT |
| 3 | DOUBLESLAP | 15 → 20 | NORMAL | 85 → 100 | 10 → 35 | TWO_TO_FIVE_ATTACKS_EFFECT |
| 4 | COMET PUNCH | 18 → 25 | NORMAL | 85 → 100 | 15 → 25 | TWO_TO_FIVE_ATTACKS_EFFECT |
| 6 | PAY DAY | 40 → 60 | NORMAL | 100 | 20 | PAY_DAY_EFFECT |
| 7 | FIRE PUNCH | 75 → 70 | FIRE | 100 | 15 | BURN_SIDE_EFFECT1 → BURN_SIDE_EFFECT2 |
| 8 | ICE PUNCH | 75 → 70 | ICE | 100 | 15 | FREEZE_SIDE_EFFECT |
| 9 | THUNDERPUNCH | 75 → 70 | ELECTRIC | 100 | 15 | PARALYZE_SIDE_EFFECT1 |
| 13 | RAZOR WIND | 80 | NORMAL | 75 → 100 | 10 | CHARGE_EFFECT → HYPER_BEAM_EFFECT |
| 15 | CUT | 50 → 55 | NORMAL → BUG | 95 → 100 | 30 | NO_ADDITIONAL_EFFECT |
| 16 | GUST | 40 | NORMAL → FLYING | 100 | 35 | NO_ADDITIONAL_EFFECT |
| 17 | WING ATTACK | 35 → 60 | FLYING | 100 | 35 | NO_ADDITIONAL_EFFECT |
| 19 | FLY | 70 | FLYING | 95 → 100 | 15 | FLY_EFFECT |
| 20 | BIND | 15 | NORMAL | 75 → 85 | 20 | TRAPPING_EFFECT |
| 21 | SLAM | 80 | NORMAL → DRAGON | 75 → 100 | 20 | NO_ADDITIONAL_EFFECT → FLINCH_SIDE_EFFECT1 |
| 22 | VINE WHIP | 35 → 40 | GRASS | 100 | 10 → 25 | NO_ADDITIONAL_EFFECT |
| 25 | MEGA KICK | 120 | NORMAL | 75 → 85 | 5 → 10 | NO_ADDITIONAL_EFFECT |
| 26 | JUMP KICK | 70 → 90 | FIGHTING | 95 | 25 | JUMP_KICK_EFFECT |
| 27 | ROLLING KICK | 60 → 70 | FIGHTING | 85 → 100 | 15 | FLINCH_SIDE_EFFECT2 |
| 31 | FURY ATTACK | 15 → 18 | NORMAL | 85 → 100 | 20 → 35 | TWO_TO_FIVE_ATTACKS_EFFECT |
| 33 | TACKLE | 35 | NORMAL | 95 → 100 | 35 | NO_ADDITIONAL_EFFECT |
| 36 | TAKE DOWN | 90 → 95 | NORMAL | 85 → 100 | 20 | RECOIL_EFFECT |
| 38 | DOUBLE-EDGE | 100 → 120 | NORMAL | 100 | 15 | RECOIL_EFFECT |
| 40 | POISON STING | 15 → 35 | POISON | 100 | 35 | POISON_SIDE_EFFECT1 |
| 41 | TWINEEDLE | 25 → 40 | BUG | 100 | 20 | TWINEEDLE_EFFECT |
| 42 | PIN MISSILE | 14 → 20 | BUG | 85 → 100 | 20 → 30 | TWO_TO_FIVE_ATTACKS_EFFECT |
| 48 | SUPERSONIC | 0 | NORMAL → BIRD | 55 → 70 | 20 | CONFUSION_EFFECT |
| 49 | SONICBOOM | 1 | NORMAL | 90 → 100 | 20 | SPECIAL_DAMAGE_EFFECT |
| 50 | DISABLE | 0 | NORMAL → BIRD | 55 → 75 | 20 | DISABLE_EFFECT |
| 51 | ACID | 40 → 65 | POISON | 100 | 30 | DEFENSE_DOWN_SIDE_EFFECT |
| 56 | HYDRO PUMP | 120 | WATER | 80 → 85 | 5 → 10 | NO_ADDITIONAL_EFFECT |
| 58 | ICE BEAM | 95 | ICE | 100 | 10 → 15 | FREEZE_SIDE_EFFECT |
| 59 | BLIZZARD | 120 | ICE | 90 → 85 | 5 | FREEZE_SIDE_EFFECT |
| 66 | SUBMISSION | 80 | FIGHTING | 80 → 100 | 25 | RECOIL_EFFECT |
| 67 | LOW KICK | 50 | FIGHTING | 90 → 100 | 20 | FLINCH_SIDE_EFFECT2 |
| 71 | ABSORB | 20 → 30 | GRASS | 100 | 20 → 25 | DRAIN_HP_EFFECT |
| 72 | MEGA DRAIN | 40 → 65 | GRASS | 100 | 10 → 20 | DRAIN_HP_EFFECT |
| 76 | SOLARBEAM | 120 → 180 | GRASS | 100 | 10 | CHARGE_EFFECT |
| 77 | POISONPOWDER | 0 | POISON | 75 → 90 | 35 | POISON_EFFECT |
| 80 | PETAL DANCE | 70 → 90 | GRASS | 100 | 20 | THRASH_PETAL_DANCE_EFFECT |
| 82 | DRAGON RAGE | 1 | DRAGON | 100 | 10 → 20 | SPECIAL_DAMAGE_EFFECT |
| 83 | FIRE SPIN | 15 | FIRE | 70 → 85 | 15 | TRAPPING_EFFECT |
| 87 | THUNDER | 120 | ELECTRIC | 70 → 85 | 10 → 5 | PARALYZE_SIDE_EFFECT1 |
| 88 | ROCK THROW | 50 | ROCK | 65 → 95 | 15 → 25 | NO_ADDITIONAL_EFFECT |
| 91 | DIG | 100 → 70 | GROUND | 100 | 10 → 20 | CHARGE_EFFECT |
| 94 | PSYCHIC | 90 | PSYCHIC | 100 | 10 → 15 | SPECIAL_DOWN_SIDE_EFFECT |
| 99 | RAGE | 20 → 60 | NORMAL | 100 | 20 | RAGE_EFFECT |
| 101 | NIGHT SHADE | 0 → 60 | GHOST | 100 | 15 | SPECIAL_DAMAGE_EFFECT → NO_ADDITIONAL_EFFECT |
| 120 | SELFDESTRUCT | 130 → 200 | NORMAL | 100 | 5 | EXPLODE_EFFECT |
| 121 | EGG BOMB | 100 | NORMAL → GRASS | 75 → 100 | 10 → 15 | NO_ADDITIONAL_EFFECT |
| 122 | LICK | 20 → 40 | GHOST | 100 | 30 | PARALYZE_SIDE_EFFECT2 |
| 123 | SMOG | 20 → 40 | POISON | 70 → 80 | 20 | POISON_SIDE_EFFECT2 |
| 124 | SLUDGE | 65 → 90 | POISON | 100 | 20 | POISON_SIDE_EFFECT2 |
| 125 | BONE CLUB | 65 | GROUND | 85 → 100 | 20 | FLINCH_SIDE_EFFECT1 |
| 127 | WATERFALL | 80 → 70 | WATER | 100 | 15 | NO_ADDITIONAL_EFFECT → FLINCH_SIDE_EFFECT1 |
| 128 | CLAMP | 35 | WATER | 75 → 85 | 10 | TRAPPING_EFFECT |
| 130 | SKULL BASH | 100 | NORMAL | 100 | 15 | CHARGE_EFFECT → HYPER_BEAM_EFFECT |
| 132 | CONSTRICT | 10 → 40 | NORMAL | 100 | 35 | SPEED_DOWN_SIDE_EFFECT |
| 135 | SOFTBOILED | 0 | NORMAL → BIRD | 100 | 10 → 5 | HEAL_EFFECT |
| 136 | HI JUMP KICK | 85 → 120 | FIGHTING | 90 | 20 | JUMP_KICK_EFFECT |
| 137 | GLARE | 0 | NORMAL → BIRD | 75 → 90 | 30 | PARALYZE_EFFECT |
| 139 | POISON GAS | 0 | POISON | 55 → 85 | 40 | POISON_EFFECT |
| 140 | BARRAGE | 15 → 20 | NORMAL | 85 → 100 | 20 | TWO_TO_FIVE_ATTACKS_EFFECT |
| 141 | LEECH LIFE | 20 → 50 | BUG | 100 | 15 → 25 | DRAIN_HP_EFFECT |
| 143 | SKY ATTACK | 140 → 120 | FLYING | 90 → 85 | 5 → 10 | CHARGE_EFFECT → NO_ADDITIONAL_EFFECT |
| 145 | BUBBLE | 20 → 10 | WATER | 100 | 30 | SPEED_DOWN_SIDE_EFFECT |
| 146 | DIZZY PUNCH | 70 | NORMAL | 100 | 10 → 20 | NO_ADDITIONAL_EFFECT → CONFUSION_SIDE_EFFECT |
| 149 | PSYWAVE | 1 | PSYCHIC | 80 → 95 | 15 | SPECIAL_DAMAGE_EFFECT |
| 152 | CRABHAMMER | 90 → 110 | WATER | 85 → 100 | 10 | NO_ADDITIONAL_EFFECT |
| 153 | EXPLOSION | 170 → 250 | NORMAL | 100 | 5 | EXPLODE_EFFECT |
| 154 | FURY SWIPES | 18 → 20 | NORMAL | 80 → 100 | 15 → 20 | TWO_TO_FIVE_ATTACKS_EFFECT |
| 155 | BONEMERANG | 50 | GROUND | 90 | 10 → 20 | ATTACK_TWICE_EFFECT |
| 157 | ROCK SLIDE | 75 | ROCK | 90 → 95 | 10 → 15 | NO_ADDITIONAL_EFFECT → FLINCH_SIDE_EFFECT1 |
| 161 | TRI ATTACK | 80 → 85 | NORMAL | 100 | 10 → 15 | NO_ADDITIONAL_EFFECT → BURN_SIDE_EFFECT2 |
| 165 | STRUGGLE | 50 | NORMAL → BIRD | 100 | 10 | RECOIL_EFFECT |

Status moves (power 0) whose only change is the type becoming BIRD (38 moves):

| Original type | Count | Moves |
|---|---|---|
| POISON | 1 | ACID ARMOR |
| ICE | 1 | HAZE |
| PSYCHIC | 8 | MEDITATE, AGILITY, BARRIER, LIGHT SCREEN, REFLECT, AMNESIA, KINESIS, REST |
| NORMAL | 27 | SWORDS DANCE, WHIRLWIND, SAND-ATTACK, TAIL WHIP, LEER, GROWL, ROAR, SING, GROWTH, MIMIC, SCREECH, DOUBLE TEAM, RECOVER, HARDEN, MINIMIZE, SMOKESCREEN, DEFENSE CURL, FOCUS ENERGY, BIDE, METRONOME, LOVELY KISS, TRANSFORM, FLASH, SPLASH, SHARPEN, CONVERSION, SUBSTITUTE |
| WATER | 1 | WITHDRAW |

### 3.4 Type chart

Source: `data/types/type_matchups.asm` (82 rows → 81), `data/types/names.asm`, `constants/type_constants.asm`. 2 entries change. The names table now shows type 6 and the 20 unused ids as NORMAL; the original showed BIRD for type 6.

| Attacker | Defender | Original | Legacy |
|---|---|---|---|
| BUG | POISON | 2x | 1x (entry removed) |
| GHOST | PSYCHIC | 0x | 2x |

### 3.5 Evolutions and learnsets

Source: `data/pokemon/evos_moves.asm` (species in internal index order). 5 evolutions change. No trade evolutions remain in Legacy; 16 item evolutions and 56 level evolutions are unchanged otherwise.

| Species | Original | Legacy |
|---|---|---|
| KADABRA | trade → ALAKAZAM | level 42 → ALAKAZAM |
| GRAVELER | trade → GOLEM | level 38 → GOLEM |
| MACHOKE | trade → MACHAMP | level 38 → MACHAMP |
| POLIWAG | level 25 → POLIWHIRL | level 18 → POLIWHIRL |
| HAUNTER | trade → GENGAR | level 42 → GENGAR |

Level-up learnsets: 142 species change (135 with additions, 25 with removals, 128 with moved levels). Format `L<level> MOVE`. "Moved" reads `MOVE Lold→Lnew`. No change is a pure reorder.

| Species | Added | Removed | Level changed |
|---|---|---|---|
| RHYDON | L19 ROCK THROW, L24 DIG, L39 ROCK SLIDE, L44 EARTHQUAKE | L55 LEER | TAIL WHIP L35→L10, FURY ATTACK L40→L10, STOMP L30→L13, TAKE DOWN L64→L49, HORN DRILL L48→L55 |
| KANGASKHAN | L37 BODY SLAM, L48 DOUBLE-EDGE | - | LEER L41→L7, BITE L26→L13, TAIL WHIP L31→L19, MEGA PUNCH L36→L24, DIZZY PUNCH L46→L29 |
| NIDORAN♂ | - | - | POISON STING L17→L6 |
| CLEFAIRY | L35 BODY SLAM | - | DOUBLESLAP L18→L13, MINIMIZE L24→L19, DEFENSE CURL L39→L26, METRONOME L31→L30, SING L13→L32, LIGHT SCREEN L48→L43 |
| SPEAROW | L14 FOCUS ENERGY, L18 SWIFT, L28 WHIRLWIND, L30 SHARPEN | - | LEER L9→L7, FURY ATTACK L15→L10, MIRROR MOVE L22→L21, DRILL PECK L29→L24, AGILITY L36→L40 |
| VOLTORB | L19 THUNDERSHOCK, L35 THUNDERBOLT, L50 THUNDER | - | SWIFT L36→L26, LIGHT SCREEN L29→L30, EXPLOSION L43→L44 |
| NIDOKING | L6 POISON STING, L27 FOCUS ENERGY, L32 SLUDGE, L36 FURY ATTACK, L40 EARTHQUAKE, L46 HORN DRILL | - | THRASH L23→L25 |
| SLOWBRO | L10 CONFUSION, L25 PSYBEAM, L28 WATERFALL | - | GROWL L27→L5, WATER GUN L33→L5, WITHDRAW L37→L36, AMNESIA L44→L40, PSYCHIC L55→L45 |
| IVYSAUR | L16 ACID, L42 BODY SLAM | - | VINE WHIP L13→L9, SLEEP POWDER L46→L25, RAZOR LEAF L30→L29 |
| EXEGGUTOR | L10 POISONPOWDER, L13 LEECH SEED, L19 CONFUSION, L20 MEGA DRAIN, L25 REFLECT, L32 STUN SPORE, L40 EGG BOMB, L45 PSYCHIC, L48 SLEEP POWDER | - | - |
| LICKITUNG | L19 HEADBUTT, L32 BODY SLAM, L44 WRAP | L31 SLAM | - |
| EXEGGCUTE | L19 CONFUSION, L20 MEGA DRAIN, L40 EGG BOMB, L45 PSYCHIC | L42 SOLARBEAM | POISONPOWDER L37→L10, LEECH SEED L28→L13 |
| GRIMER | L16 ACID, L37 BODY SLAM, L42 TOXIC | - | HARDEN L42→L10, POISON GAS L30→L19, ACID ARMOR L55→L24, MINIMIZE L33→L27, SLUDGE L37→L33, SCREECH L48→L45 |
| GENGAR | L10 SMOG, L15 PSYWAVE, L36 NIGHT SHADE | - | HYPNOSIS L29→L55, DREAM EATER L38→L55 |
| NIDORAN♀ | L30 HEADBUTT | L8 SCRATCH | POISON STING L17→L6, BITE L30→L8 |
| NIDOQUEEN | L2 TAIL WHIP, L6 POISON STING, L8 HEADBUTT, L32 SLUDGE, L40 EARTHQUAKE | L8 SCRATCH | BODY SLAM L23→L25 |
| CUBONE | - | - | LEER L25→L5, FOCUS ENERGY L31→L25, BONEMERANG L43→L31 |
| RHYHORN | L19 ROCK THROW, L24 DIG, L39 ROCK SLIDE, L44 EARTHQUAKE | L50 LEER | TAIL WHIP L35→L10, FURY ATTACK L40→L10, STOMP L30→L13, TAKE DOWN L55→L49, HORN DRILL L45→L55 |
| LAPRAS | L23 AURORA BEAM, L34 WATERFALL, L55 BLIZZARD | - | MIST L20→L19, CONFUSE RAY L31→L30, SING L16→L46, HYDRO PUMP L46→L51 |
| ARCANINE | L18 EMBER, L23 LEER, L30 TAKE DOWN, L45 FLAMETHROWER, L46 AGILITY | - | - |
| MEW | L15 CONFUSION, L25 PSYBEAM | - | - |
| GYARADOS | L22 GUST, L25 WATERFALL, L35 THRASH, L48 SLAM | - | DRAGON RAGE L25→L28 |
| SHELLDER | L10 WATER GUN, L25 BUBBLEBEAM, L50 BLIZZARD, L55 EXPLOSION | - | SUPERSONIC L18→L14, LEER L39→L17, AURORA BEAM L30→L20, ICE BEAM L50→L35, CLAMP L23→L43 |
| TENTACOOL | L18 ACID, L23 BUBBLEBEAM, L43 SLUDGE | L18 POISON STING | WATER GUN L22→L13, BARRIER L33→L35, WRAP L13→L47, HYDRO PUMP L48→L50 |
| GASTLY | L10 SMOG, L15 PSYWAVE, L23 POISON GAS, L36 NIGHT SHADE | - | HYPNOSIS L27→L55, DREAM EATER L35→L55 |
| SCYTHER | L16 CUT, L42 TWINEEDLE | L17 LEER | FOCUS ENERGY L20→L6, AGILITY L42→L24, WING ATTACK L50→L30, SLASH L29→L36, DOUBLE TEAM L24→L48, SWORDS DANCE L35→L54 |
| STARYU | L10 CONFUSION, L24 BUBBLEBEAM, L40 PSYCHIC | - | WATER GUN L17→L7, SWIFT L32→L15 |
| BLASTOISE | L21 BUBBLEBEAM, L27 BODY SLAM, L33 WATERFALL, L45 ICE BEAM | - | BUBBLE L8→L5, WATER GUN L15→L10, BITE L24→L15 |
| PINSIR | L30 TWINEEDLE, L36 SUBMISSION | - | HARDEN L43→L5, FOCUS ENERGY L36→L8, SLASH L49→L42, GUILLOTINE L30→L45, BIND L21→L48 |
| TANGELA | L32 MEGA DRAIN, L42 BODY SLAM | L45 SLAM | ABSORB L27→L15, VINE WHIP L29→L19, POISONPOWDER L32→L21, STUN SPORE L36→L23, SLEEP POWDER L39→L25, GROWTH L48→L45, BIND L24→L48 |
| GROWLITHE | - | - | FLAMETHROWER L50→L35, AGILITY L39→L36 |
| ONIX | L19 DIG, L37 ROCK SLIDE, L43 EARTHQUAKE | - | ROCK THROW L19→L12, HARDEN L43→L29, SLAM L33→L31, BIND L15→L48 |
| FEAROW | L14 FOCUS ENERGY, L18 SWIFT, L28 WHIRLWIND, L30 SHARPEN | - | LEER L9→L7, FURY ATTACK L15→L10, MIRROR MOVE L25→L20, DRILL PECK L34→L24, AGILITY L43→L40 |
| PIDGEY | L29 TAKE DOWN | - | WING ATTACK L28→L19, WHIRLWIND L19→L21, AGILITY L36→L34, MIRROR MOVE L44→L49 |
| SLOWPOKE | L10 CONFUSION, L25 PSYBEAM, L28 WATERFALL, L36 WITHDRAW | - | GROWL L27→L5, WATER GUN L33→L5, PSYCHIC L48→L45 |
| GRAVELER | L21 DIG, L40 ROCK SLIDE | - | DEFENSE CURL L11→L6, ROCK THROW L16→L12, HARDEN L29→L26, SELFDESTRUCT L21→L31, EARTHQUAKE L36→L45, EXPLOSION L43→L48 |
| CHANSEY | L50 MEGA PUNCH | - | - |
| MACHOKE | L33 BODY SLAM, L37 COUNTER, L41 KARATE CHOP | L20 LOW KICK | LEER L25→L5, FOCUS ENERGY L36→L7, SEISMIC TOSS L44→L19, SUBMISSION L52→L28 |
| MR.MIME | L23 REFLECT, L31 PSYBEAM, L43 PSYCHIC, L50 BARRIER | - | DOUBLESLAP L31→L27 |
| HITMONLEE | L43 MEDITATE | - | FOCUS ENERGY L43→L25 |
| HITMONCHAN | L25 KARATE CHOP, L40 DIZZY PUNCH, L42 SUBMISSION | - | ICE PUNCH L38→L35, THUNDERPUNCH L43→L37 |
| ARBOK | L22 SUBSTITUTE, L35 SLUDGE, L38 WRAP | - | POISON STING L10→L9, BITE L17→L15, ACID L47→L18, GLARE L27→L25, SCREECH L36→L30 |
| PARASECT | L8 ABSORB, L13 POISONPOWDER, L27 MEGA DRAIN | - | STUN SPORE L13→L6, LEECH LIFE L20→L10, SPORE L30→L24, SLASH L39→L30, GROWTH L48→L36 |
| PSYDUCK | L17 BUBBLEBEAM, L23 SCREECH, L42 PSYCHIC, L45 AMNESIA | L28 TAIL WHIP | DISABLE L31→L10, CONFUSION L36→L15, FURY SWIPES L43→L40, HYDRO PUMP L52→L50 |
| DROWZEE | L40 HYPNOSIS, L45 DREAM EATER | - | - |
| GOLEM | L21 DIG, L40 ROCK SLIDE | - | DEFENSE CURL L11→L6, ROCK THROW L16→L12, HARDEN L29→L26, SELFDESTRUCT L21→L31, EARTHQUAKE L36→L45, EXPLOSION L43→L48 |
| MAGMAR | L54 FIRE BLAST | - | SMOG L52→L10, LEER L36→L15, CONFUSE RAY L39→L20, FIRE PUNCH L43→L31, SMOKESCREEN L48→L40, FLAMETHROWER L55→L43 |
| ELECTABUZZ | L20 THUNDER WAVE, L43 THUNDERBOLT | - | THUNDERSHOCK L34→L15, SCREECH L37→L25, THUNDERPUNCH L42→L31, LIGHT SCREEN L49→L40 |
| MAGNETON | L27 REFLECT, L33 THUNDERBOLT, L37 TRI ATTACK, L50 THUNDER | - | THUNDERSHOCK L25→L6, SUPERSONIC L29→L11, SONICBOOM L21→L16, THUNDER WAVE L38→L21, SWIFT L46→L24, SCREECH L54→L43 |
| KOFFING | L23 ACID, L38 AMNESIA | - | SMOKESCREEN L37→L27, SLUDGE L32→L33 |
| MANKEY | - | - | FURY SWIPES L21→L15, KARATE CHOP L15→L21 |
| SEEL | L13 WATER GUN, L25 BUBBLEBEAM, L50 BLIZZARD | - | GROWL L30→L5, AURORA BEAM L35→L16, REST L40→L21, TAKE DOWN L45→L32, ICE BEAM L50→L40 |
| DIGLETT | L35 SCREECH, L55 FISSURE | - | - |
| TAUROS | L13 HORN ATTACK, L27 HEADBUTT, L45 THRASH, L50 DOUBLE-EDGE | - | LEER L35→L15, STOMP L21→L19, TAIL WHIP L28→L23, RAGE L44→L35, TAKE DOWN L51→L40 |
| FARFETCH'D | L9 SHARPEN, L18 WING ATTACK, L31 DRILL PECK | - | FURY ATTACK L15→L13, SLASH L39→L23, SWORDS DANCE L23→L28, AGILITY L31→L39 |
| VENONAT | - | - | LEECH LIFE L27→L13, CONFUSION L19→L17, POISONPOWDER L22→L20, STUN SPORE L30→L29, PSYBEAM L35→L33, SLEEP POWDER L38→L36, PSYCHIC L43→L41 |
| DRAGONITE | L55 WING ATTACK | - | DRAGON RAGE L45→L20, AGILITY L20→L25, SLAM L35→L30 |
| DODUO | L45 LOW KICK | - | TRI ATTACK L40→L39, AGILITY L44→L51 |
| POLIWAG | L6 MIST, L9 BUBBLE, L22 BUBBLEBEAM | L25 DOUBLESLAP | WATER GUN L19→L13, BODY SLAM L31→L35, HYPNOSIS L16→L43, AMNESIA L38→L48, HYDRO PUMP L45→L53 |
| JYNX | L18 CONFUSION, L35 LOVELY KISS, L39 PSYCHIC, L43 ICE BEAM | L18 LICK, L47 THRASH | BODY SLAM L39→L47, BLIZZARD L58→L54 |
| MOLTRES | L40 DRILL PECK, L45 FLAMETHROWER, L51 FIRE BLAST, L60 FIRE SPIN | L51 LEER | AGILITY L55→L35, SKY ATTACK L60→L55 |
| ARTICUNO | L40 DRILL PECK, L45 ICE BEAM, L55 SKY ATTACK | - | AGILITY L55→L35 |
| ZAPDOS | L40 DRILL PECK, L45 THUNDERBOLT, L55 SKY ATTACK | - | AGILITY L55→L35 |
| MEOWTH | L29 TAKE DOWN, L45 HYPER BEAM | - | FURY SWIPES L33→L10, BITE L12→L15, PAY DAY L17→L18, SCREECH L24→L22, SLASH L44→L34 |
| KRABBY | L25 BUBBLEBEAM, L29 CUT | - | GUILLOTINE L25→L50 |
| VULPIX | L25 REFLECT, L37 NIGHT SHADE | - | QUICK ATTACK L16→L7, ROAR L21→L13, CONFUSE RAY L28→L16, FLAMETHROWER L35→L32 |
| NINETALES | L7 QUICK ATTACK, L13 ROAR, L16 CONFUSE RAY, L25 REFLECT, L32 FLAMETHROWER, L37 NIGHT SHADE, L42 FIRE SPIN | - | - |
| PIKACHU | L20 THUNDERPUNCH, L24 HEADBUTT | L20 SLAM | QUICK ATTACK L11→L6, TAIL WHIP L6→L11, THUNDERBOLT L26→L30, AGILITY L33→L36 |
| RAICHU | L6 QUICK ATTACK, L8 THUNDER WAVE, L11 TAIL WHIP, L15 DOUBLE TEAM, L20 THUNDERPUNCH, L24 HEADBUTT, L30 THUNDERBOLT, L36 AGILITY, L41 THUNDER, L50 LIGHT SCREEN | - | - |
| DRATINI | - | - | DRAGON RAGE L40→L20, AGILITY L20→L25, HYPER BEAM L50→L60 |
| DRAGONAIR | L45 DRAGON RAGE | - | DRAGON RAGE L45→L20, AGILITY L20→L25, SLAM L35→L30, HYPER BEAM L55→L60 |
| KABUTO | L15 WATER GUN, L25 ROCK THROW, L35 MEGA DRAIN, L43 SWORDS DANCE, L46 ROCK SLIDE | - | LEER L44→L11, ABSORB L34→L19, HYDRO PUMP L49→L53 |
| KABUTOPS | L15 WATER GUN, L25 ROCK THROW, L35 MEGA DRAIN, L43 SWORDS DANCE, L46 ROCK SLIDE | - | LEER L46→L11, ABSORB L34→L19 |
| HORSEA | L22 BUBBLEBEAM, L26 DRAGON RAGE, L30 AURORA BEAM, L33 WATERFALL | - | WATER GUN L30→L10, SMOKESCREEN L19→L14, LEER L24→L18 |
| SEADRA | L22 BUBBLEBEAM, L26 DRAGON RAGE, L30 AURORA BEAM, L33 WATERFALL, L41 SLAM | - | WATER GUN L30→L10, SMOKESCREEN L19→L14, LEER L24→L18, AGILITY L41→L37, HYDRO PUMP L52→L45 |
| SANDSHREW | L14 DIG, L33 EARTHQUAKE | - | POISON STING L24→L5, FURY SWIPES L38→L8, SWIFT L31→L18, SLASH L17→L22 |
| SANDSLASH | L14 DIG, L30 EARTHQUAKE, L42 SWORDS DANCE | - | POISON STING L27→L5, FURY SWIPES L47→L8, SWIFT L36→L18, SLASH L17→L22 |
| OMANYTE | L15 CONSTRICT, L18 BUBBLEBEAM, L25 ROCK THROW, L37 ROCK SLIDE | - | HORN ATTACK L34→L22, SPIKE CANNON L46→L27, LEER L39→L30, HYDRO PUMP L53→L46 |
| OMASTAR | L15 CONSTRICT, L18 BUBBLEBEAM, L25 ROCK THROW, L37 ROCK SLIDE, L42 CLAMP | - | HORN ATTACK L34→L22, SPIKE CANNON L44→L27, LEER L39→L30, HYDRO PUMP L49→L46 |
| JIGGLYPUFF | L38 LOVELY KISS | - | POUND L9→L3, DEFENSE CURL L19→L5, DOUBLESLAP L24→L16, REST L29→L24, BODY SLAM L34→L30, DOUBLE-EDGE L39→L43 |
| WIGGLYTUFF | L3 POUND, L5 DEFENSE CURL, L14 DISABLE, L16 DOUBLESLAP, L24 REST, L30 BODY SLAM, L38 LOVELY KISS, L43 DOUBLE-EDGE | - | - |
| EEVEE | L6 TAIL WHIP, L17 DOUBLE KICK, L22 HEADBUTT, L36 JUMP KICK | - | BITE L30→L9, QUICK ATTACK L23→L10, GROWL L16→L14, FOCUS ENERGY L36→L30 |
| FLAREON | L30 DOUBLE KICK, L39 DOUBLE-EDGE, L41 GROWTH, L52 FIRE BLAST | L30 BITE, L42 SMOG | LEER L47→L10, EMBER L16→L26, FLAMETHROWER L52→L36, FIRE SPIN L36→L47 |
| JOLTEON | L36 THUNDERBOLT | - | THUNDERSHOCK L16→L26, PIN MISSILE L36→L39, AGILITY L47→L41, THUNDER WAVE L42→L47 |
| VAPOREON | L26 BUBBLEBEAM, L47 REST | - | MIST L42→L39, HAZE L42→L39, ACID ARMOR L47→L41 |
| MACHOP | L33 TAKE DOWN, L37 COUNTER, L45 KARATE CHOP | L20 LOW KICK | LEER L25→L5, FOCUS ENERGY L32→L7, SEISMIC TOSS L39→L19, SUBMISSION L46→L28 |
| ZUBAT | L7 GUST, L27 ACID, L36 SLUDGE | - | SUPERSONIC L10→L5, BITE L15→L12, CONFUSE RAY L21→L19, WING ATTACK L28→L23, HAZE L36→L46 |
| EKANS | L22 SUBSTITUTE, L35 SLUDGE, L47 WRAP | - | POISON STING L10→L9, BITE L17→L12, ACID L38→L15, GLARE L24→L25, SCREECH L31→L30 |
| PARAS | L8 ABSORB, L13 POISONPOWDER, L27 MEGA DRAIN | - | STUN SPORE L13→L6, LEECH LIFE L20→L10, SPORE L27→L24, SLASH L34→L30, GROWTH L41→L36 |
| POLIWHIRL | L6 MIST, L22 BUBBLEBEAM, L25 KARATE CHOP, L30 ICE PUNCH | - | DOUBLESLAP L26→L10, WATER GUN L19→L13, BODY SLAM L33→L35, HYPNOSIS L16→L43, AMNESIA L41→L48, HYDRO PUMP L49→L53 |
| POLIWRATH | L6 MIST, L10 DOUBLESLAP, L22 BUBBLEBEAM, L25 KARATE CHOP, L30 ICE PUNCH, L35 BODY SLAM, L48 AMNESIA, L53 HYDRO PUMP | - | WATER GUN L19→L13, HYPNOSIS L16→L43 |
| KAKUNA | L7 HARDEN | - | - |
| BEEDRILL | L21 ACID, L30 SLUDGE, L35 SWORDS DANCE | - | PIN MISSILE L30→L10, RAGE L25→L12, FOCUS ENERGY L16→L15, FURY ATTACK L12→L18, TWINEEDLE L20→L27, AGILITY L35→L40 |
| DODRIO | L45 JUMP KICK | - | RAGE L39→L36, TRI ATTACK L45→L39 |
| PRIMEAPE | - | L28 RAGE | FURY SWIPES L21→L15, KARATE CHOP L15→L21, SEISMIC TOSS L37→L33, THRASH L46→L39 |
| DUGTRIO | L35 SCREECH, L55 FISSURE | - | SLASH L35→L31, EARTHQUAKE L47→L40 |
| VENOMOTH | L11 SUPERSONIC, L17 CONFUSION, L25 ACID, L46 SLUDGE | - | LEECH LIFE L27→L13, POISONPOWDER L22→L20, STUN SPORE L30→L29, PSYBEAM L38→L33, SLEEP POWDER L43→L36, PSYCHIC L50→L41 |
| DEWGONG | L13 WATER GUN, L25 BUBBLEBEAM, L50 BLIZZARD | - | GROWL L30→L5, AURORA BEAM L35→L16, REST L44→L21, TAKE DOWN L50→L32, ICE BEAM L56→L40 |
| BUTTERFREE | L12 LEECH LIFE, L32 PSYCHIC | - | GUST L28→L24, PSYBEAM L34→L24, WHIRLWIND L23→L28 |
| MACHAMP | L33 TAKE DOWN, L37 COUNTER, L45 KARATE CHOP | L20 LOW KICK | LEER L25→L5, FOCUS ENERGY L36→L7, SEISMIC TOSS L44→L19, SUBMISSION L52→L28 |
| GOLDUCK | L17 BUBBLEBEAM, L23 SCREECH, L42 PSYCHIC, L45 AMNESIA | - | DISABLE L31→L10, CONFUSION L39→L15, FURY SWIPES L48→L40, HYDRO PUMP L59→L50 |
| HYPNO | L40 HYPNOSIS, L45 DREAM EATER | - | POISON GAS L33→L29, PSYCHIC L37→L32, MEDITATE L43→L37 |
| GOLBAT | L7 GUST, L27 ACID, L36 SLUDGE | - | SUPERSONIC L10→L5, BITE L15→L12, CONFUSE RAY L21→L19, WING ATTACK L32→L22, HAZE L43→L46 |
| SNORLAX | L29 HEADBUTT, L36 REST | - | HARDEN L41→L33, BODY SLAM L35→L43 |
| MUK | L16 ACID, L37 BODY SLAM, L42 TOXIC | - | HARDEN L45→L10, POISON GAS L30→L19, ACID ARMOR L60→L24, MINIMIZE L33→L27, SLUDGE L37→L33, SCREECH L53→L45 |
| KINGLER | L25 BUBBLEBEAM, L28 CUT | - | STOMP L34→L30, CRABHAMMER L42→L35, HARDEN L49→L40, GUILLOTINE L25→L50 |
| CLOYSTER | L10 WATER GUN, L14 SUPERSONIC, L17 LEER, L20 AURORA BEAM, L25 BUBBLEBEAM, L35 CLAMP, L40 ICE BEAM, L50 BLIZZARD | - | SPIKE CANNON L50→L46 |
| ELECTRODE | L19 THUNDERSHOCK, L35 THUNDERBOLT, L50 THUNDER | - | SWIFT L40→L26, LIGHT SCREEN L29→L30, EXPLOSION L50→L44 |
| CLEFABLE | L13 DOUBLESLAP, L19 MINIMIZE, L26 DEFENSE CURL, L30 METRONOME, L35 BODY SLAM, L43 LIGHT SCREEN, L48 SING | - | - |
| WEEZING | L23 ACID, L38 AMNESIA | - | SMOKESCREEN L39→L27, SLUDGE L32→L33, SELFDESTRUCT L43→L40, HAZE L49→L45, EXPLOSION L53→L48 |
| PERSIAN | L29 TAKE DOWN, L50 HYPER BEAM | - | FURY SWIPES L37→L10, BITE L12→L15, PAY DAY L17→L18, SCREECH L24→L22, SLASH L51→L34 |
| MAROWAK | L46 EARTHQUAKE | L55 RAGE | LEER L25→L5, FOCUS ENERGY L33→L25, BONEMERANG L48→L31, THRASH L41→L38 |
| HAUNTER | L10 SMOG, L15 PSYWAVE, L36 NIGHT SHADE | - | HYPNOSIS L29→L55, DREAM EATER L38→L55 |
| PIDGEOTTO | L29 TAKE DOWN | - | WING ATTACK L31→L18, AGILITY L40→L34 |
| PIDGEOT | L29 TAKE DOWN, L40 SKY ATTACK | - | WING ATTACK L31→L18, AGILITY L44→L34, MIRROR MOVE L54→L49 |
| STARMIE | L23 HARDEN, L27 RECOVER, L37 MINIMIZE, L40 PSYCHIC, L42 LIGHT SCREEN, L47 HYDRO PUMP | - | - |
| BULBASAUR | L42 BODY SLAM | - | VINE WHIP L13→L9, POISONPOWDER L20→L22, SLEEP POWDER L41→L25, RAZOR LEAF L27→L29, GROWTH L34→L38, SOLARBEAM L48→L52 |
| VENUSAUR | L16 ACID, L36 SLUDGE, L42 BODY SLAM | - | VINE WHIP L13→L9, SLEEP POWDER L55→L25, RAZOR LEAF L30→L29, GROWTH L43→L38, SOLARBEAM L65→L54 |
| TENTACRUEL | L18 ACID, L23 BUBBLEBEAM, L43 SLUDGE | L18 POISON STING | WATER GUN L22→L13, SCREECH L43→L40, WRAP L13→L47 |
| GOLDEEN | L7 PECK, L13 WATER GUN, L33 DRILL PECK | - | SUPERSONIC L19→L10, HORN ATTACK L24→L15, WATERFALL L37→L17, FURY ATTACK L30→L24, HORN DRILL L45→L43, AGILITY L54→L48 |
| SEAKING | L7 PECK, L13 WATER GUN, L33 DRILL PECK | - | SUPERSONIC L19→L10, HORN ATTACK L24→L15, WATERFALL L39→L17, FURY ATTACK L30→L24, HORN DRILL L48→L43, AGILITY L54→L48 |
| PONYTA | L25 DOUBLE KICK, L33 FLAMETHROWER, L45 FIRE BLAST | L35 GROWL | STOMP L32→L19, AGILITY L48→L35, FIRE SPIN L39→L36, TAKE DOWN L43→L40 |
| RAPIDASH | L25 DOUBLE KICK, L33 FLAMETHROWER, L45 FIRE BLAST, L50 HI JUMP KICK | - | STOMP L32→L19, GROWL L35→L28, AGILITY L55→L35, FIRE SPIN L39→L36, TAKE DOWN L47→L40 |
| RATTATA | L9 BITE, L24 DIG | - | FOCUS ENERGY L23→L19, SUPER FANG L34→L28 |
| RATICATE | L9 BITE, L24 DIG | - | FOCUS ENERGY L27→L19, SUPER FANG L41→L28 |
| NIDORINO | L21 BITE, L24 DIG, L32 SLUDGE, L40 EARTHQUAKE | - | - |
| NIDORINA | L21 HEADBUTT, L24 DIG, L32 SLUDGE, L40 EARTHQUAKE | L8 SCRATCH | POISON STING L19→L6, BITE L36→L8, FURY SWIPES L46→L36 |
| GEODUDE | L21 DIG, L40 ROCK SLIDE | - | DEFENSE CURL L11→L6, ROCK THROW L16→L12, SELFDESTRUCT L21→L31, EARTHQUAKE L31→L45, EXPLOSION L36→L48 |
| PORYGON | L24 SHARPEN, L40 BARRIER, L50 HYPER BEAM | - | PSYBEAM L23→L12, RECOVER L28→L20, TRI ATTACK L42→L28, AGILITY L35→L32 |
| AERODACTYL | L27 ROCK THROW, L32 WING ATTACK, L40 ROCK SLIDE | - | BITE L38→L15, SUPERSONIC L33→L22, TAKE DOWN L45→L43, HYPER BEAM L54→L50 |
| MAGNEMITE | L27 REFLECT, L33 THUNDERBOLT, L50 THUNDER | - | THUNDERSHOCK L25→L6, SUPERSONIC L29→L11, SONICBOOM L21→L16, THUNDER WAVE L35→L21, SWIFT L41→L24, SCREECH L47→L43 |
| CHARMANDER | L19 FIRE PUNCH, L23 BITE, L50 SLAM | - | LEER L15→L13, RAGE L22→L17, SLASH L30→L33 |
| SQUIRTLE | L21 BUBBLEBEAM, L27 BODY SLAM, L33 WATERFALL, L45 ICE BEAM | - | BUBBLE L8→L5, WATER GUN L15→L10, BITE L22→L15, WITHDRAW L28→L31, SKULL BASH L35→L42, HYDRO PUMP L42→L52 |
| CHARMELEON | L19 FIRE PUNCH, L23 BITE, L48 SLAM | - | LEER L15→L13, RAGE L24→L17, FLAMETHROWER L42→L40 |
| WARTORTLE | L21 BUBBLEBEAM, L27 BODY SLAM, L33 WATERFALL, L45 ICE BEAM | - | BUBBLE L8→L5, WATER GUN L15→L10, BITE L24→L15, SKULL BASH L39→L42, HYDRO PUMP L47→L52 |
| CHARIZARD | L19 FIRE PUNCH, L23 BITE, L36 WING ATTACK, L48 SLAM | - | LEER L15→L13, RAGE L24→L17, SLASH L36→L33, FLAMETHROWER L46→L42, FIRE SPIN L55→L56 |
| ODDISH | L8 LEECH SEED, L13 ABSORB, L25 MEGA DRAIN, L40 SLUDGE | - | POISONPOWDER L15→L5, STUN SPORE L17→L16, ACID L24→L21, SLEEP POWDER L19→L30, PETAL DANCE L33→L35, SOLARBEAM L46→L50 |
| GLOOM | L8 LEECH SEED, L13 ABSORB, L25 MEGA DRAIN, L40 SLUDGE | - | POISONPOWDER L15→L5, STUN SPORE L17→L16, ACID L28→L21, SLEEP POWDER L19→L30, PETAL DANCE L38→L35, SOLARBEAM L52→L50 |
| VILEPLUME | L8 LEECH SEED, L13 ABSORB, L21 ACID, L25 MEGA DRAIN, L35 PETAL DANCE, L40 SLUDGE, L50 SOLARBEAM | - | POISONPOWDER L15→L5, STUN SPORE L17→L16, SLEEP POWDER L19→L30 |
| BELLSPROUT | L27 HEADBUTT, L36 SLUDGE | L42 SLAM | POISONPOWDER L15→L13, ACID L26→L25, RAZOR LEAF L33→L29, WRAP L13→L43, SLEEP POWDER L18→L48 |
| WEEPINBELL | L27 HEADBUTT, L36 SLUDGE | L15 POISONPOWDER, L49 SLAM | STUN SPORE L23→L21, ACID L29→L25, RAZOR LEAF L38→L29, WRAP L13→L43, SLEEP POWDER L18→L48 |
| VICTREEBEL | L14 VINE WHIP, L21 STUN SPORE, L25 ACID, L27 HEADBUTT, L29 RAZOR LEAF, L36 SLUDGE | - | POISONPOWDER L15→L13, WRAP L13→L43, SLEEP POWDER L18→L48 |

### 3.6 Trainers

Sources: `data/trainers/parties.asm`, `special_moves.asm`, `pic_pointers_money.asm`, `names.asm`, `constants/trainer_constants.asm`. Entries are aligned by class and party number (the last argument of the map's `OPP_<class>, N`). In each party, `SPECIES Lnn`; `{k=MOVE}` means the custom move table writes MOVE into move slot k of that party member (it replaces the move the species would have by level; the resulting full moveset was not computed). A trailing `(= old #j)` means the new party equals old party j, which shows a renumbering. A party whose location comment differs shows `old → new`. AI layers per class are in Part 1.

Counts: 421 parties in Legacy (396 originally). 330 entries differ (302 changed parties, 26 new, 1 removed, 1 only custom-moves). Unchanged entries are omitted from the general table. The bosses below list every entry. Jessie and James are the four Rocket parties commented "Jessie & James"; the general table shows them under ROCKET.

#### Trainer classes and prize money

Money is base × level of the last Pokémon. Original classes 47, Legacy 51. Removed: UNUSED_JUGGLER (id 13) and CHIEF; added SMITH, CRAIG, WEEBRA, JANINE, NURSE JOY, OFF.JENNY. Thirteen classes from FISHER to PROF_OAK shift down one id (14 → 13 … 26 → 25), because UNUSED_JUGGLER is gone; SMITH and CRAIG take ids 26 and 27, where CHIEF sat. Other prize money is unchanged. The prize is then raised to at least ¥5000 after the battle (local tweak, see Part 6).

| Class | Status | Id | Name | Picture | Base money |
|---|---|---|---|---|---|
| SMITH | new | 26 | - → SMITH | - → PKMNTrainerMPic | - → 9900 |
| CRAIG | new | 27 | - → CRAIG | - → PKMNTrainerMPic | - → 9900 |
| WEEBRA | new | 48 | - → WEEBRA | - → PKMNTrainerFPic | - → 9900 |
| JANINE | new | 49 | - → JANINE | - → JaninePic | - → 3500 |
| NURSE JOY | new | 50 | - → NURSE JOY | - → JoyPic | - → 9900 |
| OFF.JENNY | new | 51 | - → OFF.JENNY | - → JennyPic | - → 9900 |
| CHIEF | removed | 27 → - | CHIEF | ChiefPic | 3000 |
| UNUSED_JUGGLER | removed | 13 → - | JUGGLER | JugglerPic | 3500 |

#### Bosses (full tables)

Gym leaders (Brock, Misty, Lt. Surge, Erika, Koga, Blaine, Sabrina, Giovanni, Janine) hold the gym party first and the rematch parties after it. Elite Four, rival fights, Oak and the new special trainers follow.

##### BROCK

Class `BROCK`, id 34 → 34; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | GEODUDE L10, ONIX L12 {3=BIND,4=BIDE} | GEODUDE L10 {3=ROCK THROW}, ONIX L12 {1=CONSTRICT,3=BIDE,4=BIND} | custom moves only changed |
| 2 | Rematch | - | OMASTAR L64 {1=BLIZZARD}, ONIX L65 {1=FISSURE}, KABUTOPS L64, GOLEM L64 {1=BODY SLAM}, NINETALES L64 {2=SOLARBEAM,3=CONFUSE RAY}, AERODACTYL L65 {1=FLY,3=EARTHQUAKE,4=DOUBLE-EDGE} | new entry |

##### MISTY

Class `MISTY`, id 35 → 35; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | STARYU L18, STARMIE L21 {4=BUBBLEBEAM} | PSYDUCK L19, GOLDEEN L18 {1=TAIL WHIP}, STARMIE L21 | party changed |
| 2 | Rematch | - | SEADRA L64 {1=ICE BEAM,2=DOUBLE TEAM}, GOLDUCK L65 {1=BLIZZARD}, LAPRAS L64 {1=PSYCHIC,2=THUNDER}, BLASTOISE L64 {1=SURF,2=EARTHQUAKE,4=REFLECT}, VAPOREON L64 {1=SUBSTITUTE,3=BLIZZARD}, STARMIE L65 {1=SURF,3=RECOVER,4=THUNDERBOLT} | new entry |

##### LT.SURGE

Class `LT_SURGE`, id 36 → 36; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | RAICHU L28 {1=THUNDERBOLT,2=MEGA PUNCH,3=MEGA KICK,4=GROWL} | RAICHU L29 {1=THUNDERBOLT,2=THUNDER WAVE,3=BODY SLAM,4=SURF} | party changed |
| 2 | Rematch | - | ELECTRODE L64 {2=THUNDER WAVE}, MAGNETON L65 {1=THUNDER WAVE,3=REFLECT}, JOLTEON L64 {1=HEADBUTT,2=DIG}, PORYGON L64 {1=THUNDER,2=BLIZZARD,3=RECOVER}, ELECTABUZZ L64 {1=ICE PUNCH,3=PSYCHIC}, RAICHU L65 {1=SURF,2=CUT,3=THUNDER,4=THUNDER WAVE} | new entry |

##### ERIKA

Class `ERIKA`, id 37 → 37; parties 1 → 4.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | TANGELA L30 {3=MEGA DRAIN}, WEEPINBELL L32 {1=RAZOR LEAF}, GLOOM L32 {1=PETAL DANCE} | TANGELA L33 {1=BIND}, VICTREEBEL L34, IVYSAUR L31 {1=RAZOR LEAF,2=ACID,3=LEECH SEED}, VILEPLUME L35 {1=ACID,2=SOLARBEAM,3=STUN SPORE,4=SLEEP POWDER} | party changed |
| 2 | - | - | TANGELA L41 {1=BIND,2=BODY SLAM}, VICTREEBEL L42 {1=SWORDS DANCE,2=WRAP}, VENUSAUR L42 {1=RAZOR LEAF,2=LEECH SEED,3=SLUDGE}, VILEPLUME L43 {2=SLEEP POWDER} | new entry |
| 3 | - | - | TANGELA L48 {2=STUN SPORE,3=SOLARBEAM}, VICTREEBEL L49 {4=SWORDS DANCE}, VENUSAUR L48 {2=SOLARBEAM,3=LEECH SEED}, EXEGGUTOR L49 {1=REFLECT}, VILEPLUME L50 {1=LEECH SEED} | new entry |
| 4 | Rematch | - | TANGELA L64 {3=STUN SPORE}, VENUSAUR L64 {2=LEECH SEED,3=SLEEP POWDER,4=RAZOR LEAF}, PARASECT L64 {1=LEECH LIFE,3=SOLARBEAM}, EXEGGUTOR L64 {1=MEGA DRAIN,2=SUBSTITUTE}, VICTREEBEL L65 {1=MEGA DRAIN,3=GROWTH}, VILEPLUME L65 {2=LEECH SEED,3=SUBSTITUTE,4=MEGA DRAIN} | new entry |

##### KOGA

Class `KOGA`, id 38 → 38; parties 1 → 3.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | VENONAT L44 {1=TOXIC,2=TACKLE}, VENONAT L46 {1=TOXIC,3=SUPERSONIC}, VENONAT L48 {1=TOXIC,2=DOUBLE-EDGE}, VENOMOTH L50 {1=LEECH LIFE,2=DOUBLE TEAM,3=PSYCHIC,4=TOXIC} | GOLBAT L42 {2=TOXIC,3=BITE}, MUK L42 {1=ACID ARMOR,3=MEGA DRAIN}, TENTACRUEL L41 {1=SURF,2=ICE BEAM,4=SLUDGE}, VENOMOTH L43 {1=SOLARBEAM,2=DOUBLE TEAM,3=TOXIC} | party changed |
| 2 | - | - | GOLBAT L49 {1=TOXIC,2=CONFUSE RAY,4=BITE}, MUK L48 {2=MEGA DRAIN,4=ACID ARMOR}, TENTACRUEL L49 {2=SURF,3=ICE BEAM}, WEEZING L48 {2=SLUDGE,3=THUNDERBOLT}, VENOMOTH L50 {1=SOLARBEAM,2=DOUBLE TEAM,3=TOXIC} | new entry |
| 3 | Rematch | - | GOLBAT L64 {1=FLY,2=TOXIC,3=DOUBLE TEAM,4=CONFUSE RAY}, MUK L64 {3=MEGA DRAIN,4=MINIMIZE}, TENTACRUEL L64 {1=SURF,3=BLIZZARD,4=REFLECT}, WEEZING L65 {2=FIRE BLAST,3=THUNDERBOLT,4=SLUDGE}, ARBOK L64 {2=EARTHQUAKE,3=ROCK SLIDE}, VENOMOTH L65 {1=DOUBLE TEAM,4=LEECH LIFE} | new entry |

##### BLAINE

Class `BLAINE`, id 39 → 39; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | NINETALES L48 {1=FLAMETHROWER,4=CONFUSE RAY}, RAPIDASH L50, ARCANINE L54 {1=FLAMETHROWER,2=FIRE BLAST,3=REFLECT} | RAPIDASH L52, CHARIZARD L51 {1=FIRE BLAST,2=WING ATTACK,3=SLASH,4=SEISMIC TOSS}, NINETALES L51 {1=FIRE BLAST,2=CONFUSE RAY,3=SOLARBEAM}, ARCANINE L52 {1=FIRE BLAST,2=DOUBLE-EDGE,3=DIG}, MAGMAR L53 {1=FIRE BLAST,2=PSYCHIC,3=CONFUSE RAY,4=THUNDERPUNCH} | party changed |
| 2 | Rematch | - | RAPIDASH L64 {2=AGILITY,3=SOLARBEAM,4=HORN DRILL}, FLAREON L64 {4=DIG}, CHARIZARD L64 {2=FIRE BLAST,3=EARTHQUAKE,4=SWORDS DANCE}, NINETALES L64 {2=CONFUSE RAY,3=SOLARBEAM}, ARCANINE L65 {1=FIRE BLAST,2=DIG,3=DOUBLE-EDGE}, MAGMAR L65 {1=THUNDERPUNCH,2=PSYCHIC,3=CONFUSE RAY} | new entry |

##### SABRINA

Class `SABRINA`, id 40 → 40; parties 1 → 3.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | ABRA L50 {1=FLASH}, KADABRA L50 {1=KINESIS,4=PSYWAVE}, ALAKAZAM L50 {1=PSYWAVE} | ABRA L50 {1=PSYCHIC}, HYPNO L48 {2=PSYWAVE}, MR.MIME L49 {1=LIGHT SCREEN,2=MIMIC}, KADABRA L50 {1=REFLECT,2=PSYWAVE,3=PSYCHIC,4=RECOVER}, ALAKAZAM L50 {1=THUNDER WAVE} | party changed |
| 2 | - | - | ABRA L43 {1=PSYCHIC}, MR.MIME L42 {1=SUBSTITUTE,2=MIMIC,3=SUBSTITUTE,4=PSYCHIC}, KADABRA L43 {1=PSYWAVE}, ALAKAZAM L43 {1=THUNDER WAVE} | new entry |
| 3 | Rematch | - | MR.MIME L65 {1=THUNDERBOLT,4=THUNDER WAVE}, HYPNO L64 {1=SUBSTITUTE,2=PSYWAVE}, SLOWBRO L64 {1=SURF,2=REFLECT}, JYNX L64 {1=LOVELY KISS,2=DREAM EATER,3=BUBBLEBEAM}, GENGAR L64 {1=PSYCHIC,3=DOUBLE TEAM,4=MEGA DRAIN}, ALAKAZAM L65 {1=THUNDER WAVE} | new entry |

##### GIOVANNI

Class `GIOVANNI`, id 29 → 29; parties 3 → 3.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Rocket Hideout B4F | ONIX L25, RHYHORN L24, PERSIAN L29 | ONIX L29 {1=ROCK THROW,2=DIG,3=SCREECH,4=TAKE DOWN}, KANGASKHAN L31 {1=MEGA PUNCH,2=SUBMISSION}, MAROWAK L30 {1=BONE CLUB,2=HEADBUTT,3=CUT}, PERSIAN L32 {1=TAKE DOWN,2=BUBBLEBEAM,3=THUNDERBOLT} | party changed |
| 2 | Silph Co. 11F | NIDORINO L37, PERSIAN L35, RHYHORN L37, NIDOQUEEN L41 | KINGLER L44 {1=CRABHAMMER,2=CUT,3=BODY SLAM}, KANGASKHAN L44 {1=ICE PUNCH,2=ROCK SLIDE,3=SUBMISSION}, MACHOKE L45 {1=DIG,3=ROCK SLIDE}, GOLEM L44 {1=EARTHQUAKE,2=ROCK SLIDE,3=EXPLOSION}, PERSIAN L47 {1=SLASH,2=BUBBLEBEAM,3=THUNDERBOLT} | party changed |
| 3 | Viridian Gym | DUGTRIO L50 {3=FISSURE}, PERSIAN L53 {2=DOUBLE TEAM}, NIDOQUEEN L53 {1=EARTHQUAKE,3=THUNDER}, NIDOKING L55 {1=EARTHQUAKE,2=LEER,3=THUNDER}, RHYDON L55 {1=ROCK SLIDE,4=EARTHQUAKE} | DUGTRIO L53 {1=EARTHQUAKE,2=SLASH,3=FISSURE,4=ROCK SLIDE}, NIDOQUEEN L54 {1=EARTHQUAKE,2=ICE BEAM,3=THUNDERBOLT,4=BODY SLAM}, PERSIAN L55 {1=SLASH,2=HYPER BEAM,3=BUBBLEBEAM,4=THUNDERBOLT}, NIDOKING L54 {1=EARTHQUAKE,2=BLIZZARD,3=THUNDER,4=SLUDGE}, RHYDON L55 {1=ROCK SLIDE,2=EARTHQUAKE,3=SUBMISSION,4=THUNDERBOLT} | party changed |

##### JANINE

Class `JANINE`, id new → 49; parties 0 → 1.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Fuchsia Gym | - | GOLBAT L40, VENOMOTH L40, NIDOQUEEN L40 | new entry |

##### LORELEI

Class `LORELEI`, id 44 → 44; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | DEWGONG L54 {1=BUBBLEBEAM}, CLOYSTER L53 {3=ICE BEAM}, SLOWBRO L54 {1=PSYCHIC,2=SURF}, JYNX L56 {3=LOVELY KISS}, LAPRAS L56 {3=BLIZZARD} | SLOWBRO L56 {1=EARTHQUAKE,2=BLIZZARD}, CLOYSTER L55 {1=SURF,3=EXPLOSION}, DEWGONG L55 {1=SURF,2=REST}, JYNX L56 {2=BUBBLEBEAM,3=LOVELY KISS}, LAPRAS L57 {1=THUNDERBOLT,3=SURF} | party changed |
| 2 | Rematch | - | WIGGLYTUFF L70 {4=BLIZZARD}, STARMIE L71 {1=THUNDER WAVE,3=THUNDER,4=SURF}, CLOYSTER L71 {3=TOXIC,4=EXPLOSION}, OMASTAR L70 {1=BLIZZARD,3=HORN DRILL}, EXEGGUTOR L70 {1=LEECH SEED}, LAPRAS L72 {1=CONFUSE RAY,2=PSYCHIC,3=SURF} | new entry |

##### BRUNO

Class `BRUNO`, id 33 → 33; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | ONIX L53 {1=ROCK SLIDE,2=SCREECH,4=DIG}, HITMONCHAN L55 {3=FIRE PUNCH,4=DOUBLE TEAM}, HITMONLEE L55 {1=DOUBLE KICK,2=MEGA KICK,4=DOUBLE TEAM}, ONIX L56 {1=ROCK SLIDE,2=SCREECH,4=EARTHQUAKE}, MACHAMP L58 {2=KARATE CHOP,3=STRENGTH} | HITMONCHAN L57 {3=ICE PUNCH,4=THUNDERPUNCH}, POLIWRATH L56 {1=ICE BEAM}, HITMONLEE L57 {1=BODY SLAM}, ONIX L56 {1=EXPLOSION}, MACHAMP L58 {1=BODY SLAM,2=ROCK SLIDE,3=EARTHQUAKE} | party changed |
| 2 | Rematch | - | CLEFABLE L71 {1=SOFTBOILED,2=PSYCHIC,3=ICE BEAM,4=THUNDERBOLT}, MUK L71 {3=MINIMIZE,4=FIRE BLAST}, SLOWBRO L70 {1=DOUBLE TEAM,2=SURF}, HITMONLEE L72 {1=BODY SLAM,2=DOUBLE TEAM,4=METRONOME}, RHYDON L72 {3=BODY SLAM,4=SURF}, MACHAMP L73 {1=EARTHQUAKE,2=HYPER BEAM,3=ROCK SLIDE} | new entry |

##### AGATHA

Class `AGATHA`, id 46 → 46; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | GENGAR L56 {2=SUBSTITUTE,3=LICK,4=MEGA DRAIN}, GOLBAT L56 {2=TOXIC,4=LEECH LIFE}, HAUNTER L55 {2=LICK}, ARBOK L58 {1=WRAP}, GENGAR L60 {2=PSYCHIC} | GENGAR L57 {1=MEGA DRAIN}, GOLBAT L58 {1=FLY,2=TOXIC,4=DOUBLE TEAM}, MAROWAK L57 {1=SWORDS DANCE,2=BODY SLAM,3=ROCK SLIDE}, ARBOK L58 {2=SUBSTITUTE}, GENGAR L59 {1=PSYCHIC,3=MEGA DRAIN,4=THUNDER} | party changed |
| 2 | Rematch | - | JYNX L71 {2=LOVELY KISS,3=REFLECT}, GYARADOS L71 {1=FIRE BLAST,2=THUNDERBOLT,3=SURF}, ALAKAZAM L72 {1=THUNDER WAVE,4=SUBSTITUTE}, VENUSAUR L71 {1=SLEEP POWDER,2=DOUBLE-EDGE,3=LEECH SEED}, ARBOK L72 {2=EARTHQUAKE}, GENGAR L73 {1=CONFUSE RAY,3=EXPLOSION,4=THUNDERBOLT} | new entry |

##### LANCE

Class `LANCE`, id 47 → 47; parties 1 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | GYARADOS L58 {1=DRAGON RAGE}, DRAGONAIR L56 {1=THUNDER WAVE,3=THUNDERBOLT}, DRAGONAIR L56 {1=BUBBLEBEAM,2=WRAP,3=ICE BEAM}, AERODACTYL L60 {1=WING ATTACK,2=SWIFT,3=FLY}, DRAGONITE L62 {1=BLIZZARD,2=FIRE BLAST,3=THUNDER} | DRAGONITE L61 {1=WRAP,3=THUNDER WAVE}, GYARADOS L60 {1=FLY,2=SURF,3=SLAM}, CHARIZARD L60 {3=HYPER BEAM,4=EARTHQUAKE}, AERODACTYL L61 {3=EARTHQUAKE}, DRAGONITE L62 {1=BLIZZARD,2=FIRE BLAST,3=THUNDER} | party changed |
| 2 | Rematch | - | ARCANINE L73 {1=DRAGON RAGE,2=FIRE BLAST,3=HYPER BEAM,4=DIG}, ELECTABUZZ L73 {1=THUNDER WAVE,4=PSYCHIC}, SNORLAX L74 {1=SELFDESTRUCT,2=EARTHQUAKE,3=REFLECT}, CHARIZARD L74 {1=SLASH,2=FIRE BLAST,3=EARTHQUAKE,4=DOUBLE TEAM}, KANGASKHAN L72 {1=HYPER BEAM,2=SUBMISSION,3=EARTHQUAKE,4=ROCK SLIDE}, DRAGONITE L75 {1=THUNDER,2=THUNDER WAVE,3=BLIZZARD} | new entry |

##### RIVAL1

Class `RIVAL1`, id 25 → 24; parties 3 → 3.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Oak's Lab | EEVEE L5 | EEVEE L5 | unchanged |
| 2 | Route 22 | SPEAROW L9, EEVEE L8 | SPEAROW L9, EEVEE L8 | unchanged |
| 3 | Cerulean City | SPEAROW L18, SANDSHREW L15, RATTATA L15, EEVEE L17 | SPEAROW L18, RATTATA L15, BELLSPROUT L15, EEVEE L19 | party changed |

##### RIVAL2

Class `RIVAL2`, id 42 → 42; parties 10 → 10.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | SS Anne 2F | SPEAROW L19, RATTATA L16, SANDSHREW L18, EEVEE L20 | RATICATE L20, WEEPINBELL L22, SANDSHREW L21, EEVEE L24 | party changed |
| 2 | Pokémon Tower 2F | FEAROW L25, SHELLDER L23, VULPIX L22, SANDSHREW L20, EEVEE L25 | FEAROW L34, SHELLDER L32, GROWLITHE L32, KADABRA L33, JOLTEON L35 | party changed |
| 3 | Pokémon Tower 2F | FEAROW L25, MAGNEMITE L23, SHELLDER L22, SANDSHREW L20, EEVEE L25 | FEAROW L34, MAGNEMITE L32, KADABRA L33, SHELLDER L32, FLAREON L35 | party changed |
| 4 | Pokémon Tower 2F | FEAROW L25, VULPIX L23, MAGNEMITE L22, SANDSHREW L20, EEVEE L25 | FEAROW L34, VULPIX L32, KADABRA L33, SCYTHER L32, VAPOREON L35 | party changed |
| 5 | Silph Co. 7F | SANDSLASH L38, NINETALES L35, CLOYSTER L37, KADABRA L35, JOLTEON L40 | PARASECT L43 {4=LEECH LIFE}, GYARADOS L44 {1=SURF,2=ICE BEAM,3=DOUBLE-EDGE,4=FLY}, RHYDON L43 {1=HORN DRILL,2=BODY SLAM,3=EARTHQUAKE}, ALAKAZAM L44 {1=THUNDER WAVE,4=TRI ATTACK}, JOLTEON L46 {1=DIG,4=THUNDER WAVE} | party changed |
| 6 | Silph Co. 7F | SANDSLASH L38, CLOYSTER L35, MAGNETON L37, KADABRA L35, FLAREON L40 | ELECTABUZZ L43 {1=THUNDER WAVE,2=PSYCHIC}, CLOYSTER L44 {1=SELFDESTRUCT,2=TOXIC,3=SURF}, DODRIO L43 {1=FLY,3=SUBSTITUTE}, ALAKAZAM L44 {1=TRI ATTACK}, FLAREON L46 {1=DIG,3=SAND-ATTACK} | party changed |
| 7 | Silph Co. 7F | SANDSLASH L38, MAGNETON L35, NINETALES L37, KADABRA L35, VAPOREON L40 | VICTREEBEL L43 {1=SWORDS DANCE}, PORYGON L44 {1=THUNDERBOLT,2=ICE BEAM,3=RECOVER,4=REFLECT}, PRIMEAPE L43 {2=DIG,3=ROCK SLIDE,4=BODY SLAM}, ALAKAZAM L44 {1=DOUBLE TEAM,4=TRI ATTACK}, VAPOREON L46 {2=SURF,4=REST} | party changed |
| 8 | Route 22 | SANDSLASH L47, EXEGGCUTE L45, NINETALES L45, CLOYSTER L47, KADABRA L50, JOLTEON L53 | JOLTEON L55 {2=THUNDERBOLT,4=HEADBUTT}, PIDGEOT L53 {1=DOUBLE-EDGE,2=SKY ATTACK,3=TOXIC,4=DOUBLE TEAM}, EXEGGUTOR L52 {1=SOFTBOILED,2=SOLARBEAM,3=LEECH SEED,4=SLEEP POWDER}, MAROWAK L52 {1=SWORDS DANCE,3=BLIZZARD,4=ROCK SLIDE}, ARCANINE L54 {1=HYPER BEAM,2=DIG,4=REFLECT}, ALAKAZAM L54 {1=TRI ATTACK,4=THUNDER WAVE} | party changed |
| 9 | Route 22 | SANDSLASH L47, EXEGGCUTE L45, CLOYSTER L45, MAGNETON L47, KADABRA L50, FLAREON L53 | FEAROW L54 {1=SKY ATTACK,2=DOUBLE-EDGE,3=TOXIC,4=DOUBLE TEAM}, MAGNETON L52 {4=THUNDER WAVE}, GOLDUCK L53 {1=ICE BEAM}, ALAKAZAM L54 {1=TRI ATTACK,4=THUNDER WAVE}, MAROWAK L52 {1=BLIZZARD,2=FLAMETHROWER,3=EARTHQUAKE,4=ROCK SLIDE}, FLAREON L55 {2=FLAMETHROWER,3=DIG,4=SUBSTITUTE} | party changed |
| 10 | Route 22 | SANDSLASH L47, EXEGGCUTE L45, MAGNETON L45, NINETALES L47, KADABRA L50, VAPOREON L53 | PIDGEOT L53 {1=DOUBLE-EDGE,2=TOXIC}, MACHAMP L54 {2=BODY SLAM,4=EARTHQUAKE}, ALAKAZAM L54 {1=TRI ATTACK,4=THUNDER WAVE}, NINETALES L52 {1=SOLARBEAM,4=CONFUSE RAY}, SCYTHER L52 {4=SWORDS DANCE}, VAPOREON L55 {1=SURF,4=ICE BEAM} | party changed |

##### RIVAL3

Class `RIVAL3`, id 43 → 43; parties 3 → 4.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Champion's Room | SANDSLASH L61 {3=EARTHQUAKE}, ALAKAZAM L59 {4=KINESIS}, EXEGGUTOR L61 {4=LEECH SEED}, CLOYSTER L61 {1=ICE BEAM}, NINETALES L63 {1=CONFUSE RAY,4=FIRE SPIN}, JOLTEON L65 {3=QUICK ATTACK} | ALAKAZAM L63 {1=THUNDER WAVE,4=DOUBLE TEAM}, RHYDON L60 {3=HORN DRILL,4=SUBMISSION}, GYARADOS L61 {1=BLIZZARD,3=FLY}, ARCANINE L63 {1=FIRE BLAST,2=DIG,3=REST,4=HYPER BEAM}, EXEGGUTOR L62 {1=SOFTBOILED,4=REFLECT}, JOLTEON L65 {1=DOUBLE TEAM,2=HEADBUTT} | party changed |
| 2 | Champion's Room | SANDSLASH L61 {3=EARTHQUAKE}, ALAKAZAM L59 {4=KINESIS}, EXEGGUTOR L61 {4=LEECH SEED}, MAGNETON L61 {1=THUNDERBOLT}, CLOYSTER L63 {1=ICE BEAM}, FLAREON L65 {2=REFLECT,3=QUICK ATTACK} | MAGNETON L62 {1=THUNDER WAVE,3=REFLECT}, DODRIO L61 {1=DRILL PECK,2=HYPER BEAM,4=DOUBLE TEAM}, ALAKAZAM L63 {1=THUNDER WAVE}, SANDSLASH L60 {1=ROCK SLIDE,2=CUT}, CLOYSTER L62 {2=EXPLOSION,3=DOUBLE TEAM}, FLAREON L65 {1=REFLECT,2=BODY SLAM,3=DIG} | party changed |
| 3 | Champion's Room | SANDSLASH L61 {3=EARTHQUAKE}, ALAKAZAM L59 {4=KINESIS}, EXEGGUTOR L61 {4=LEECH SEED}, NINETALES L61 {1=CONFUSE RAY,4=FIRE SPIN}, MAGNETON L63 {1=THUNDERBOLT}, VAPOREON L65 {1=AURORA BEAM,3=QUICK ATTACK} | MACHAMP L60 {1=EARTHQUAKE,2=ROCK SLIDE}, PIDGEOT L61 {1=TOXIC,2=HYPER BEAM,4=DOUBLE TEAM}, NINETALES L62 {1=PSYWAVE,2=SOLARBEAM}, VICTREEBEL L62 {1=MEGA DRAIN}, ALAKAZAM L63 {1=DOUBLE TEAM}, VAPOREON L65 {1=BLIZZARD,2=REFLECT} | party changed |
| 4 | Rematch | - | ALAKAZAM L77 {1=THUNDER WAVE}, MACHAMP L76 {1=ROCK SLIDE,2=EARTHQUAKE,3=BODY SLAM}, GYARADOS L75 {1=DOUBLE TEAM,3=BODY SLAM,4=BLIZZARD}, PIDGEOT L74 {1=TOXIC,2=HYPER BEAM,4=DOUBLE TEAM}, EXEGGUTOR L75 {1=REFLECT,2=LEECH SEED,4=SOFTBOILED}, ARCANINE L77 {1=FIRE BLAST,2=BODY SLAM,3=REST,4=DIG} | new entry |

##### PROF.OAK

Class `PROF_OAK`, id 26 → 25; parties 3 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Unused → Postgame Fight | TAUROS L66, EXEGGUTOR L67, ARCANINE L68, BLASTOISE L69, GYARADOS L70 | TAUROS L69 {1=HYPER BEAM,2=EARTHQUAKE,3=BLIZZARD,4=THUNDER}, CHARIZARD L70 {1=FIRE BLAST,2=EARTHQUAKE,3=SLASH,4=DOUBLE TEAM}, VENUSAUR L70 {2=SWORDS DANCE,3=EARTHQUAKE,4=SLEEP POWDER}, BLASTOISE L70 {1=REFLECT,2=EARTHQUAKE}, SNORLAX L69 {2=REST,2=AMNESIA,3=PSYCHIC}, NIDOKING L70 {1=EARTHQUAKE,2=ROCK SLIDE,3=SLUDGE,4=BLIZZARD} | party changed |
| 2 | Unused → Postgame Fight | TAUROS L66, EXEGGUTOR L67, ARCANINE L68, VENUSAUR L69, GYARADOS L70 | TAUROS L78 {1=HYPER BEAM,2=EARTHQUAKE,3=BLIZZARD,4=THUNDER}, ZAPDOS L77 {1=THUNDER WAVE}, ARTICUNO L77 {1=BUBBLEBEAM,4=REFLECT}, MOLTRES L77 {1=FIRE BLAST,2=SOLARBEAM}, SNORLAX L78 {1=AMNESIA,2=REFLECT,3=REST}, NIDOKING L81 {1=EARTHQUAKE,2=ROCK SLIDE,3=THUNDER,4=SLUDGE} | party changed |
| 3 | Unused | TAUROS L66, EXEGGUTOR L67, ARCANINE L68, CHARIZARD L69, GYARADOS L70 | - | removed entry |

##### SMITH

Class `SMITH`, id new → 26; parties 0 → 1.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | - | AERODACTYL L65 {1=SKY ATTACK,3=FIRE BLAST}, GENGAR L65 {1=MEGA DRAIN,3=PSYCHIC,4=THUNDERBOLT}, TENTACRUEL L65 {1=SURF,4=SWORDS DANCE}, ALAKAZAM L65 {1=THUNDER WAVE}, TAUROS L65 {1=BLIZZARD,2=FIRE BLAST,3=HYPER BEAM,4=EARTHQUAKE}, STARMIE L65 {1=RECOVER,3=SURF,4=THUNDERBOLT} | new entry |

##### CRAIG

Class `CRAIG`, id new → 27; parties 0 → 1.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Zapdos Fight | - | JOLTEON L55 {2=THUNDERBOLT,4=DIG}, AERODACTYL L55 {1=SKY ATTACK,3=EARTHQUAKE}, EXEGGUTOR L55 {1=MEGA DRAIN,2=SOFTBOILED,4=REFLECT}, SNORLAX L55 {1=SURF,2=PSYCHIC,4=AMNESIA}, CLOYSTER L55 {2=EXPLOSION,3=REFLECT}, ARCANINE L55 {1=HYPER BEAM,2=DIG,4=REFLECT} | new entry |

##### WEEBRA

Class `WEEBRA`, id new → 48; parties 0 → 1.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | - | - | SNORLAX L55 {1=METRONOME,4=EARTHQUAKE}, GENGAR L55 {1=PSYCHIC}, CHARIZARD L55 {1=FLY,2=CUT,4=HYPER BEAM}, VAPOREON L55 {1=TOXIC,2=REFLECT,3=ICE BEAM}, ONIX L55 {1=BODY SLAM}, MACHAMP L55 {1=SEISMIC TOSS,2=HYPER BEAM,3=METRONOME,4=EARTHQUAKE} | new entry |

##### NURSE JOY

Class `JOY`, id new → 50; parties 0 → 1.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Fuchsia Pokecenter | - | KANGASKHAN L65 {1=REST,2=DOUBLE TEAM,3=FISSURE}, SNORLAX L65 {2=ICE BEAM,3=AMNESIA,4=DOUBLE TEAM}, STARMIE L65 {1=RECOVER,3=THUNDER WAVE,4=SUBSTITUTE}, PORYGON L65 {1=REFLECT,2=BLIZZARD,3=RECOVER,4=THUNDER WAVE}, EXEGGUTOR L65 {1=SOFTBOILED,2=REFLECT,3=DREAM EATER}, CHANSEY L65 {1=SOFTBOILED,2=REFLECT,3=EGG BOMB,4=THUNDER WAVE} | new entry |

##### OFF.JENNY

Class `JENNY`, id new → 51; parties 0 → 1.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Vermilion City | - | PIDGEOT L65 {1=TAKE DOWN,4=TOXIC}, BLASTOISE L65 {1=SURF,2=EARTHQUAKE,4=BODY SLAM}, TANGELA L65 {2=SLEEP POWDER,3=MIMIC}, GENGAR L65 {1=PSYCHIC,4=THUNDERBOLT}, PARASECT L65 {4=LEECH LIFE}, ARCANINE L65 {1=REFLECT,2=FIRE BLAST,3=BODY SLAM,4=DIG} | new entry |

#### All other trainer classes (changed entries only)

##### YOUNGSTER

Class `YOUNGSTER`, id 1 → 1; parties 14 → 14.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 3 | Mt. Moon 1F | RATTATA L10, RATTATA L10, ZUBAT L10 | RATTATA L10, SANDSHREW L10, ZUBAT L10 | party changed |
| 5 | Route 25 | RATTATA L15, SPEAROW L15 | RATTATA L16, SPEAROW L16 | party changed |
| 7 | Route 25 | EKANS L14, SANDSHREW L14 | EKANS L16, SANDSHREW L16 | party changed |
| 8 | SS Anne 1F Rooms | NIDORAN♂ L21 | NIDORINO L21 | party changed |
| 11 | Route 11 | RATTATA L17, RATTATA L17, RATICATE L17 | RATTATA L17, RATTATA L17, RATICATE L20 | party changed |
| 14 | Route 9 | SANDSHREW L24 {4=FISSURE} | SANDSHREW L28 {4=FISSURE} | party changed |

##### BUG CATCHER

Class `BUG_CATCHER`, id 2 → 2; parties 15 → 16.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Viridian Forest | CATERPIE L7, CATERPIE L7 | CATERPIE L6, WEEDLE L6, CATERPIE L6 | party changed |
| 2 | Viridian Forest | METAPOD L6, CATERPIE L6, METAPOD L6 | METAPOD L7, CATERPIE L6, KAKUNA L7 | party changed |
| 3 | Viridian Forest | CATERPIE L10 | PINSIR L8, METAPOD L9 | party changed |
| 4 | Route 3 | CATERPIE L10, WEEDLE L10, CATERPIE L10 | METAPOD L8, KAKUNA L8, BUTTERFREE L10 | party changed |
| 6 | Route 3 | CATERPIE L11, METAPOD L11 | METAPOD L9, PARAS L9, METAPOD L9 | party changed |
| 7 | Mt. Moon 1F | WEEDLE L11, KAKUNA L11 | WEEDLE L10, BEEDRILL L10 | party changed |
| 8 | Mt. Moon 1F | CATERPIE L10, METAPOD L10, CATERPIE L10 | CATERPIE L10, BUTTERFREE L10 | party changed |
| 9 | Route 24 | CATERPIE L14, WEEDLE L14 | BUTTERFREE L13, BEEDRILL L13 | party changed |
| 10 | Route 6 | WEEDLE L16, CATERPIE L16, WEEDLE L16 | BUTTERFREE L18, BEEDRILL L18 | party changed |
| 11 | Route 6 | BUTTERFREE L20 | VENONAT L18, SCYTHER L18 | party changed |
| 13 | Route 9 | BEEDRILL L19, BEEDRILL L19 | VENONAT L23, PINSIR L23 | party changed |
| 14 | Route 9 | CATERPIE L20, WEEDLE L20, VENONAT L20 | BUTTERFREE L21, BEEDRILL L21, SCYTHER L21 | party changed |
| 15 | Viridian Forest | CATERPIE L8, METAPOD L8 {2=TACKLE,3=STRING SHOT} | CATERPIE L6, METAPOD L6 | party changed |
| 16 | Victory Road - Talos | - | SCYTHER L53, KABUTOPS L53, STARMIE L53, BLASTOISE L53 | new entry |

##### LASS

Class `LASS`, id 3 → 3; parties 19 → 19.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 4 | Route 4 | PARAS L31, PARAS L31, PARASECT L31 | PARASECT L30, GLOOM L30, PARASECT L30 | party changed |
| 8 | Route 24 | PIDGEY L14, NIDORAN♀ L14 | JIGGLYPUFF L15, ODDISH L15 | party changed |
| 9 | Route 25 | NIDORAN♂ L15, NIDORAN♀ L15 | WIGGLYTUFF L16 | party changed |
| 10 | Route 25 | ODDISH L13, PIDGEY L13, ODDISH L13 | ODDISH L16, PIDGEY L16, ODDISH L16 | party changed |
| 11 | SS Anne 1F Rooms | PIDGEY L18, NIDORAN♀ L18 | PIDGEY L18, NIDORINA L18 | party changed |
| 12 | SS Anne 2F Rooms | JIGGLYPUFF L20 | JIGGLYPUFF L21 | party changed |
| 13 | Route 8 | NIDORAN♀ L23, NIDORINA L23 | WEEPINBELL L26, NIDORINA L26 | party changed |
| 14 | Route 8 | MEOWTH L24, MEOWTH L24, MEOWTH L24 | MEOWTH L27, LICKITUNG L27, NIDORINA L27 | party changed |
| 15 | Route 8 | PIDGEY L19, RATTATA L19, NIDORAN♀ L19, MEOWTH L19, NIDORAN♂ L19 | PIDGEOTTO L24, RATICATE L24, NIDORINA L24, MEOWTH L24, NIDORINO L24 | party changed |
| 16 | Route 8 | CLEFAIRY L22, CLEFAIRY L22 | CLEFAIRY L26, CLEFABLE L26 | party changed |
| 17 | Celadon Gym | BELLSPROUT L23, WEEPINBELL L23 | GLOOM L28, WEEPINBELL L28 | party changed |
| 18 | Celadon Gym | ODDISH L23, GLOOM L23 | PARASECT L29, EXEGGCUTE L29 | party changed |

##### SAILOR

Class `SAILOR`, id 4 → 4; parties 8 → 8.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | SS Anne Stern | MACHOP L18, SHELLDER L18 | MACHOP L19, KRABBY L19 | party changed |
| 2 | SS Anne Stern | MACHOP L17, TENTACOOL L17 | MACHOP L18, TENTACOOL L18 | party changed |
| 4 | SS Anne B1F Rooms | HORSEA L17, SHELLDER L17, TENTACOOL L17 | HORSEA L18, SHELLDER L18, TENTACOOL L18 | party changed |
| 5 | SS Anne B1F Rooms | TENTACOOL L18, STARYU L18 | KRABBY L19, STARYU L19 | party changed |
| 6 | SS Anne B1F Rooms | HORSEA L17, HORSEA L17, HORSEA L17 | HORSEA L18, STARYU L18, KRABBY L18 | party changed |

##### JR.TRAINER♂

Class `JR_TRAINER_M`, id 5 → 5; parties 10 → 10.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 2 | Route 24/Route 25 | RATTATA L14, EKANS L14 | DIGLETT L15, PSYDUCK L15 | party changed |
| 5 | Route 6 | SPEAROW L16, RATICATE L16 | MANKEY L17, RATICATE L17 | party changed |
| 8 | Route 9 | RATTATA L19, DIGLETT L19, EKANS L19, SANDSHREW L19 | RATICATE L21, DIGLETT L21, BELLSPROUT L21, SANDSHREW L21 | party changed |
| 9 | Route 12 | NIDORAN♂ L29, NIDORINO L29 | NIDORINA L29, NIDORINO L29 | party changed |
| 10 | Route 6 | WEEPINBELL L16 | HORSEA L16, BELLSPROUT L16 | party changed |

##### JR.TRAINER♀

Class `JR_TRAINER_F`, id 6 → 6; parties 25 → 25.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Cerulean Gym | GOLDEEN L19 | SEEL L19 | party changed |
| 3 | Route 6 | PIDGEY L16, PIDGEY L16, PIDGEY L16 | PIDGEY L16, SPEAROW L16, PIDGEY L16 | party changed |
| 5 | Route 9 | ODDISH L18, BELLSPROUT L18, ODDISH L18, BELLSPROUT L18 | ODDISH L21, BELLSPROUT L21, TANGELA L21, PIDGEOTTO L21 | party changed |
| 6 | Route 9 | MEOWTH L23 | MEOWTH L24 | party changed |
| 7 | Route 10 | JIGGLYPUFF L20, CLEFAIRY L20 | CLEFAIRY L25, WIGGLYTUFF L25 | party changed |
| 8 | Route 10 | PIDGEY L21, PIDGEOTTO L21 | PIDGEOTTO L26, FARFETCH'D L26 | party changed |
| 9 | Rock Tunnel B1F | JIGGLYPUFF L21, PIDGEY L21, MEOWTH L21 | JIGGLYPUFF L23, PIDGEOTTO L23, MEOWTH L23 | party changed |
| 10 | Rock Tunnel B1F | ODDISH L22, BULBASAUR L22 | GLOOM L24, IVYSAUR L24 | party changed |
| 11 | Celadon Gym | BULBASAUR L24, IVYSAUR L24 | BULBASAUR L29, IVYSAUR L29 | party changed |
| 12 | Route 13 | PIDGEY L24, MEOWTH L24, RATTATA L24, PIDGEY L24, MEOWTH L24 | POLIWHIRL L28, CLEFAIRY L28, WEEPINBELL L28, POLIWHIRL L28, MEOWTH L28 | party changed |
| 13 | Route 13 | POLIWAG L30, POLIWAG L30 | POLIWHIRL L29, SEAKING L29 | party changed |
| 14 | Route 13 | PIDGEY L27, MEOWTH L27, PIDGEY L27, PIDGEOTTO L27 | TANGELA L28, PERSIAN L28 | party changed |
| 15 | Route 13 | GOLDEEN L28, POLIWAG L28, HORSEA L28 | POLIWHIRL L29, SEADRA L29 | party changed |
| 16 | Route 20 | GOLDEEN L31, SEAKING L31 | SEAKING L41, SEAKING L41 | party changed |
| 17 | Rock Tunnel 1F | BELLSPROUT L22, CLEFAIRY L22 | WEEPINBELL L24, CLEFAIRY L24 | party changed |
| 18 | Rock Tunnel 1F | MEOWTH L20, ODDISH L20, PIDGEY L20 | MEOWTH L23, WARTORTLE L23, FEAROW L23 | party changed |
| 19 | Rock Tunnel 1F | PIDGEY L19, RATTATA L19, RATTATA L19, BELLSPROUT L19 | PIDGEOTTO L23, RATICATE L23, NIDORINA L23, WEEPINBELL L23 | party changed |
| 20 | Route 15 | GLOOM L28, ODDISH L28, ODDISH L28 | PSYDUCK L34, PERSIAN L34, GOLDUCK L34 | party changed |
| 21 | Route 15 | PIDGEY L29, PIDGEOTTO L29 | WEEPINBELL L36, POLIWRATH L36 | party changed |
| 22 | Route 15 | CLEFAIRY L33 | CLEFABLE L38 | party changed |
| 23 | Route 15 | BELLSPROUT L29, ODDISH L29, TANGELA L29 | TANGELA L35, PONYTA L35, SANDSLASH L35 | party changed |
| 24 | Route 20 | TENTACOOL L30, HORSEA L30, SEEL L30 | TENTACRUEL L40, SEADRA L40, DEWGONG L40 | party changed |
| 25 | Route 6 | CUBONE L20 | CUBONE L19 | party changed |

##### POKéMANIAC

Class `POKEMANIAC`, id 7 → 7; parties 7 → 7.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Route 10 | RHYHORN L30, LICKITUNG L30 | MAGMAR L43, JYNX L43, LAPRAS L43 | party changed |
| 2 | Route 10 | CUBONE L20, SLOWPOKE L20 | KANGASKHAN L27 | party changed |
| 3 | Rock Tunnel B1F | SLOWPOKE L20, SLOWPOKE L20, SLOWPOKE L20 | SLOWPOKE L23, LICKITUNG L23, SLOWPOKE L23 | party changed |
| 4 | Rock Tunnel B1F | CHARMANDER L22, CUBONE L22 | CHARMELEON L26, CUBONE L26 | party changed |
| 6 | Victory Road 2F | CHARMELEON L40, LAPRAS L40, LICKITUNG L40 | VENUSAUR L52, LAPRAS L52, LICKITUNG L52 | party changed |
| 7 | Rock Tunnel 1F | CUBONE L23, SLOWPOKE L23 | CUBONE L25, SLOWPOKE L25 | party changed |

##### SUPER NERD

Class `SUPER_NERD`, id 8 → 8; parties 12 → 12.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 2 | Mt. Moon B2F | GRIMER L12, VOLTORB L12, KOFFING L12 | GRIMER L12, VOLTORB L12, MAGNEMITE L12 | party changed |
| 3 | Route 8 | VOLTORB L20, KOFFING L20, VOLTORB L20, MAGNEMITE L20 | VOLTORB L26, KOFFING L26, VOLTORB L26, MAGNEMITE L26 | party changed |
| 4 | Route 8 | GRIMER L22, MUK L22, GRIMER L22 | GRIMER L27, PORYGON L27, GRIMER L27 | party changed |
| 5 | Route 8 | KOFFING L26 | KOFFING L28 | party changed |
| 9 | Cinnabar Gym | VULPIX L36, VULPIX L36, NINETALES L36 | VULPIX L49, NINETALES L49 | party changed |
| 10 | Cinnabar Gym | PONYTA L34, CHARMANDER L34, VULPIX L34, GROWLITHE L34 | PONYTA L53, CHARMELEON L53, VULPIX L53, GROWLITHE L53 | party changed |
| 11 | Cinnabar Gym | RAPIDASH L41 | RAPIDASH L52 | party changed |
| 12 | Cinnabar Gym | GROWLITHE L37, VULPIX L37 | CHARMELEON L50, FLAREON L50 | party changed |

##### HIKER

Class `HIKER`, id 9 → 9; parties 14 → 15.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 2 | Route 25 | MACHOP L15, GEODUDE L15 | MACHOP L16, GEODUDE L16 | party changed |
| 3 | Route 25 | GEODUDE L13, GEODUDE L13, MACHOP L13, GEODUDE L13 | GEODUDE L15, ZUBAT L15, MACHOP L15, GEODUDE L15 | party changed |
| 4 | Route 25 | ONIX L17 | ONIX L18 | party changed |
| 5 | Route 9 | GEODUDE L21, ONIX L21 | GEODUDE L24, ONIX L24 | party changed |
| 6 | Route 9 | GEODUDE L20, MACHOP L20, GEODUDE L20 | GEODUDE L22, MACHOP L22, GEODUDE L22 | party changed |
| 7 | Route 10 | GEODUDE L21, ONIX L21 | ZUBAT L25, ONIX L25, GOLBAT L25 | party changed |
| 8 | Route 10 | ONIX L19, GRAVELER L19 | RHYHORN L27, DUGTRIO L27 | party changed |
| 9 | Rock Tunnel B1F | GEODUDE L21, GEODUDE L21, GRAVELER L21 | GEODUDE L24, GEODUDE L24, GRAVELER L24 | party changed |
| 10 | Rock Tunnel B1F | GEODUDE L25 | GRAVELER L26 | party changed |
| 11 | Route 9/Rock Tunnel B1F | MACHOP L20, ONIX L20 | MACHOP L23, ONIX L23 | party changed |
| 12 | Rock Tunnel 1F | GEODUDE L19, MACHOP L19, GEODUDE L19, GEODUDE L19 | MACHOP L24, MACHOKE L25 | party changed |
| 13 | Rock Tunnel 1F | ONIX L20, ONIX L20, GEODUDE L20 | ONIX L24, SANDSHREW L24, ONIX L24 | party changed |
| 14 | Rock Tunnel 1F | GEODUDE L21, GRAVELER L21 | GEODUDE L24, GRAVELER L25 | party changed |
| 15 | Victory Road - Sable | - | AERODACTYL L52, PARASECT L52, JOLTEON L52, ARCANINE L52 | new entry |

##### BIKER

Class `BIKER`, id 10 → 10; parties 15 → 15.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Route 13 | KOFFING L28, KOFFING L28, KOFFING L28 | SHELLDER L29, WEEZING L29, CLOYSTER L29 | party changed |
| 2 | Route 14 | KOFFING L29, GRIMER L29 | SANDSLASH L30, MACHOKE L30 | party changed |
| 3 | Route 15 | KOFFING L25, KOFFING L25, WEEZING L25, KOFFING L25, GRIMER L25 | SANDSLASH L34, KOFFING L34, SANDSLASH L34, GRIMER L34 | party changed |
| 4 | Route 15 | KOFFING L28, GRIMER L28, WEEZING L28 | KOFFING L34, GRIMER L34, WEEZING L36 | party changed |
| 5 | Route 16 | GRIMER L29, KOFFING L29 | GRIMER L29, BEEDRILL L29 | party changed |
| 6 | Route 16 | WEEZING L33 | WEEZING L30 | party changed |
| 7 | Route 16 | GRIMER L26, GRIMER L26, GRIMER L26, GRIMER L26 | GRIMER L28, CHARMELEON L28, RHYHORN L28, GRIMER L28 | party changed |
| 8 | Route 17 | WEEZING L28, KOFFING L28, WEEZING L28 | WEEZING L33, KOFFING L33, WEEZING L33 | party changed |
| 9 | Route 17 | MUK L33 | MUK L35 | party changed |
| 10 | Route 17 | VOLTORB L29, VOLTORB L29 | ELECTRODE L32, MAGNETON L32 | party changed |
| 11 | Route 17 | WEEZING L29, MUK L29 | WEEZING L32, MUK L32 | party changed |
| 12 | Route 17 | KOFFING L25, WEEZING L25, KOFFING L25, KOFFING L25, WEEZING L25 | SANDSLASH L30, KRABBY L30, KOFFING L30, KINGLER L30 | party changed |
| 13 | Route 14 | KOFFING L26, KOFFING L26, GRIMER L26, KOFFING L26 | BEEDRILL L31, WEEZING L31, BEEDRILL L31 | party changed |
| 14 | Route 14 | GRIMER L28, GRIMER L28, KOFFING L28 | HITMONCHAN L32, GRIMER L32, KOFFING L32 | party changed |
| 15 | Route 14 | KOFFING L29, MUK L29 | HITMONLEE L32, MUK L32 | party changed |

##### BURGLAR

Class `BURGLAR`, id 11 → 11; parties 9 → 10.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 4 | Cinnabar Gym | GROWLITHE L36, VULPIX L36, NINETALES L36 | FLAREON L48, NINETALES L48 | party changed |
| 5 | Cinnabar Gym | PONYTA L41 | RAPIDASH L51 | party changed |
| 6 | Cinnabar Gym | VULPIX L37, GROWLITHE L37 | VULPIX L54, GROWLITHE L54 | party changed |
| 7 | Mansion 2F | CHARMANDER L34, CHARMELEON L34 | PRIMEAPE L44, MAGMAR L44 | party changed |
| 8 | Mansion 3F | NINETALES L38 | NINETALES L43 | party changed |
| 9 | Mansion B1F | GROWLITHE L34, PONYTA L34 | MACHOKE L44, RAPIDASH L44 | party changed |
| 10 | Victory Road - Disq | - | FLAREON L53, TENTACRUEL L53, NINETALES L53, DEWGONG L53 | new entry |

##### ENGINEER

Class `ENGINEER`, id 12 → 12; parties 3 → 3.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 3 | Route 11 | MAGNEMITE L18, MAGNEMITE L18, MAGNETON L18 | MAGNEMITE L18, MACHOP L18, MAGNEMITE L18 | party changed |

##### FISHERMAN

Class `FISHER`, id 14 → 13; parties 11 → 11.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | SS Anne 2F Rooms | GOLDEEN L17, TENTACOOL L17, GOLDEEN L17 | GOLDEEN L18, TENTACOOL L18, GOLDEEN L18 | party changed |
| 2 | SS Anne B1F Rooms | TENTACOOL L17, STARYU L17, SHELLDER L17 | TENTACOOL L18, STARYU L18, SHELLDER L18 | party changed |
| 3 | Route 12 | GOLDEEN L22, POLIWAG L22, GOLDEEN L22 | GOLDEEN L25, POLIWAG L25, GOLDEEN L25 | party changed |
| 4 | Route 12 | TENTACOOL L24, GOLDEEN L24 | TENTACOOL L26, GOLDEEN L26 | party changed |
| 5 | Route 12 | GOLDEEN L27 | SEAKING L28 | party changed |
| 6 | Route 12 | POLIWAG L21, SHELLDER L21, GOLDEEN L21, HORSEA L21 | POLIWAG L24, SHELLDER L24, GOLDEEN L24, HORSEA L24 | party changed |
| 7 | Route 21 | SEAKING L28, GOLDEEN L28, SEAKING L28, SEAKING L28 | SEAKING L40, GOLDEEN L40, SEAKING L40, SEAKING L40 | party changed |
| 8 | Route 21 | SHELLDER L31, CLOYSTER L31 | SHELLDER L41, CLOYSTER L41 | party changed |
| 9 | Route 21 | MAGIKARP L27, MAGIKARP L27, MAGIKARP L27, MAGIKARP L27, MAGIKARP L27, MAGIKARP L27 | MAGIKARP L30, GYARADOS L38, GYARADOS L38, GYARADOS L38, GYARADOS L38, GYARADOS L40 | party changed |
| 10 | Route 21 | SEAKING L33, GOLDEEN L33 | SEAKING L40, TENTACRUEL L40 | party changed |
| 11 | Route 12 | MAGIKARP L24, MAGIKARP L24 | MAGIKARP L27, MAGIKARP L27, GYARADOS L32 | party changed |

##### SWIMMER

Class `SWIMMER`, id 15 → 14; parties 15 → 15.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 2 | Route 19 | TENTACOOL L30, SHELLDER L30 | TENTACRUEL L43, CLOYSTER L43 | party changed |
| 3 | Route 19 | GOLDEEN L29, HORSEA L29, STARYU L29 | SEAKING L40, SEADRA L40, STARMIE L40 | party changed |
| 4 | Route 19 | POLIWAG L30, POLIWHIRL L30 | POLIWRATH L42, SEADRA L42 | party changed |
| 5 | Route 19 | HORSEA L27, TENTACOOL L27, TENTACOOL L27, GOLDEEN L27 | SEADRA L41, TENTACRUEL L41, GYARADOS L41 | party changed |
| 6 | Route 19 | GOLDEEN L29, SHELLDER L29, SEAKING L29 | SEAKING L41, SLOWBRO L41, GOLDUCK L41 | party changed |
| 7 | Route 19 | HORSEA L30, HORSEA L30 | SEADRA L45 | party changed |
| 8 | Route 19 | TENTACOOL L27, TENTACOOL L27, STARYU L27, HORSEA L27, TENTACRUEL L27 | TENTACRUEL L40, TENTACRUEL L40, STARMIE L40, SEADRA L40, TENTACRUEL L40 | party changed |
| 9 | Route 20 | SHELLDER L31, CLOYSTER L31 | KINGLER L42, CLOYSTER L42 | party changed |
| 10 | Route 20 | STARYU L35 | GYARADOS L45 | party changed |
| 11 | Route 20 | HORSEA L28, HORSEA L28, SEADRA L28, HORSEA L28 | SEADRA L42, GYARADOS L42, SEADRA L42 | party changed |
| 12 | Route 21 | SEADRA L33, TENTACRUEL L33 | SEADRA L43, TENTACRUEL L43 | party changed |
| 13 | Route 21 | STARMIE L37 | STARMIE L47 | party changed |
| 14 | Route 21 | STARYU L33, WARTORTLE L33 | TENTACRUEL L44, BLASTOISE L44 | party changed |
| 15 | Route 21 | POLIWHIRL L32, TENTACOOL L32, SEADRA L32 | POLIWHIRL L44, KINGLER L44, SEADRA L44 | party changed |

##### CUE BALL

Class `CUE_BALL`, id 16 → 15; parties 9 → 9.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Route 16 | MACHOP L28, MANKEY L28, MACHOP L28 | MACHOP L28, WIGGLYTUFF L28, MACHOP L28 | party changed |
| 3 | Route 16 | MACHOP L33 | MACHOKE L31 | party changed |
| 4 | Route 17 | MANKEY L29, PRIMEAPE L29 | PRIMEAPE L31, WIGGLYTUFF L31 | party changed |
| 5 | Route 17 | MACHOP L29, MACHOKE L29 | MACHOKE L32, CLEFABLE L32 | party changed |
| 6 | Route 17 | MACHOKE L33 | MACHOKE L34 | party changed |
| 7 | Route 17 | MANKEY L26, MANKEY L26, MACHOKE L26, MACHOP L26 | MANKEY L30, PRIMEAPE L30, CLEFABLE L30, MACHOKE L30 | party changed |
| 8 | Route 17 | PRIMEAPE L29, MACHOKE L29 | PRIMEAPE L32, MACHOKE L32 | party changed |
| 9 | Route 21 | TENTACOOL L31, TENTACOOL L31, TENTACRUEL L31 | CLOYSTER L42, RHYDON L42, TENTACRUEL L42 | party changed |

##### GAMBLER

Class `GAMBLER`, id 17 → 16; parties 7 → 7.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Route 11 | POLIWAG L18, HORSEA L18 | POLIWAG L19, HORSEA L19 | party changed |
| 2 | Route 11 | BELLSPROUT L18, ODDISH L18 | BELLSPROUT L19, ODDISH L19 | party changed |
| 3 | Route 11 | VOLTORB L18, MAGNEMITE L18 | DROWZEE L19, KADABRA L19 | party changed |
| 4 | Route 11 | GROWLITHE L18, VULPIX L18 | GROWLITHE L19, VULPIX L19 | party changed |
| 5 | Route 8 | POLIWAG L22, POLIWAG L22, POLIWHIRL L22 | POLIWAG L24, POLIWAG L24, POLIWHIRL L27 | party changed |
| 7 | Route 8 | GROWLITHE L24, VULPIX L24 | GROWLITHE L27, VULPIX L27 | party changed |

##### BEAUTY

Class `BEAUTY`, id 18 → 17; parties 15 → 16.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Celadon Gym | ODDISH L21, BELLSPROUT L21, ODDISH L21, BELLSPROUT L21 | TANGELA L29, WEEPINBELL L29, EXEGGCUTE L29 | party changed |
| 2 | Celadon Gym | BELLSPROUT L24, BELLSPROUT L24 | TANGELA L30, IVYSAUR L30 | party changed |
| 3 | Celadon Gym | EXEGGCUTE L26 | VICTREEBEL L32 | party changed |
| 4 | Route 13 | RATTATA L27, VULPIX L27, RATTATA L27 | RATICATE L28, NINETALES L28, GLOOM L28 | party changed |
| 5 | Route 13 | CLEFAIRY L29, MEOWTH L29 | CLEFAIRY L30, PERSIAN L30 | party changed |
| 6 | Route 20 | SEAKING L35 | SEAKING L45 | party changed |
| 7 | Route 20 | SHELLDER L30, SHELLDER L30, CLOYSTER L30 | CLOYSTER L40, KINGLER L40, CLOYSTER L40 | party changed |
| 8 | Route 20 | POLIWAG L31, SEAKING L31 | POLIWHIRL L41, SEAKING L41 | party changed |
| 9 | Route 15 | PIDGEOTTO L29, WIGGLYTUFF L29 | GOLDUCK L35, WIGGLYTUFF L35 | party changed |
| 10 | Route 15 | BULBASAUR L29, IVYSAUR L29 | IVYSAUR L35, TANGELA L35 | party changed |
| 12 | Route 19 | POLIWAG L27, GOLDEEN L27, SEAKING L27, GOLDEEN L27, POLIWAG L27 | GOLDUCK L43, DEWGONG L43, SEAKING L43 | party changed |
| 13 | Route 19 | GOLDEEN L30, SEAKING L30 | LAPRAS L46 | party changed |
| 14 | Route 19 | STARYU L29, STARYU L29, STARYU L29 | DRAGONAIR L43, GYARADOS L43, SEADRA L43 | party changed |
| 15 | Route 20 | SEADRA L30, HORSEA L30, SEADRA L30 | BLASTOISE L43, DEWGONG L43, SLOWBRO L43 | party changed |
| 16 | Victory Road - ReaderDragon | - | RAICHU L53, HYPNO L53, PERSIAN L53, TAUROS L53 | new entry |

##### PSYCHIC

Class `PSYCHIC_TR`, id 19 → 18; parties 4 → 4.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Saffron Gym | KADABRA L31, SLOWPOKE L31, MR.MIME L31, KADABRA L31 | KADABRA L42, SLOWBRO L42, HYPNO L42, KADABRA L42 | party changed |
| 2 | Saffron Gym | MR.MIME L34, KADABRA L34 | MR.MIME L43, KADABRA L43 | party changed |
| 3 | Saffron Gym | SLOWPOKE L33, SLOWPOKE L33, SLOWBRO L33 | VENOMOTH L41, JYNX L41, SLOWBRO L41 | party changed |
| 4 | Saffron Gym | SLOWBRO L38 | STARMIE L45 | party changed |

##### ROCKER

Class `ROCKER`, id 20 → 19; parties 2 → 2.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Vermilion Gym | VOLTORB L20, VOLTORB L20, VOLTORB L20 | VOLTORB L21, VOLTORB L21, VOLTORB L21 | party changed |

##### JUGGLER

Class `JUGGLER`, id 21 → 20; parties 8 → 8.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Silph Co. 5F | KADABRA L29, MR.MIME L29 | KADABRA L37, MR.MIME L37 | party changed |
| 2 | Victory Road 2F → Victory Road 2F - Obelisk | DROWZEE L41, HYPNO L41, KADABRA L41, KADABRA L41 | POLIWRATH L51, RHYDON L51, FLAREON L51, JOLTEON L51 | party changed |
| 3 | Fuchsia Gym | DROWZEE L31, DROWZEE L31, KADABRA L31, DROWZEE L31 | BEEDRILL L34, NIDOKING L34, GOLBAT L34, HAUNTER L34 | party changed |
| 4 | Fuchsia Gym | DROWZEE L34, HYPNO L34 | TENTACRUEL L37, MUK L37 | party changed |
| 5 | Victory Road 2F → Victory Road 2F - Alakadoof | MR.MIME L48 | OMASTAR L53, ALAKAZAM L53, RAICHU L53, MR.MIME L53 | party changed |
| 7 | Fuchsia Gym | HYPNO L38 | HYPNO L40 | party changed |
| 8 | Fuchsia Gym | DROWZEE L34, KADABRA L34 | WEEZING L36, HYPNO L36 | party changed |

##### TAMER

Class `TAMER`, id 22 → 21; parties 6 → 6.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Fuchsia Gym | SANDSLASH L34, ARBOK L34 | SANDSLASH L36, ARBOK L36 | party changed |
| 2 | Fuchsia Gym | ARBOK L33, SANDSLASH L33, ARBOK L33 | ARBOK L35, NIDOQUEEN L35, ARBOK L35 | party changed |
| 3 | Viridian Gym | RHYHORN L43 | RHYHORN L55 | party changed |
| 4 | Viridian Gym | ARBOK L39, TAUROS L39 | ARBOK L53, TAUROS L53 | party changed |
| 5 | Victory Road 2F → Victory Road 2F - Regi | PERSIAN L44, GOLDUCK L44 | TANGELA L53, SANDSLASH L53, LICKITUNG L53, ARBOK L53 | party changed |

##### BIRD KEEPER

Class `BIRD_KEEPER`, id 23 → 22; parties 17 → 17.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Route 13 | PIDGEY L29, PIDGEOTTO L29 | FEAROW L32, PIDGEOTTO L32 | party changed |
| 2 | Route 13 | SPEAROW L25, PIDGEY L25, PIDGEY L25, SPEAROW L25, SPEAROW L25 | SPEAROW L28, DODUO L28, PIDGEY L28, SPEAROW L28, SPEAROW L28 | party changed |
| 3 | Route 13 | PIDGEY L26, PIDGEOTTO L26, SPEAROW L26, FEAROW L26 | PIDGEOTTO L30, FEAROW L30, PIDGEOTTO L30, FEAROW L30 | party changed |
| 5 | Route 14 | SPEAROW L29, FEAROW L29 | DODRIO L31, FEAROW L31 | party changed |
| 6 | Route 15 | PIDGEOTTO L26, FARFETCH'D L26, DODUO L26, PIDGEY L26 | PIDGEOTTO L35, FARFETCH'D L35, DODRIO L35, PIDGEOTTO L35 | party changed |
| 7 | Route 15 | DODRIO L28, DODUO L28, DODUO L28 | DODRIO L36, PIDGEOT L36 | party changed |
| 8 | Route 18 | SPEAROW L29, FEAROW L29 | PIDGEOTTO L34, FEAROW L34 | party changed |
| 9 | Route 18 | DODRIO L34 | DODRIO L36 | party changed |
| 10 | Route 18 | SPEAROW L26, SPEAROW L26, FEAROW L26, SPEAROW L26 | FARFETCH'D L32, DODUO L32, FEAROW L32 | party changed |
| 11 | Route 20 | FEAROW L30, FEAROW L30, PIDGEOTTO L30 | FEAROW L41, FEAROW L41, PIDGEOT L41 | party changed |
| 14 | Route 14 | PIDGEY L28, DODUO L28, PIDGEOTTO L28 | PIDGEY L33, DODUO L33, PIDGEOTTO L33 | party changed |
| 15 | Route 14 | PIDGEY L26, SPEAROW L26, PIDGEY L26, FEAROW L26 | FARFETCH'D L31, SPEAROW L31, PIDGEY L31, FEAROW L31 | party changed |
| 16 | Route 14 | PIDGEOTTO L29, FEAROW L29 | FEAROW L34, PIDGEOTTO L34 | party changed |
| 17 | Route 14 | SPEAROW L28, DODUO L28, FEAROW L28 | PIDGEOTTO L32, DODUO L32, FEAROW L32 | party changed |

##### BLACKBELT

Class `BLACKBELT`, id 24 → 23; parties 9 → 9.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 6 | Viridian Gym | MACHOP L40, MACHOKE L40 | POLIWRATH L52, MACHOKE L52 | party changed |
| 7 | Viridian Gym | MACHOKE L43 | MACHOKE L53, HITMONLEE L53 | party changed |
| 8 | Viridian Gym | MACHOKE L38, MACHOP L38, MACHOKE L38 | HITMONLEE L51, HITMONCHAN L51, MACHOKE L51 | party changed |
| 9 | Victory Road 2F → Victory Road 2F - Brice | MACHOKE L43, MACHOP L43, MACHOKE L43 | POLIWRATH L52, DODRIO L52, MACHAMP L52, PINSIR L52 | party changed |

##### SCIENTIST

Class `SCIENTIST`, id 28 → 28; parties 13 → 13.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 2 | Silph Co. 2F | GRIMER L26, WEEZING L26, KOFFING L26, WEEZING L26 | MUK L37, WEEZING L37, PORYGON L37, WEEZING L37 | party changed |
| 3 | Silph Co. 2F | MAGNEMITE L28, VOLTORB L28, MAGNETON L28 | MAGNETON L38, ELECTRODE L38, MAGNETON L38 | party changed |
| 4 | Silph Co. 3F/Mansion 1F | ELECTRODE L29, WEEZING L29 | ELECTRODE L39, WEEZING L39 | party changed |
| 5 | Silph Co. 4F | ELECTRODE L33 | ELECTABUZZ L41 | party changed |
| 6 | Silph Co. 5F | MAGNETON L26, KOFFING L26, WEEZING L26, MAGNEMITE L26 | MAGNETON L36, PORYGON L36, WEEZING L36, MAGNEMITE L36 | party changed |
| 7 | Silph Co. 6F | VOLTORB L25, KOFFING L25, MAGNETON L25, MAGNEMITE L25, KOFFING L25 | VOLTORB L35, STARYU L35, ELECTRODE L35, MAGNETON L35, STARMIE L35 | party changed |
| 8 | Silph Co. 7F | ELECTRODE L29, MUK L29 | ELECTRODE L39, MUK L39 | party changed |
| 9 | Silph Co. 8F | GRIMER L29, ELECTRODE L29 | PORYGON L43 | party changed |
| 10 | Silph Co. 9F | VOLTORB L28, KOFFING L28, MAGNETON L28 | MUK L40, KABUTOPS L40 | party changed |
| 11 | Silph Co. 10F | MAGNEMITE L29, KOFFING L29 | WEEZING L40, OMASTAR L40 | party changed |
| 12 | Mansion 3F | MAGNEMITE L33, MAGNETON L33, VOLTORB L33 | MAGNETON L45, ARCANINE L45, MUK L45 | party changed |
| 13 | Mansion B1F | MAGNEMITE L34, ELECTRODE L34 | PORYGON L46, ELECTRODE L46 | party changed |

##### ROCKET

Class `ROCKET`, id 30 → 30; parties 49 → 49.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 7 | Game Corner | RATICATE L20, ZUBAT L20 | RATICATE L23, GOLBAT L23 | party changed |
| 8 | Rocket Hideout B1F | DROWZEE L21, MACHOP L21 | DROWZEE L25, MACHOP L25 | party changed |
| 9 | Rocket Hideout B1F | RATICATE L21, RATICATE L21 | EKANS L26, RATICATE L26 | party changed |
| 10 | Rocket Hideout B1F | GRIMER L20, KOFFING L20, KOFFING L20 | GRIMER L25, KOFFING L25, CUBONE L25 | party changed |
| 11 | Rocket Hideout B1F | RATTATA L19, RATICATE L19, RATICATE L19, RATTATA L19 | DROWZEE L26, SANDSHREW L26, RATICATE L26 | party changed |
| 12 | Rocket Hideout B1F | GRIMER L22, KOFFING L22 | GRIMER L25, ARBOK L25 | party changed |
| 13 | Rocket Hideout B2F | ZUBAT L17, KOFFING L17, GRIMER L17, ZUBAT L17, RATICATE L17 | GOLBAT L24, KOFFING L24, GRIMER L24, RATICATE L24 | party changed |
| 14 | Rocket Hideout B3F | RATTATA L20, RATICATE L20, DROWZEE L20 | EKANS L26, RATICATE L26, DROWZEE L26 | party changed |
| 15 | Rocket Hideout B3F | MACHOP L21, MACHOP L21 | MACHOKE L27, ARBOK L27 | party changed |
| 18 | Rocket Hideout B4F | KOFFING L21, ZUBAT L21 | KOFFING L26, GOLBAT L26 | party changed |
| 21 | Unused | ZUBAT L23, RATTATA L23, RATICATE L23, ZUBAT L23 | ZUBAT L23, RATICATE L23, RATICATE L23, ZUBAT L23 | party changed |
| 23 | Silph Co. 2F | CUBONE L29, ZUBAT L29 | MAROWAK L39, GOLBAT L39 | party changed |
| 24 | Silph Co. 2F | GOLBAT L25, ZUBAT L25, ZUBAT L25, RATICATE L25, ZUBAT L25 | GOLBAT L35, RATICATE L35, GOLBAT L35, PINSIR L35 | party changed |
| 25 | Silph Co. 3F | RATICATE L28, HYPNO L28, RATICATE L28 | RATICATE L38, HYPNO L38, MUK L38 | party changed |
| 26 | Silph Co. 4F | MACHOP L29, DROWZEE L29 | MACHOKE L39, HYPNO L39 | party changed |
| 27 | Silph Co. 4F | EKANS L28, ZUBAT L28, CUBONE L28 | ARBOK L38, VILEPLUME L38, MAROWAK L38 | party changed |
| 28 | Silph Co. 5F | ARBOK L33 | TAUROS L40 | party changed |
| 29 | Silph Co. 5F | HYPNO L33 | HYPNO L41 | party changed |
| 30 | Silph Co. 6F | MACHOP L29, MACHOKE L29 | MUK L39, PRIMEAPE L39 | party changed |
| 31 | Silph Co. 6F | ZUBAT L28, ZUBAT L28, GOLBAT L28 | GOLBAT L38, VILEPLUME L38, RATICATE L38 | party changed |
| 32 | Silph Co. 7F | RATICATE L26, ARBOK L26, KOFFING L26, GOLBAT L26 | RATICATE L37, ARBOK L37, WEEZING L37, GOLBAT L37 | party changed |
| 33 | Silph Co. 7F | CUBONE L29, CUBONE L29 | MAROWAK L39, MAGMAR L39 | party changed |
| 34 | Silph Co. 7F | SANDSHREW L29, SANDSLASH L29 | SANDSLASH L39, VILEPLUME L39 | party changed |
| 35 | Silph Co. 8F | RATICATE L26, ZUBAT L26, GOLBAT L26, RATTATA L26 | RATICATE L37, TENTACRUEL L37, GOLBAT L37, RATICATE L37 | party changed |
| 36 | Silph Co. 8F | WEEZING L28, GOLBAT L28, KOFFING L28 | VICTREEBEL L39, GOLBAT L39, WEEZING L39 | party changed |
| 37 | Silph Co. 9F | DROWZEE L28, GRIMER L28, MACHOP L28 | HYPNO L38, MUK L38, MACHOKE L38 | party changed |
| 38 | Silph Co. 9F | GOLBAT L28, DROWZEE L28, HYPNO L28 | GOLBAT L38, HYPNO L38, RHYHORN L38 | party changed |
| 39 | Silph Co. 10F | MACHOKE L33 | MACHOKE L43 | party changed |
| 40 | Silph Co. 11F | RATTATA L25, RATTATA L25, ZUBAT L25, RATTATA L25, EKANS L25 | RATICATE L38, MUK L38, GOLBAT L38, MAROWAK L38, ARBOK L38 | party changed |
| 42 | Mt. Moon B2F [Jessie & James] | EKANS L14, MEOWTH L14, KOFFING L14 | EKANS L15, MEOWTH L16, KOFFING L15 | party changed |
| 43 | Rocket Hideout B4F [Jessie & James] | KOFFING L25, MEOWTH L25, EKANS L25 | KOFFING L28, MEOWTH L29, ARBOK L28 | party changed |
| 44 | Pokémon Tower 7F [Jessie & James] | MEOWTH L27, ARBOK L27, WEEZING L27 | MEOWTH L33, ARBOK L31, LICKITUNG L30, WEEZING L31 | party changed |
| 45 | Silph Co. 11F [Jessie & James] | WEEZING L31, ARBOK L31, MEOWTH L31 | WEEZING L42, LICKITUNG L41, ARBOK L42, MEOWTH L44, VICTREEBEL L43 | party changed |

##### COOLTRAINER♂

Class `COOLTRAINER_M`, id 31 → 31; parties 10 → 10.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Viridian Gym | NIDORINO L39, NIDOKING L39 | NIDOQUEEN L52, NIDOKING L52 | party changed |
| 2 | Victory Road 3F → Victory Road 3F - Karlos, Tiberius | EXEGGUTOR L43, CLOYSTER L43, ARCANINE L43 | CHARIZARD L52, MAGNETON L52, TENTACRUEL L52, RHYDON L52 | party changed |
| 3 | Victory Road 3F → Victory Road 3F - Karlos, Tiberius | KINGLER L43, TENTACRUEL L43, BLASTOISE L43 | NIDOKING L53, CHARIZARD L53, VILEPLUME L53, SLOWBRO L53 | party changed |
| 5 | Victory Road 1F → Victory Road 1F - Aero | IVYSAUR L42, WARTORTLE L42, CHARMELEON L42, CHARIZARD L42 | ELECTABUZZ L53, SNORLAX L53, SLOWBRO L53, PORYGON L53 | party changed |
| 9 | Viridian Gym | SANDSLASH L39, DUGTRIO L39 | SANDSLASH L53, MAROWAK L53 | party changed |
| 10 | Viridian Gym | RHYHORN L43 | GOLEM L51, ELECTRODE L51, VICTREEBEL L51 | party changed |

##### COOLTRAINER♀

Class `COOLTRAINER_F`, id 32 → 32; parties 8 → 8.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 1 | Celadon Gym | WEEPINBELL L24, GLOOM L24, IVYSAUR L24 | WEEPINBELL L29, GLOOM L29, IVYSAUR L29 | party changed |
| 2 | Victory Road 3F → Victory Road 3F -  Soul, Zach | BELLSPROUT L43, WEEPINBELL L43, VICTREEBEL L43 | DRAGONAIR L53, GENGAR L53, TAUROS L53, NIDOQUEEN L53 | party changed |
| 3 | Victory Road 3F → Victory Road 3F -  Soul, Zach | PARASECT L43, DEWGONG L43, CHANSEY L43 | WIGGLYTUFF L54, CLEFABLE L54, CHANSEY L54, EEVEE L57 | party changed |
| 5 | Victory Road 1F → Victory Road 1F - Isona | PERSIAN L44, NINETALES L44 | SEADRA L53, DRAGONAIR L53, VENUSAUR L53, HYPNO L53 | party changed |

##### GENTLEMAN

Class `GENTLEMAN`, id 41 → 41; parties 5 → 5.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 5 | SS Anne 2F Rooms | GROWLITHE L17, PONYTA L17 | GROWLITHE L18, PONYTA L18 | party changed |

##### CHANNELER

Class `CHANNELER`, id 45 → 45; parties 24 → 24.

| No. | Location | Original | Legacy | Status |
|---|---|---|---|---|
| 5 | Pokémon Tower 3F | GASTLY L23 | GASTLY L26 | party changed |
| 6 | Pokémon Tower 3F | GASTLY L24 | VULPIX L26 | party changed |
| 8 | Pokémon Tower 3F | GASTLY L22 | GASTLY L27 | party changed |
| 9 | Pokémon Tower 4F | GASTLY L24 | GASTLY L27, VULPIX L27 | party changed |
| 10 | Pokémon Tower 4F | GASTLY L23, GASTLY L23 | GASTLY L28, DROWZEE L28 | party changed |
| 12 | Pokémon Tower 4F | GASTLY L22 | HAUNTER L29 | party changed |
| 14 | Pokémon Tower 5F | HAUNTER L23 | HAUNTER L28, HYPNO L28 | party changed |
| 16 | Pokémon Tower 5F | GASTLY L22 | GASTLY L30, NINETALES L30 | party changed |
| 17 | Pokémon Tower 5F | GASTLY L24 | MR.MIME L30, GASTLY L30 | party changed |
| 18 | Pokémon Tower 5F | HAUNTER L22 | VULPIX L28, HAUNTER L28 | party changed |
| 19 | Pokémon Tower 6F | GASTLY L22, GASTLY L22, GASTLY L22 | GASTLY L32, DROWZEE L32, HAUNTER L32 | party changed |
| 20 | Pokémon Tower 6F | GASTLY L24 | HAUNTER L35 | party changed |
| 21 | Pokémon Tower 6F | GASTLY L24 | HYPNO L33, HAUNTER L33, NINETALES L33 | party changed |
| 22 | Saffron Gym | GASTLY L34, HAUNTER L34 | HAUNTER L44, NINETALES L44 | party changed |
| 23 | Saffron Gym | HAUNTER L38 | HYPNO L45 | party changed |
| 24 | Saffron Gym | GASTLY L33, GASTLY L33, HAUNTER L33 | HYPNO L43, HAUNTER L43, KADABRA L43 | party changed |

### 3.7 Wild encounters

> Local tweak: the in-game odds no longer follow the slot percentages below. See Part 6 (the row on wild grass, cave and water encounters). The same holds for the Super Rod table below (see the Part 6 row on Super Rod fishing): the 4 slots of a map describe the data only.

Source: `data/wild/maps/*.asm` (60 files: 59 maps plus the empty `nothing.asm`; 56 map files differ), `data/wild/grass_water.asm`, `old_rod.asm`, `good_rod.asm`, `super_rod.asm`. All encounter rates are unchanged; only slots change. Slot chances come from `data/wild/probabilities.asm` (unchanged). Counts: 54 grass tables and 6 water tables change (373 slots).

#### Rods

| Rod | Original | Legacy |
|---|---|---|
| Old Rod | always L5 MAGIKARP (hard-coded in `engine/items/item_effects.asm`, no table) | one of: L5 GOLDEEN, L5 POLIWAG (table `data/wild/old_rod.asm`) |
| Good Rod | one of: L10 GOLDEEN, L10 POLIWAG | one of: L20 HORSEA, L20 KRABBY |

Super Rod (each map has 4 slots; 27 of 31 maps change): in the game every distinct species of the row is equally likely and the level is picked among that species' own slots (local tweak, Part 6); the old 40/30/20/10.5 percent weights no longer apply.

| Map | Original (4 slots) | Legacy (4 slots) |
|---|---|---|
| Pallet Town | STARYU L10, TENTACOOL L10, STARYU L5, TENTACOOL L20 | STARYU L25, TENTACOOL L25, STARYU L30, TENTACRUEL L30 |
| Viridian City | POLIWAG L5, POLIWAG L10, POLIWAG L15, POLIWAG L10 | POLIWAG L15, POLIWAG L20, POLIWAG L25, POLIWAG L30 |
| Vermilion City | TENTACOOL L15, TENTACOOL L20, TENTACOOL L10, HORSEA L5 | TENTACOOL L25, TENTACOOL L30, KRABBY L30, HORSEA L30 |
| Celadon City | GOLDEEN L5, GOLDEEN L10, GOLDEEN L15, GOLDEEN L20 | GOLDEEN L20, GOLDEEN L25, GOLDEEN L30, GRIMER L25 |
| Fuchsia City | MAGIKARP L5, MAGIKARP L10, MAGIKARP L15, GYARADOS L15 | MAGIKARP L5, MAGIKARP L10, MAGIKARP L15, GYARADOS L20 |
| Cinnabar Island | STARYU L15, TENTACOOL L15, STARYU L10, TENTACOOL L30 | STARYU L35, TENTACOOL L35, STARYU L30, TENTACRUEL L35 |
| Route 4 | GOLDEEN L20, GOLDEEN L25, GOLDEEN L30, SEAKING L30 | GOLDEEN L30, GOLDEEN L35, SEAKING L30, SEAKING L35 |
| Route 6 | GOLDEEN L5, GOLDEEN L10, GOLDEEN L15, GOLDEEN L20 | GOLDEEN L30, GOLDEEN L35, SEAKING L30, SEAKING L35 |
| Route 24 | GOLDEEN L20, GOLDEEN L25, GOLDEEN L30, SEAKING L30 | GOLDEEN L35, SEAKING L30, SEAKING L35, SEAKING L30 |
| Route 25 | KRABBY L10, KRABBY L15, KINGLER L15, KINGLER L25 | KRABBY L25, KRABBY L30, KINGLER L35, DRATINI L15 |
| Route 10 | KRABBY L15, KRABBY L20, HORSEA L10, KINGLER L25 | KRABBY L25, KRABBY L30, HORSEA L30, KINGLER L35 |
| Route 11 | TENTACOOL L15, TENTACOOL L20, TENTACOOL L10, HORSEA L5 | TENTACOOL L25, TENTACOOL L25, TENTACOOL L30, HORSEA L35 |
| Route 12 | HORSEA L20, HORSEA L25, SEADRA L25, SEADRA L35 | HORSEA L30, HORSEA L25, SEADRA L30, SEADRA L35 |
| Route 13 | HORSEA L15, HORSEA L20, TENTACOOL L10, SEADRA L20 | HORSEA L25, HORSEA L30, TENTACRUEL L30, SEADRA L30 |
| Route 17 | TENTACOOL L5, TENTACOOL L15, SHELLDER L25, SHELLDER L35 | TENTACOOL L25, TENTACOOL L30, SHELLDER L30, SHELLDER L35 |
| Route 18 | TENTACOOL L15, SHELLDER L20, SHELLDER L30, SHELLDER L40 | TENTACOOL L25, SHELLDER L30, SHELLDER L35, SHELLDER L35 |
| Route 19 | TENTACOOL L15, STARYU L20, TENTACOOL L30, TENTACRUEL L30 | TENTACOOL L25, STARYU L30, TENTACOOL L30, TENTACRUEL L35 |
| Route 22 | POLIWAG L5, POLIWAG L10, POLIWAG L15, POLIWHIRL L15 | POLIWAG L10, POLIWAG L15, POLIWAG L20, POLIWHIRL L25 |
| Vermilion Dock | TENTACOOL L10, TENTACOOL L15, STARYU L15, SHELLDER L10 | TENTACOOL L30, TENTACRUEL L30, STARYU L35, SHELLDER L30 |
| Safari Zone Center | MAGIKARP L5, MAGIKARP L10, DRATINI L10, DRAGONAIR L15 | MAGIKARP L10, MAGIKARP L15, DRATINI L20, DRAGONAIR L30 |
| Safari Zone East | MAGIKARP L5, MAGIKARP L10, MAGIKARP L15, DRATINI L15 | MAGIKARP L10, MAGIKARP L15, GYARADOS L20, DRATINI L25 |
| Safari Zone North | MAGIKARP L5, MAGIKARP L10, MAGIKARP L15, DRATINI L15 | MAGIKARP L10, MAGIKARP L15, GYARADOS L20, DRATINI L25 |
| Safari Zone West | MAGIKARP L5, MAGIKARP L10, MAGIKARP L15, DRATINI L15 | MAGIKARP L10, MAGIKARP L15, GYARADOS L20, DRATINI L25 |
| Seafoam Islands B3f | KRABBY L25, STARYU L20, KINGLER L35, STARYU L40 | KRABBY L35, STARYU L35, KINGLER L40, STARYU L40 |
| Seafoam Islands B4f | KRABBY L25, STARYU L20, KINGLER L35, STARYU L40 | KINGLER L40, STARYU L40, OMANYTE L35, KABUTO L35 |
| Cerulean Cave 1f | GOLDEEN L25, SEAKING L35, SEAKING L45, SEAKING L55 | SEAKING L55, POLIWRATH L55, CLOYSTER L55, STARMIE L55 |
| Cerulean Cave B1f | GOLDEEN L30, SEAKING L40, SEAKING L50, SEAKING L60 | SEAKING L60, KINGLER L60, CLOYSTER L60, STARMIE L60 |

`CheckMapForFishingMon` (new in `data/wild/super_rod.asm`, called from `engine/items/item_effects.asm`) feeds the Pokédex area list: it marks Poliwag, Goldeen, Horsea and Krabby on every Super Rod map.

#### Grass and water by map

##### Route 1

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 8 | 4.3% | L6 PIDGEY | L5 SPEAROW |
| 9 | 1.2% | L7 PIDGEY | L6 SPEAROW |

##### Route 2

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L3 RATTATA | L5 RATTATA |
| 1 | 19.9% | L3 PIDGEY | L5 PIDGEY |
| 2 | 15.2% | L4 RATTATA | L6 NIDORAN♀ |
| 3 | 9.8% | L4 NIDORAN♂ | L6 NIDORAN♂ |
| 4 | 9.8% | L4 NIDORAN♀ | L5 VULPIX |
| 5 | 9.8% | L5 PIDGEY | L6 PIDGEY |
| 6 | 5.1% | L6 NIDORAN♂ | L7 VULPIX |
| 7 | 5.1% | L6 NIDORAN♀ | L8 RATTATA |
| 8 | 4.3% | L7 PIDGEY | L8 PIDGEY |
| 9 | 1.2% | L7 PIDGEY | L8 PIDGEY |

##### Route 3

Grass (rate 20)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 1 | 19.9% | L9 SPEAROW | L9 MANKEY |
| 2 | 15.2% | L9 MANKEY | L10 ODDISH |
| 3 | 9.8% | L10 SPEAROW | L9 JIGGLYPUFF |
| 4 | 9.8% | L8 SANDSHREW | L10 RATTATA |
| 6 | 5.1% | L10 SANDSHREW | L11 ODDISH |
| 8 | 4.3% | L11 SPEAROW | L13 SPEAROW |
| 9 | 1.2% | L12 SPEAROW | L14 SPEAROW |

##### Route 4

Grass (rate 20)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L8 SPEAROW | L11 SPEAROW |
| 1 | 19.9% | L9 SPEAROW | L11 EKANS |
| 2 | 15.2% | L9 MANKEY | L12 MANKEY |
| 3 | 9.8% | L10 SPEAROW | L13 FARFETCH'D |
| 4 | 9.8% | L8 SANDSHREW | L13 SANDSHREW |
| 5 | 9.8% | L10 RATTATA | L13 RATTATA |
| 6 | 5.1% | L10 SANDSHREW | L14 SANDSHREW |
| 7 | 5.1% | L12 RATTATA | L12 PSYDUCK |
| 8 | 4.3% | L11 SPEAROW | L13 PSYDUCK |
| 9 | 1.2% | L12 SPEAROW | L15 PSYDUCK |

##### Route 5

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L15 PIDGEY | L15 MEOWTH |
| 2 | 15.2% | L7 ABRA | L13 ABRA |
| 3 | 9.8% | L16 PIDGEY | L16 FARFETCH'D |
| 7 | 5.1% | L3 JIGGLYPUFF | L13 JIGGLYPUFF |
| 8 | 4.3% | L5 JIGGLYPUFF | L15 JIGGLYPUFF |
| 9 | 1.2% | L7 JIGGLYPUFF | L17 JIGGLYPUFF |

##### Route 6

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L7 ABRA | L14 ABRA |
| 4 | 9.8% | L16 RATTATA | L16 LICKITUNG |
| 5 | 9.8% | L17 PIDGEY | L15 PSYDUCK |
| 7 | 5.1% | L3 JIGGLYPUFF | L16 MAGNEMITE |
| 8 | 4.3% | L5 JIGGLYPUFF | L17 MAGNEMITE |
| 9 | 1.2% | L7 JIGGLYPUFF | L19 MAGNEMITE |

Water (rate 3)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L15 PSYDUCK | L10 PSYDUCK |
| 5 | 9.8% | L15 PSYDUCK | L20 PSYDUCK |
| 6 | 5.1% | L15 PSYDUCK | L25 GOLDUCK |
| 7 | 5.1% | L15 PSYDUCK | L30 GOLDUCK |
| 8 | 4.3% | L15 GOLDUCK | L30 GOLDUCK |
| 9 | 1.2% | L20 GOLDUCK | L35 GOLDUCK |

##### Route 7

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L20 PIDGEY | L20 VULPIX |
| 3 | 9.8% | L15 ABRA | L22 KOFFING |
| 4 | 9.8% | L19 ABRA | L23 KOFFING |
| 9 | 1.2% | L24 JIGGLYPUFF | L30 JIGGLYPUFF |

##### Route 8

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L20 PIDGEY | L20 GROWLITHE |
| 3 | 9.8% | L15 ABRA | L17 ABRA |
| 4 | 9.8% | L19 ABRA | L18 ABRA |
| 6 | 5.1% | L19 JIGGLYPUFF | L19 ABRA |
| 8 | 4.3% | L20 KADABRA | L24 KADABRA |
| 9 | 1.2% | L27 KADABRA | L28 KADABRA |

##### Route 9

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 3 | 9.8% | L18 NIDORAN♂ | L18 LICKITUNG |
| 4 | 9.8% | L18 NIDORAN♀ | L18 NIDORINA |
| 5 | 9.8% | L17 SPEAROW | L18 NIDORINO |
| 6 | 5.1% | L18 NIDORINO | L18 SPEAROW |
| 7 | 5.1% | L18 NIDORINA | L20 FEAROW |
| 8 | 4.3% | L20 RATICATE | L21 PINSIR |
| 9 | 1.2% | L19 FEAROW | L23 PINSIR |

##### Route 10

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 1 | 19.9% | L18 RATTATA | L20 RATICATE |
| 7 | 5.1% | L20 RATICATE | L18 MACHOP |
| 8 | 4.3% | L16 MACHOP | L19 MACHOP |
| 9 | 1.2% | L18 MACHOP | L20 MACHOP |

##### Route 11

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L18 PIDGEY | L18 SANDSHREW |
| 3 | 9.8% | L15 DROWZEE | L17 DROWZEE |
| 4 | 9.8% | L17 RATTATA | L17 EKANS |
| 5 | 9.8% | L17 DROWZEE | L18 DROWZEE |
| 6 | 5.1% | L18 PIDGEOTTO | L20 PIDGEOTTO |
| 7 | 5.1% | L20 PIDGEOTTO | L19 MAGNEMITE |
| 9 | 1.2% | L17 RATICATE | L20 DROWZEE |

##### Route 12

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 4 | 9.8% | L27 ODDISH | L28 ODDISH |
| 5 | 9.8% | L27 BELLSPROUT | L29 TANGELA |

##### Route 13

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 4 | 9.8% | L27 ODDISH | L27 GLOOM |
| 5 | 9.8% | L27 BELLSPROUT | L27 SCYTHER |
| 6 | 5.1% | L29 GLOOM | L29 WEEPINBELL |
| 9 | 1.2% | L31 FARFETCH'D | L33 FARFETCH'D |

##### Route 14

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L24 VENONAT | L24 WEEPINBELL |
| 4 | 9.8% | L28 ODDISH | L28 GLOOM |
| 5 | 9.8% | L28 BELLSPROUT | L28 SCYTHER |
| 7 | 5.1% | L30 WEEPINBELL | L28 VENONAT |
| 9 | 1.2% | L30 VENOMOTH | L33 VENOMOTH |

##### Route 15

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 8 | 4.3% | L27 VENONAT | L30 VENOMOTH |
| 9 | 1.2% | L30 VENOMOTH | L34 VENOMOTH |

##### Route 16

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 4 | 9.8% | L24 RATTATA | L24 GRIMER |

##### Route 17

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 3 | 9.8% | L28 DODUO | L28 GRIMER |
| 5 | 9.8% | L30 PONYTA | L29 GRIMER |
| 9 | 1.2% | L29 DODRIO | L31 DODRIO |

##### Route 18

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L22 SPEAROW | L25 SPEAROW |
| 1 | 19.9% | L22 DODUO | L27 DODUO |
| 3 | 9.8% | L24 DODUO | L28 DODUO |
| 4 | 9.8% | L24 RATTATA | L28 RATICATE |
| 5 | 9.8% | L26 DODUO | L29 DODUO |
| 6 | 5.1% | L23 SPEAROW | L28 FEAROW |
| 7 | 5.1% | L24 FEAROW | L29 FEAROW |
| 8 | 4.3% | L25 RATICATE | L31 RATICATE |
| 9 | 1.2% | L26 RATICATE | L32 RATICATE |

##### Route 19

Water (rate 5)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L5 TENTACOOL | L20 TENTACOOL |
| 4 | 9.8% | L10 TENTACOOL | L15 TENTACOOL |
| 5 | 9.8% | L15 TENTACOOL | L20 TENTACOOL |
| 6 | 5.1% | L20 TENTACOOL | L25 TENTACOOL |
| 7 | 5.1% | L30 TENTACOOL | L30 TENTACRUEL |
| 8 | 4.3% | L35 TENTACOOL | L35 TENTACRUEL |
| 9 | 1.2% | L40 TENTACOOL | L40 TENTACRUEL |

##### Route 20

Water (rate 5)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L5 TENTACOOL | L20 TENTACOOL |
| 4 | 9.8% | L10 TENTACOOL | L15 TENTACOOL |
| 5 | 9.8% | L15 TENTACOOL | L20 TENTACOOL |
| 6 | 5.1% | L20 TENTACOOL | L25 TENTACOOL |
| 7 | 5.1% | L30 TENTACOOL | L30 TENTACRUEL |
| 8 | 4.3% | L35 TENTACOOL | L35 TENTACRUEL |
| 9 | 1.2% | L40 TENTACOOL | L40 TENTACRUEL |

##### Route 21

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L15 PIDGEY | L25 PIDGEY |
| 1 | 19.9% | L13 RATTATA | L23 RATTATA |
| 2 | 15.2% | L13 PIDGEY | L23 PIDGEY |
| 3 | 9.8% | L11 PIDGEY | L21 PIDGEY |
| 4 | 9.8% | L17 PIDGEY | L27 MR.MIME |
| 5 | 9.8% | L15 RATTATA | L25 RATTATA |
| 6 | 5.1% | L15 RATICATE | L25 RATICATE |
| 7 | 5.1% | L17 PIDGEOTTO | L27 PIDGEOTTO |
| 8 | 4.3% | L19 PIDGEOTTO | L29 PIDGEOTTO |
| 9 | 1.2% | L15 PIDGEOTTO | L30 PIDGEOT |

Water (rate 5)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L5 TENTACOOL | L20 TENTACOOL |
| 4 | 9.8% | L10 TENTACOOL | L15 TENTACOOL |
| 5 | 9.8% | L15 TENTACOOL | L20 TENTACOOL |
| 6 | 5.1% | L20 TENTACOOL | L25 TENTACOOL |
| 7 | 5.1% | L30 TENTACOOL | L30 TENTACRUEL |
| 8 | 4.3% | L35 TENTACOOL | L35 TENTACRUEL |
| 9 | 1.2% | L40 TENTACOOL | L40 TENTACRUEL |

##### Route 22

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L2 NIDORAN♂ | L3 NIDORAN♂ |
| 1 | 19.9% | L2 NIDORAN♀ | L4 MANKEY |
| 2 | 15.2% | L3 MANKEY | L3 NIDORAN♀ |
| 3 | 9.8% | L3 RATTATA | L4 NIDORAN♂ |
| 4 | 9.8% | L4 NIDORAN♂ | L5 SPEAROW |
| 7 | 5.1% | L2 SPEAROW | L6 SPEAROW |
| 8 | 4.3% | L4 SPEAROW | L5 RATTATA |
| 9 | 1.2% | L6 SPEAROW | L5 RATTATA |

##### Route 23

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L41 NIDORINO | L44 NIDORINO |
| 1 | 19.9% | L41 NIDORINA | L44 NIDORINA |
| 2 | 15.2% | L36 MANKEY | L51 PRIMEAPE |
| 3 | 9.8% | L44 NIDORINO | L49 NIDOKING |
| 4 | 9.8% | L44 NIDORINA | L49 NIDOQUEEN |
| 5 | 9.8% | L40 FEAROW | L50 FEAROW |
| 6 | 5.1% | L41 MANKEY | L5 SQUIRTLE |
| 7 | 5.1% | L45 FEAROW | L5 BULBASAUR |
| 8 | 4.3% | L41 PRIMEAPE | L5 CHARMANDER |
| 9 | 1.2% | L46 PRIMEAPE | L5 EEVEE |

##### Route 24

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L12 ODDISH | L12 PIDGEY |
| 2 | 15.2% | L13 PIDGEY | L13 ABRA |

##### Route 25

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L12 ODDISH | L12 PIDGEY |
| 2 | 15.2% | L13 PIDGEY | L13 ABRA |

##### Viridian Forest

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L3 CATERPIE | L4 CATERPIE |
| 1 | 19.9% | L4 METAPOD | L4 WEEDLE |
| 2 | 15.2% | L4 CATERPIE | L7 PIDGEY |
| 3 | 9.8% | L5 CATERPIE | L7 KAKUNA |
| 4 | 9.8% | L4 PIDGEY | L5 ODDISH |
| 5 | 9.8% | L6 PIDGEY | L6 METAPOD |
| 6 | 5.1% | L6 CATERPIE | L6 ODDISH |
| 7 | 5.1% | L6 METAPOD | L7 KAKUNA |

##### Mt Moon 1F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 5 | 9.8% | L10 ZUBAT | L10 SANDSHREW |
| 7 | 5.1% | L11 ZUBAT | L11 SANDSHREW |
| 9 | 1.2% | L11 CLEFAIRY | L12 CLEFAIRY |

##### Mt Moon B2F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 8 | 4.3% | L11 CLEFAIRY | L12 CLEFAIRY |
| 9 | 1.2% | L13 CLEFAIRY | L15 CLEFAIRY |

##### Rock Tunnel 1F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L17 ZUBAT | L17 MACHOP |
| 7 | 5.1% | L17 MACHOP | L17 CUBONE |
| 8 | 4.3% | L19 MACHOP | L19 CUBONE |
| 9 | 1.2% | L21 MACHOP | L21 CUBONE |

##### Power Plant

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 1 | 19.9% | L35 MAGNEMITE | L33 MAGNETON |
| 2 | 15.2% | L33 MAGNETON | L35 MAGNETON |
| 4 | 9.8% | L37 VOLTORB | L37 ELECTRODE |
| 6 | 5.1% | L37 GRIMER | L37 MUK |
| 7 | 5.1% | L38 MAGNETON | L38 ELECTABUZZ |
| 8 | 4.3% | L33 MUK | L39 ELECTABUZZ |
| 9 | 1.2% | L37 MUK | L33 RAICHU |

##### Victory Road 1F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L26 GEODUDE | L46 GRAVELER |
| 1 | 19.9% | L31 GEODUDE | L42 RHYHORN |
| 2 | 15.2% | L36 GEODUDE | L45 GRAVELER |
| 3 | 9.8% | L39 ZUBAT | L46 MACHAMP |
| 4 | 9.8% | L44 ZUBAT | L44 GOLBAT |
| 5 | 9.8% | L41 GEODUDE | L46 GOLEM |
| 8 | 4.3% | L41 GRAVELER | L48 HITMONCHAN |
| 9 | 1.2% | L47 GRAVELER | L48 HITMONCHAN |

##### Pokemon Tower 3F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 8 | 4.3% | L20 HAUNTER | L25 HAUNTER |

##### Pokemon Tower 4F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 6 | 5.1% | L18 GASTLY | L19 GASTLY |
| 8 | 4.3% | L20 HAUNTER | L24 HAUNTER |

##### Pokemon Tower 5F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 6 | 5.1% | L20 CUBONE | L24 CUBONE |
| 8 | 4.3% | L22 HAUNTER | L27 HAUNTER |

##### Pokemon Tower 6F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L22 GASTLY | L23 GASTLY |
| 1 | 19.9% | L23 GASTLY | L24 GASTLY |
| 2 | 15.2% | L24 GASTLY | L25 GASTLY |
| 3 | 9.8% | L25 GASTLY | L26 GASTLY |
| 4 | 9.8% | L26 GASTLY | L27 GASTLY |
| 5 | 9.8% | L21 GASTLY | L23 GASTLY |
| 6 | 5.1% | L22 CUBONE | L24 CUBONE |
| 7 | 5.1% | L27 GASTLY | L28 HAUNTER |
| 8 | 4.3% | L22 HAUNTER | L29 HAUNTER |
| 9 | 1.2% | L27 HAUNTER | L30 GENGAR |

##### Pokemon Tower 7F

Grass (rate 20)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 7 | 5.1% | L29 GASTLY | L28 HAUNTER |
| 8 | 4.3% | L24 HAUNTER | L29 HAUNTER |
| 9 | 1.2% | L29 HAUNTER | L32 GENGAR |

##### Seafoam Islands B1F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L36 ZUBAT | L36 GOLBAT |
| 3 | 9.8% | L28 KRABBY | L38 KINGLER |
| 4 | 9.8% | L27 GOLBAT | L37 GOLBAT |
| 5 | 9.8% | L29 SLOWPOKE | L33 SLOWPOKE |
| 6 | 5.1% | L18 ZUBAT | L38 JYNX |
| 8 | 4.3% | L22 SEEL | L35 SLOWPOKE |
| 9 | 1.2% | L26 SEEL | L38 SLOWBRO |

##### Seafoam Islands B2F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 1 | 19.9% | L27 KRABBY | L26 KRABBY |
| 2 | 15.2% | L36 ZUBAT | L36 GOLBAT |
| 3 | 9.8% | L27 GOLBAT | L38 KINGLER |
| 4 | 9.8% | L28 KINGLER | L37 GOLBAT |
| 5 | 9.8% | L24 SEEL | L33 SLOWPOKE |
| 6 | 5.1% | L29 KRABBY | L38 JYNX |
| 7 | 5.1% | L36 GOLBAT | L28 KINGLER |
| 8 | 4.3% | L31 SLOWPOKE | L35 SLOWPOKE |
| 9 | 1.2% | L31 SLOWBRO | L38 SLOWBRO |

##### Seafoam Islands B3F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L27 GOLBAT | L36 GOLBAT |
| 2 | 15.2% | L29 KRABBY | L38 JYNX |
| 3 | 9.8% | L27 ZUBAT | L39 KINGLER |
| 4 | 9.8% | L30 KINGLER | L34 SEEL |
| 5 | 9.8% | L26 SEEL | L35 SEEL |
| 6 | 5.1% | L31 KRABBY | L40 JYNX |
| 7 | 5.1% | L30 SEEL | L45 GOLBAT |
| 8 | 4.3% | L28 DEWGONG | L39 DEWGONG |
| 9 | 1.2% | L32 DEWGONG | L40 DEWGONG |

Water (rate 5)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 6 | 5.1% | L40 TENTACOOL | L40 TENTACRUEL |

##### Seafoam Islands B4F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L30 KRABBY | L38 JYNX |
| 3 | 9.8% | L32 KINGLER | L39 KINGLER |
| 4 | 9.8% | L28 SEEL | L34 SEEL |
| 5 | 9.8% | L32 SEEL | L35 SEEL |
| 6 | 5.1% | L27 GOLBAT | L40 JYNX |
| 7 | 5.1% | L45 ZUBAT | L45 GOLBAT |
| 8 | 4.3% | L30 DEWGONG | L39 DEWGONG |
| 9 | 1.2% | L34 DEWGONG | L40 DEWGONG |

Water (rate 5)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 6 | 5.1% | L40 TENTACOOL | L40 TENTACRUEL |

##### Pokemon Mansion 1F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L23 GRIMER | L33 GRIMER |
| 3 | 9.8% | L26 GROWLITHE | L36 GROWLITHE |
| 6 | 5.1% | L30 GROWLITHE | L32 GROWLITHE |
| 7 | 5.1% | L26 GRIMER | L36 GRIMER |
| 8 | 4.3% | L34 GROWLITHE | L40 MAGMAR |
| 9 | 1.2% | L38 GROWLITHE | L45 MAGMAR |

##### Seafoam Islands 1F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L18 ZUBAT | L25 ZUBAT |
| 1 | 19.9% | L25 KRABBY | L30 KRABBY |
| 2 | 15.2% | L27 KRABBY | L32 KRABBY |
| 3 | 9.8% | L27 ZUBAT | L33 GOLBAT |
| 4 | 9.8% | L36 ZUBAT | L35 GOLBAT |
| 5 | 9.8% | L28 SLOWPOKE | L32 SLOWPOKE |
| 6 | 5.1% | L30 SLOWPOKE | L35 SLOWPOKE |
| 7 | 5.1% | L9 ZUBAT | L32 GOLBAT |
| 8 | 4.3% | L27 GOLBAT | L35 JYNX |
| 9 | 1.2% | L36 GOLBAT | L36 JYNX |

##### Victory Road 2F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L31 GEODUDE | L46 GRAVELER |
| 1 | 19.9% | L36 GEODUDE | L42 RHYHORN |
| 2 | 15.2% | L41 GEODUDE | L45 GRAVELER |
| 3 | 9.8% | L44 ZUBAT | L46 MACHAMP |
| 4 | 9.8% | L39 GOLBAT | L44 GOLBAT |
| 5 | 9.8% | L44 GRAVELER | L45 GOLEM |
| 7 | 5.1% | L47 ONIX | L47 RHYDON |
| 8 | 4.3% | L39 MACHOKE | L48 HITMONLEE |
| 9 | 1.2% | L42 MACHOKE | L48 HITMONLEE |

##### Digletts Cave

Grass (rate 20)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 8 | 4.3% | L29 DUGTRIO | L24 DUGTRIO |
| 9 | 1.2% | L31 DUGTRIO | L24 DUGTRIO |

##### Victory Road 3F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L36 GEODUDE | L47 GRAVELER |
| 1 | 19.9% | L44 GOLBAT | L43 GEODUDE |
| 2 | 15.2% | L41 GEODUDE | L46 MACHAMP |
| 3 | 9.8% | L49 ONIX | L47 GOLBAT |
| 4 | 9.8% | L46 GEODUDE | L45 GOLEM |
| 5 | 9.8% | L41 GRAVELER | L46 ONIX |
| 6 | 5.1% | L42 MACHOKE | L46 RHYDON |
| 7 | 5.1% | L45 MACHOKE | L48 HITMONCHAN |
| 8 | 4.3% | L47 GRAVELER | L48 HITMONLEE |
| 9 | 1.2% | L47 GRAVELER | L48 HITMONLEE |

##### Pokemon Mansion 2F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 2 | 15.2% | L26 GRIMER | L36 GRIMER |
| 3 | 9.8% | L29 GRIMER | L39 GRIMER |
| 4 | 9.8% | L40 RATTATA | L40 MUK |
| 6 | 5.1% | L32 GRIMER | L42 MUK |
| 7 | 5.1% | L35 GRIMER | L40 MAGMAR |
| 8 | 4.3% | L35 MUK | L42 MAGMAR |
| 9 | 1.2% | L38 MUK | L45 MAGMAR |

##### Pokemon Mansion 3F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L40 RATTATA | L37 RATTATA |
| 1 | 19.9% | L40 RATICATE | L37 RATICATE |
| 2 | 15.2% | L32 GRIMER | L36 GRIMER |
| 3 | 9.8% | L35 GRIMER | L39 GRIMER |
| 4 | 9.8% | L43 RATTATA | L40 MUK |
| 5 | 9.8% | L43 RATICATE | L40 RATICATE |
| 6 | 5.1% | L38 GRIMER | L42 MUK |
| 7 | 5.1% | L38 GRIMER | L40 MAGMAR |
| 8 | 4.3% | L38 MUK | L42 MAGMAR |
| 9 | 1.2% | L41 MUK | L45 MAGMAR |

##### Pokemon Mansion B1F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L35 GRIMER | L37 RATICATE |
| 1 | 19.9% | L38 GRIMER | L37 MAGMAR |
| 2 | 15.2% | L37 RATICATE | L36 GRIMER |
| 3 | 9.8% | L40 RATICATE | L39 GRIMER |
| 4 | 9.8% | L41 MUK | L40 MUK |
| 5 | 9.8% | L43 RATICATE | L40 RATICATE |
| 6 | 5.1% | L24 DITTO | L7 DITTO |
| 7 | 5.1% | L46 RATICATE | L40 MAGMAR |
| 8 | 4.3% | L18 DITTO | L25 DITTO |
| 9 | 1.2% | L12 DITTO | L30 DITTO |

##### Safari Zone East

Grass (rate 30)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L21 NIDORAN♂ | L32 TAUROS |
| 1 | 19.9% | L29 NIDORAN♀ | L33 RHYHORN |
| 2 | 15.2% | L22 EXEGGCUTE | L35 EXEGGCUTE |
| 3 | 9.8% | L21 TAUROS | L34 TAUROS |
| 4 | 9.8% | L32 NIDORINA | L36 CUBONE |
| 5 | 9.8% | L19 CUBONE | L36 MAROWAK |
| 6 | 5.1% | L26 EXEGGCUTE | L36 SCYTHER |
| 7 | 5.1% | L24 MAROWAK | L37 PINSIR |
| 8 | 4.3% | L21 CHANSEY | L35 CHANSEY |
| 9 | 1.2% | L15 SCYTHER | L40 SCYTHER |

##### Safari Zone North

Grass (rate 30)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L36 NIDORAN♂ | L32 NIDOQUEEN |
| 1 | 19.9% | L14 NIDORAN♀ | L33 NIDOKING |
| 2 | 15.2% | L20 EXEGGCUTE | L35 CUBONE |
| 3 | 9.8% | L25 RHYHORN | L34 KANGASKHAN |
| 4 | 9.8% | L23 NIDORINA | L34 RHYHORN |
| 5 | 9.8% | L28 KANGASKHAN | L36 MAROWAK |
| 6 | 5.1% | L16 CUBONE | L35 KANGASKHAN |
| 7 | 5.1% | L33 KANGASKHAN | L35 RHYHORN |
| 8 | 4.3% | L25 SCYTHER | L36 RHYHORN |
| 9 | 1.2% | L15 PINSIR | L40 CHANSEY |

##### Safari Zone West

Grass (rate 30)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L29 NIDORAN♂ | L35 PARASECT |
| 1 | 19.9% | L21 NIDORAN♀ | L33 VENOMOTH |
| 2 | 15.2% | L22 EXEGGCUTE | L35 PINSIR |
| 3 | 9.8% | L21 TAUROS | L34 SCYTHER |
| 4 | 9.8% | L32 NIDORINO | L36 BUTTERFREE |
| 5 | 9.8% | L19 CUBONE | L36 BEEDRILL |
| 6 | 5.1% | L26 EXEGGCUTE | L36 DODRIO |
| 7 | 5.1% | L24 MAROWAK | L36 FEAROW |
| 8 | 4.3% | L25 PINSIR | L36 PIDGEOT |
| 9 | 1.2% | L27 TANGELA | L40 PIDGEOT |

##### Safari Zone Center

Grass (rate 30)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L14 NIDORAN♂ | L32 NIDORINO |
| 1 | 19.9% | L36 NIDORAN♀ | L32 NIDORINA |
| 2 | 15.2% | L24 EXEGGCUTE | L35 EXEGGCUTE |
| 3 | 9.8% | L20 RHYHORN | L34 RHYHORN |
| 4 | 9.8% | L23 NIDORINO | L36 NIDOKING |
| 5 | 9.8% | L27 PARASECT | L36 NIDOQUEEN |
| 6 | 5.1% | L27 PARAS | L36 WEEPINBELL |
| 7 | 5.1% | L32 PARASECT | L37 WEEPINBELL |
| 8 | 4.3% | L22 TANGELA | L35 TANGELA |
| 9 | 1.2% | L7 CHANSEY | L32 CHANSEY |

##### Cerulean Cave 2F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L52 GOLBAT | L64 GOLEM |
| 1 | 19.9% | L57 GOLBAT | L63 SANDSLASH |
| 2 | 15.2% | L50 GRAVELER | L62 WIGGLYTUFF |
| 3 | 9.8% | L56 SANDSLASH | L61 MAROWAK |
| 4 | 9.8% | L50 RHYHORN | L65 DODRIO |
| 6 | 5.1% | L58 GLOOM | L64 MAGNETON |
| 7 | 5.1% | L58 WEEPINBELL | L63 CHANSEY |
| 8 | 4.3% | L60 RHYDON | L64 RAICHU |
| 9 | 1.2% | L58 RHYDON | L65 RAICHU |

##### Cerulean Cave B1F

Grass (rate 25)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L54 GOLBAT | L64 HYPNO |
| 1 | 19.9% | L59 GOLBAT | L63 GOLDUCK |
| 2 | 15.2% | L55 GRAVELER | L62 GOLBAT |
| 3 | 9.8% | L52 RHYHORN | L61 SANDSLASH |
| 4 | 9.8% | L62 RHYDON | L65 PARASECT |
| 5 | 9.8% | L60 DITTO | L60 SLOWBRO |
| 6 | 5.1% | L56 CHANSEY | L64 KADABRA |
| 7 | 5.1% | L65 DITTO | L63 DITTO |
| 8 | 4.3% | L55 LICKITUNG | L64 DITTO |
| 9 | 1.2% | L50 LICKITUNG | L65 ALAKAZAM |

##### Cerulean Cave 1F

Grass (rate 10)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 0 | 19.9% | L50 GOLBAT | L64 RHYDON |
| 1 | 19.9% | L55 GOLBAT | L63 GOLEM |
| 2 | 15.2% | L45 GRAVELER | L62 ELECTRODE |
| 3 | 9.8% | L55 GLOOM | L61 LICKITUNG |
| 4 | 9.8% | L55 WEEPINBELL | L65 CHANSEY |
| 5 | 9.8% | L52 SANDSLASH | L60 DITTO |
| 6 | 5.1% | L54 VENOMOTH | L64 VILEPLUME |
| 7 | 5.1% | L54 PARASECT | L63 VICTREEBEL |
| 8 | 4.3% | L55 DITTO | L64 RAICHU |
| 9 | 1.2% | L60 DITTO | L65 RAICHU |

##### Rock Tunnel B1F

Grass (rate 15)

| Slot | Chance | Original | Legacy |
|---|---|---|---|
| 7 | 5.1% | L14 ONIX | L17 ONIX |

### 3.8 Items, shops, prizes, trades

#### Prices

> Local tweak: this clone also sets prices for MASTER_BALL, MOON_STONE, ETHER, MAX_ETHER, ELIXER and MAX_ELIXER, which are 0 in the original and in Legacy. See Part 6.

Source: `data/items/prices.asm` (97 rows in both). 12 change. Item names (`names.asm`), key item flags, `use_overworld`, `use_party`, `guard_drink_items` and vending machine prices (`vending_prices.asm`: Fresh Water 200, Soda Pop 300, Lemonade 350) are unchanged. Item descriptions are a new file (`data/text/item_descriptions.asm`, engine section).

| Item | Original | Legacy |
|---|---|---|
| HYPER POTION | 1500 | 1200 |
| SUPER POTION | 700 | 500 |
| POTION | 300 | 200 |
| REPEL | 350 | 10 |
| X ACCURACY | 950 | 5000 |
| GUARD SPEC | 700 | 3000 |
| DIRE HIT | 650 | 5000 |
| X ATTACK | 500 | 4000 |
| X DEFEND | 550 | 4000 |
| X SPEED | 350 | 4000 |
| X SPECIAL | 350 | 4000 |
| PP UP | 0 (not sold / no sell value) | 9800 |

TM prices (`data/items/tm_prices.asm`, in thousands): only TM04 changes, 1000 → 4000 (see section 3.2).

#### Shop stock

> The table below is the original data against Legacy's. In this clone most of these shops sell something else: see Part 6 (the row on Poke Mart stock).

Source: original `data/items/marts.asm`; Legacy `script_mart` lines in `scripts/` (the Legacy `marts.asm` is not assembled, see top). TMs are shown as `TMnn MOVE` with each tree's own numbering. 13 existing shops change, 1 is new, 1 unchanged, 2 original unreferenced stock lists are gone.

| Shop | Original | Legacy | Difference |
|---|---|---|---|
| CeladonMart2F Clerk 1 | GREAT_BALL, SUPER_POTION, REVIVE, SUPER_REPEL, ANTIDOTE, BURN_HEAL, ICE_HEAL, AWAKENING, PARLYZ_HEAL | POKE_BALL, GREAT_BALL, POTION, SUPER_POTION, REVIVE, SUPER_REPEL, FULL_HEAL, ANTIDOTE, PARLYZ_HEAL, AWAKENING, BURN_HEAL, ICE_HEAL | added: POKE_BALL, POTION, FULL_HEAL |
| CeladonMart2F Clerk 2 | TM32 DOUBLE_TEAM, TM33 REFLECT, TM02 RAZOR_WIND, TM07 HORN_DRILL, TM37 EGG_BOMB, TM01 MEGA_PUNCH, TM05 MEGA_KICK, TM09 TAKE_DOWN, TM17 SUBMISSION | TM01 MEGA_PUNCH, TM02 RAZOR_WIND, TM05 MEGA_KICK, TM09 TAKE_DOWN, TM20 RAGE, TM32 DOUBLE_TEAM, TM33 REFLECT, TM37 EGG_BOMB, TM40 SKULL_BASH | added: TM20 RAGE, TM40 SKULL_BASH; removed: TM07 HORN_DRILL, TM17 SUBMISSION |
| CeladonMart5F Clerk 1 | X_ACCURACY, GUARD_SPEC, DIRE_HIT, X_ATTACK, X_DEFEND, X_SPEED, X_SPECIAL | TM12 WATER_GUN, TM16 PAY_DAY, TM19 SEISMIC_TOSS, TM30 TELEPORT, TM34 BIDE, TM39 SWIFT, TM44 REST, TM45 THUNDER_WAVE | added: TM12 WATER_GUN, TM16 PAY_DAY, TM19 SEISMIC_TOSS, TM30 TELEPORT, TM34 BIDE, TM39 SWIFT, TM44 REST, TM45 THUNDER_WAVE; removed: X_ACCURACY, GUARD_SPEC, DIRE_HIT, X_ATTACK, X_DEFEND, X_SPEED, X_SPECIAL |
| CeladonMart5F Clerk 2 | HP_UP, PROTEIN, IRON, CARBOS, CALCIUM | HP_UP, PROTEIN, IRON, CARBOS, CALCIUM, X_ACCURACY, X_ATTACK, X_DEFEND, X_SPEED, X_SPECIAL, DIRE_HIT, GUARD_SPEC | added: X_ACCURACY, X_ATTACK, X_DEFEND, X_SPEED, X_SPECIAL, DIRE_HIT, GUARD_SPEC |
| CeruleanMart | POKE_BALL, POTION, ESCAPE_ROPE, REPEL, ANTIDOTE, BURN_HEAL, AWAKENING, PARLYZ_HEAL | POKE_BALL, POTION, REPEL, ESCAPE_ROPE, ANTIDOTE, PARLYZ_HEAL, AWAKENING, BURN_HEAL | order only |
| CinnabarMart | ULTRA_BALL, GREAT_BALL, HYPER_POTION, MAX_REPEL, ESCAPE_ROPE, FULL_HEAL, REVIVE | ULTRA_BALL, HYPER_POTION, MAX_REPEL, ESCAPE_ROPE, FULL_HEAL, REVIVE, TM11 BUBBLEBEAM, TM28 DIG, TM31 MIMIC, TM35 METRONOME, TM36 SELFDESTRUCT, TM40 SKULL_BASH, TM46 PSYWAVE, TM49 TRI_ATTACK | added: TM11 BUBBLEBEAM, TM28 DIG, TM31 MIMIC, TM35 METRONOME, TM36 SELFDESTRUCT, TM40 SKULL_BASH, TM46 PSYWAVE, TM49 TRI_ATTACK; removed: GREAT_BALL |
| FuchsiaMart | ULTRA_BALL, GREAT_BALL, HYPER_POTION, REVIVE, FULL_HEAL, SUPER_REPEL | GREAT_BALL, ULTRA_BALL, SUPER_POTION, HYPER_POTION, REVIVE, FULL_HEAL, SUPER_REPEL | added: SUPER_POTION |
| IndigoPlateauLobby | ULTRA_BALL, GREAT_BALL, FULL_RESTORE, MAX_POTION, FULL_HEAL, REVIVE, MAX_REPEL | ULTRA_BALL, HYPER_POTION, FULL_RESTORE, REVIVE, FULL_HEAL, MAX_REPEL, TM04 FLAMETHROWER, TM13 ICE_BEAM, TM17 SUBMISSION, TM21 MEGA_DRAIN, TM22 SOLARBEAM, TM24 THUNDERBOLT, TM42 DREAM_EATER, TM48 ROCK_SLIDE | added: HYPER_POTION, TM04 FLAMETHROWER, TM13 ICE_BEAM, TM17 SUBMISSION, TM21 MEGA_DRAIN, TM22 SOLARBEAM, TM24 THUNDERBOLT, TM42 DREAM_EATER, TM48 ROCK_SLIDE; removed: GREAT_BALL, MAX_POTION |
| IndigoPlateauLobbyPostGame (new shop) | - | TM03 SWORDS_DANCE, TM06 TOXIC, TM07 HORN_DRILL, TM08 BODY_SLAM, TM10 DOUBLE_EDGE, TM14 BLIZZARD, TM25 THUNDER, TM26 EARTHQUAKE, TM27 FISSURE, TM29 PSYCHIC_M, TM38 FIRE_BLAST, TM43 SKY_ATTACK, TM47 EXPLOSION, PP_UP | all new |
| LavenderMart | GREAT_BALL, SUPER_POTION, REVIVE, ESCAPE_ROPE, SUPER_REPEL, ANTIDOTE, BURN_HEAL, ICE_HEAL, PARLYZ_HEAL | POKE_BALL, GREAT_BALL, POTION, SUPER_POTION, REVIVE, FULL_HEAL, ESCAPE_ROPE, SUPER_REPEL | added: POKE_BALL, POTION, FULL_HEAL; removed: ANTIDOTE, BURN_HEAL, ICE_HEAL, PARLYZ_HEAL |
| PewterMart | POKE_BALL, POTION, ESCAPE_ROPE, ANTIDOTE, BURN_HEAL, AWAKENING, PARLYZ_HEAL | POKE_BALL, POTION, ESCAPE_ROPE, REPEL, ANTIDOTE, PARLYZ_HEAL, AWAKENING | added: REPEL; removed: BURN_HEAL |
| SaffronMart | GREAT_BALL, HYPER_POTION, MAX_REPEL, ESCAPE_ROPE, FULL_HEAL, REVIVE | GREAT_BALL, ULTRA_BALL, SUPER_POTION, HYPER_POTION, REVIVE, FULL_HEAL, SUPER_REPEL, ESCAPE_ROPE | added: ULTRA_BALL, SUPER_POTION, SUPER_REPEL; removed: MAX_REPEL |
| VermilionMart | POKE_BALL, SUPER_POTION, ICE_HEAL, AWAKENING, PARLYZ_HEAL, REPEL | POKE_BALL, GREAT_BALL, POTION, SUPER_POTION, REVIVE, REPEL, ANTIDOTE, PARLYZ_HEAL, AWAKENING, BURN_HEAL | added: GREAT_BALL, POTION, REVIVE, ANTIDOTE, BURN_HEAL; removed: ICE_HEAL |
| ViridianMart | POKE_BALL, POTION, ANTIDOTE, PARLYZ_HEAL, BURN_HEAL | POKE_BALL, POTION, ANTIDOTE, PARLYZ_HEAL | removed: BURN_HEAL |
| UnusedBikeShop (shop removed, was unreferenced) | BICYCLE | - | all removed |
| UnusedMart (shop removed, was unreferenced) | GREAT_BALL, HYPER_POTION, SUPER_POTION, FULL_HEAL, REVIVE | - | all removed |

Items sold nowhere in Legacy that were sold in the original: BICYCLE (unreferenced list) and MAX_POTION. Newly sold: PP_UP (post-game clerk). Original TMs no longer sold: none among referenced shops. Many TMs are newly sold (water gun, thunder wave, swift, rest and others, see tables).

#### Game Corner prizes

Source: `data/events/prizes.asm`, `prize_mon_levels.asm` (levels keyed by species). 8 slots change. Prize coin costs in parentheses. The prize room and coin seller are in Part 2.

| Window | Slot | Original (item, coins) | Legacy (item, coins) |
|---|---|---|---|
| Mon1 | 2 | VULPIX (1000) L18 | SEEL (500) L20 |
| Mon1 | 3 | WIGGLYTUFF (2680) L22 | MAGMAR (1500) L22 |
| Mon2 | 1 | SCYTHER (6500) L30 | ELECTABUZZ (1500) L22 |
| Mon2 | 2 | PINSIR (6500) L30 | DRATINI (3000) L25 |
| Mon2 | 3 | PORYGON (9999) L26 | PORYGON (4500) L30 |
| TMs | 1 | TM23 DRAGON_RAGE (3300) | TM23 DRAGON_RAGE (1000) |
| TMs | 2 | TM15 HYPER_BEAM (5500) | TM15 HYPER_BEAM (5000) |
| TMs | 3 | TM50 SUBSTITUTE (7700) | TM50 SUBSTITUTE (3000) |

#### In-game trades

Source: `data/events/trades.asm`. 10 rows; 1 changes (row 7, the original unused MARTY). Format `give → get`. Eight rows are used by scripts; STINGER and BART are unused in both trees.

| Row | Original | Legacy |
|---|---|---|
| 7 | PIDGEOT → PIDGEOT (TRADE_DIALOGSET_EVOLUTION, "MARTY") | POLIWHIRL → JYNX (TRADE_DIALOGSET_EVOLUTION, "LOLA") |

### 3.9 Pokédex, cries, palettes, menu icons

- Pokédex entries (`data/pokemon/dex_entries.asm`, `dex_text.asm`, `dex_order.asm`) and cries (`data/pokemon/cries.asm`): unchanged (files identical).
- Menu icons (`data/pokemon/menu_icons.asm`, `constants/icon_constants.asm`): original used 11 shared icon types through `data/icon_pointers.asm` (deleted); Legacy has one icon constant per species. All 151 rows map to the icon of the same species (checked by name; the two Nidoran rows differ only in punctuation). Original icon use: MON 59, WATER 15, QUADRUPED 15, GRASS 12, BUG 12, BIRD 12, HELIX 8, SNAKE 7, FAIRY 5, BALL 4, PIKACHU 2. The icon graphics are in Part 1.
- Palettes (`data/pokemon/palettes.asm`): 152 rows (MISSINGNO plus 151). 22 species change:

| Species | Original | Legacy |
|---|---|---|
| RATTATA | PAL_GREYMON | PAL_PURPLEMON |
| RATICATE | PAL_GREYMON | PAL_BROWNMON |
| SANDSHREW | PAL_BROWNMON | PAL_YELLOWMON |
| SANDSLASH | PAL_BROWNMON | PAL_YELLOWMON |
| GOLDUCK | PAL_CYANMON | PAL_BLUEMON |
| GROWLITHE | PAL_BROWNMON | PAL_REDMON |
| GOLEM | PAL_GREYMON | PAL_BROWNMON |
| SHELLDER | PAL_GREYMON | PAL_PURPLEMON |
| CLOYSTER | PAL_GREYMON | PAL_PURPLEMON |
| VOLTORB | PAL_YELLOWMON | PAL_REDMON |
| ELECTRODE | PAL_YELLOWMON | PAL_REDMON |
| CUBONE | PAL_GREYMON | PAL_BROWNMON |
| MAROWAK | PAL_GREYMON | PAL_BROWNMON |
| STARMIE | PAL_GREYMON | PAL_PURPLEMON |
| JYNX | PAL_MEWMON | PAL_PURPLEMON |
| TAUROS | PAL_GREYMON | PAL_BROWNMON |
| DITTO | PAL_GREYMON | PAL_PURPLEMON |
| EEVEE | PAL_GREYMON | PAL_BROWNMON |
| PORYGON | PAL_GREYMON | PAL_CINNABAR |
| DRATINI | PAL_GREYMON | PAL_BLUEMON |
| MEWTWO | PAL_MEWMON | PAL_PURPLEMON |
| MEW | PAL_MEWMON | PAL_PINKMON |

### 3.10 Can all 151 Pokémon be obtained in one playthrough?

The README says so. Method: a script takes every source in the data (wild grass and water tables, the three rods, static encounters, gifts, fossils, Game Corner prizes, used in-game trades) and then adds evolutions and trades whose given Pokémon is obtainable, until nothing new is added. Result from the data: Legacy 151 of 151 reachable; the original 137 of 151, ignoring either/or choices and counting link-trade evolutions as obtainable. Original gaps: Weedle, Kakuna, Beedrill, Ekans, Arbok, Raichu (the starter Pikachu refuses the Thunder Stone and there is no wild Pikachu), Meowth, Persian, Koffing, Weezing, Electabuzz, Magmar, Jynx, Mew. Pokémon found in the wild (grass, water, rod or static): original 91, Legacy 126; 36 become newly findable, 1 (Machoke) is removed from the wild.

What supports the claim, and where it depends on something else:

- Wild, rods and static encounters cover 126 species. The remaining 25 come as follows.
- Evolution only (nothing else needed beyond the base form): Ivysaur, Venusaur, Charmeleon, Charizard, Wartortle, Blastoise, Arbok, Clefable, Ninetales, Persian, Arcanine, Rapidash, Exeggutor, Weezing, Vaporeon, Jolteon, Flareon, Omastar, Kabutops, Dragonite. Stone evolutions need a stone; Fire, Thunder, Water and Leaf stones are sold in Celadon Mart 4F; Moon Stones are item balls on Route 2, Mt. Moon 1F and Rocket Hideout B2F (item objects present in both trees), and this clone also sells them in the general Poke Mart list (Part 6).
- Gift or purchase only: Pikachu (starter), Lapras (Silph Co. 7F), Aerodactyl (Old Amber from the Museum, revived at the Cinnabar Lab), Porygon (Game Corner prize, 4500 coins).
- Static: Snorlax (Routes 12 and 16, needs the Poké Flute), Articuno, Zapdos, Moltres, Mewtwo, and Mew (Pokémon Mansion B1F, only after the Oak fight, which needs 150 owned per Part 2). Mew therefore depends on the other 150 being reachable, which the data shows, and on the Mansion Oak party issue below.
- Either/or choices: the Fighting Dojo gives only one of Hitmonlee or Hitmonchan, but both are findable elsewhere (they are in the wild tables in Legacy). The Mt. Moon fossil is one of Helix or Dome; the Fuchsia gift gives the other fossil Pokémon at level 10, and both Omanyte and Kabuto are also on the Seafoam Super Rod. Starters: Bulbasaur, Charmander and Squirtle are all gifts and also appear in the wild.
- Trades (each needs the player to give a specific Pokémon): Dugtrio (give Lickitung), Mr. Mime (Clefairy), Muk (Kangaskhan), Parasect (Tangela), Jynx (Poliwhirl), Rhydon (Golduck), Dewgong (Growlithe), Machoke (Cubone). The checker only counted trades whose given Pokémon was already reachable.
- Not verified: that every wild map is reachable in play order (needs HM and badge checks), that Safari Zone entry fees or Game Corner coin costs are affordable, and that Mew's Oak fight works as intended (Part 2 reports party 8 vs 2).

Per species in Pokédex order. Columns: where it occurs in the wild or rods or as a static encounter in each tree, whether that is new, other Legacy sources (gift, fossil, prize, trade, evolution), and whether the data lets you obtain it in Legacy.

| # | Species | Wild/rod/static (original) | Wild/rod/static (Legacy) | Wild change | Other Legacy sources | Obtainable |
|---|---|---|---|---|---|---|
| 1 | BULBASAUR | - | grass/water | NEW in wild | gift | yes |
| 2 | IVYSAUR | - | - | - | evolution | yes |
| 3 | VENUSAUR | - | - | - | evolution | yes |
| 4 | CHARMANDER | - | grass/water | NEW in wild | gift | yes |
| 5 | CHARMELEON | - | - | - | evolution | yes |
| 6 | CHARIZARD | - | - | - | evolution | yes |
| 7 | SQUIRTLE | - | grass/water | NEW in wild | gift | yes |
| 8 | WARTORTLE | - | - | - | evolution | yes |
| 9 | BLASTOISE | - | - | - | evolution | yes |
| 10 | CATERPIE | grass/water | grass/water | - | - | yes |
| 11 | METAPOD | grass/water | grass/water | - | - | yes |
| 12 | BUTTERFREE | - | grass/water | NEW in wild | - | yes |
| 13 | WEEDLE | - | grass/water | NEW in wild | - | yes |
| 14 | KAKUNA | - | grass/water | NEW in wild | - | yes |
| 15 | BEEDRILL | - | grass/water | NEW in wild | - | yes |
| 16 | PIDGEY | grass/water | grass/water | - | - | yes |
| 17 | PIDGEOTTO | grass/water | grass/water | - | - | yes |
| 18 | PIDGEOT | - | grass/water | NEW in wild | - | yes |
| 19 | RATTATA | grass/water | grass/water | - | - | yes |
| 20 | RATICATE | grass/water | grass/water | - | - | yes |
| 21 | SPEAROW | grass/water | grass/water | - | - | yes |
| 22 | FEAROW | grass/water | grass/water | - | - | yes |
| 23 | EKANS | - | grass/water | NEW in wild | - | yes |
| 24 | ARBOK | - | - | - | evolution | yes |
| 25 | PIKACHU | - | - | - | gift | yes |
| 26 | RAICHU | - | grass/water | NEW in wild | - | yes |
| 27 | SANDSHREW | grass/water | grass/water | - | - | yes |
| 28 | SANDSLASH | grass/water | grass/water | - | - | yes |
| 29 | NIDORAN♂ | grass/water | grass/water | - | - | yes |
| 30 | NIDORINA | grass/water | grass/water | - | - | yes |
| 31 | NIDOQUEEN | - | grass/water | NEW in wild | - | yes |
| 32 | NIDORAN♂ | grass/water | grass/water | - | - | yes |
| 33 | NIDORINO | grass/water | grass/water | - | - | yes |
| 34 | NIDOKING | - | grass/water | NEW in wild | - | yes |
| 35 | CLEFAIRY | grass/water | grass/water | - | - | yes |
| 36 | CLEFABLE | - | - | - | evolution | yes |
| 37 | VULPIX | - | grass/water | NEW in wild | - | yes |
| 38 | NINETALES | - | - | - | evolution | yes |
| 39 | JIGGLYPUFF | grass/water | grass/water | - | - | yes |
| 40 | WIGGLYTUFF | - | grass/water | NEW in wild | - | yes |
| 41 | ZUBAT | grass/water | grass/water | - | - | yes |
| 42 | GOLBAT | grass/water | grass/water | - | - | yes |
| 43 | ODDISH | grass/water | grass/water | - | - | yes |
| 44 | GLOOM | grass/water | grass/water | - | - | yes |
| 45 | VILEPLUME | - | grass/water | NEW in wild | - | yes |
| 46 | PARAS | grass/water | grass/water | - | - | yes |
| 47 | PARASECT | grass/water | grass/water | - | trade | yes |
| 48 | VENONAT | grass/water | grass/water | - | - | yes |
| 49 | VENOMOTH | grass/water | grass/water | - | - | yes |
| 50 | DIGLETT | grass/water | grass/water | - | - | yes |
| 51 | DUGTRIO | grass/water | grass/water | - | trade | yes |
| 52 | MEOWTH | - | grass/water | NEW in wild | - | yes |
| 53 | PERSIAN | - | - | - | evolution | yes |
| 54 | PSYDUCK | grass/water | grass/water | - | - | yes |
| 55 | GOLDUCK | grass/water | grass/water | - | - | yes |
| 56 | MANKEY | grass/water | grass/water | - | - | yes |
| 57 | PRIMEAPE | grass/water | grass/water | - | - | yes |
| 58 | GROWLITHE | grass/water | grass/water | - | - | yes |
| 59 | ARCANINE | - | - | - | evolution | yes |
| 60 | POLIWAG | rod | rod | - | - | yes |
| 61 | POLIWHIRL | rod | rod | - | - | yes |
| 62 | POLIWRATH | - | rod | NEW in wild | - | yes |
| 63 | ABRA | grass/water | grass/water | - | prize | yes |
| 64 | KADABRA | grass/water | grass/water | - | - | yes |
| 65 | ALAKAZAM | - | grass/water | NEW in wild | - | yes |
| 66 | MACHOP | grass/water | grass/water | - | - | yes |
| 67 | MACHOKE | grass/water | - | REMOVED from wild | trade evolution | yes |
| 68 | MACHAMP | - | grass/water | NEW in wild | - | yes |
| 69 | BELLSPROUT | grass/water | grass/water | - | - | yes |
| 70 | WEEPINBELL | grass/water | grass/water | - | - | yes |
| 71 | VICTREEBEL | - | grass/water | NEW in wild | - | yes |
| 72 | TENTACOOL | grass/water rod | grass/water rod | - | - | yes |
| 73 | TENTACRUEL | rod | grass/water rod | - | - | yes |
| 74 | GEODUDE | grass/water | grass/water | - | - | yes |
| 75 | GRAVELER | grass/water | grass/water | - | - | yes |
| 76 | GOLEM | - | grass/water | NEW in wild | - | yes |
| 77 | PONYTA | grass/water | grass/water | - | - | yes |
| 78 | RAPIDASH | - | - | - | evolution | yes |
| 79 | SLOWPOKE | grass/water | grass/water | - | - | yes |
| 80 | SLOWBRO | grass/water | grass/water | - | - | yes |
| 81 | MAGNEMITE | grass/water | grass/water | - | - | yes |
| 82 | MAGNETON | grass/water | grass/water | - | - | yes |
| 83 | FARFETCH'D | grass/water | grass/water | - | - | yes |
| 84 | DODUO | grass/water | grass/water | - | - | yes |
| 85 | DODRIO | grass/water | grass/water | - | - | yes |
| 86 | SEEL | grass/water | grass/water | - | prize | yes |
| 87 | DEWGONG | grass/water | grass/water | - | trade | yes |
| 88 | GRIMER | grass/water | grass/water rod | - | - | yes |
| 89 | MUK | grass/water | grass/water | - | trade | yes |
| 90 | SHELLDER | rod | rod | - | - | yes |
| 91 | CLOYSTER | - | rod | NEW in wild | - | yes |
| 92 | GASTLY | grass/water | grass/water | - | - | yes |
| 93 | HAUNTER | grass/water | grass/water | - | - | yes |
| 94 | GENGAR | - | grass/water | NEW in wild | - | yes |
| 95 | ONIX | grass/water | grass/water | - | - | yes |
| 96 | DROWZEE | grass/water | grass/water | - | - | yes |
| 97 | HYPNO | - | grass/water | NEW in wild | - | yes |
| 98 | KRABBY | grass/water rod | grass/water rod | - | - | yes |
| 99 | KINGLER | grass/water rod | grass/water rod | - | - | yes |
| 100 | VOLTORB | grass/water static | grass/water static | - | - | yes |
| 101 | ELECTRODE | static | grass/water static | - | - | yes |
| 102 | EXEGGCUTE | grass/water | grass/water | - | - | yes |
| 103 | EXEGGUTOR | - | - | - | evolution | yes |
| 104 | CUBONE | grass/water | grass/water | - | - | yes |
| 105 | MAROWAK | grass/water | grass/water | - | - | yes |
| 106 | HITMONLEE | - | grass/water | NEW in wild | gift | yes |
| 107 | HITMONCHAN | - | grass/water | NEW in wild | gift | yes |
| 108 | LICKITUNG | grass/water | grass/water | - | - | yes |
| 109 | KOFFING | - | grass/water | NEW in wild | - | yes |
| 110 | WEEZING | - | - | - | evolution | yes |
| 111 | RHYHORN | grass/water | grass/water | - | - | yes |
| 112 | RHYDON | grass/water | grass/water | - | trade | yes |
| 113 | CHANSEY | grass/water | grass/water | - | - | yes |
| 114 | TANGELA | grass/water | grass/water | - | - | yes |
| 115 | KANGASKHAN | grass/water | grass/water | - | - | yes |
| 116 | HORSEA | rod | rod | - | - | yes |
| 117 | SEADRA | rod | rod | - | - | yes |
| 118 | GOLDEEN | rod | rod | - | - | yes |
| 119 | SEAKING | rod | rod | - | - | yes |
| 120 | STARYU | grass/water rod | grass/water rod | - | - | yes |
| 121 | STARMIE | - | rod | NEW in wild | - | yes |
| 122 | MR.MIME | - | grass/water | NEW in wild | trade | yes |
| 123 | SCYTHER | grass/water | grass/water | - | - | yes |
| 124 | JYNX | - | grass/water | NEW in wild | trade | yes |
| 125 | ELECTABUZZ | - | grass/water | NEW in wild | prize | yes |
| 126 | MAGMAR | - | grass/water | NEW in wild | prize | yes |
| 127 | PINSIR | grass/water | grass/water | - | - | yes |
| 128 | TAUROS | grass/water | grass/water | - | - | yes |
| 129 | MAGIKARP | rod | rod | - | gift | yes |
| 130 | GYARADOS | rod | rod | - | - | yes |
| 131 | LAPRAS | - | - | - | gift | yes |
| 132 | DITTO | grass/water | grass/water | - | - | yes |
| 133 | EEVEE | - | grass/water | NEW in wild | gift | yes |
| 134 | VAPOREON | - | - | - | evolution | yes |
| 135 | JOLTEON | - | - | - | evolution | yes |
| 136 | FLAREON | - | - | - | evolution | yes |
| 137 | PORYGON | - | - | - | prize | yes |
| 138 | OMANYTE | - | rod | NEW in wild | fossil | yes |
| 139 | OMASTAR | - | - | - | evolution | yes |
| 140 | KABUTO | - | rod | NEW in wild | fossil | yes |
| 141 | KABUTOPS | - | - | - | evolution | yes |
| 142 | AERODACTYL | - | - | - | fossil | yes |
| 143 | SNORLAX | static | static | - | - | yes |
| 144 | ARTICUNO | static | static | - | - | yes |
| 145 | ZAPDOS | static | static | - | - | yes |
| 146 | MOLTRES | static | static | - | - | yes |
| 147 | DRATINI | rod | rod | - | prize | yes |
| 148 | DRAGONAIR | rod | rod | - | - | yes |
| 149 | DRAGONITE | - | - | - | evolution | yes |
| 150 | MEWTWO | static | static | - | - | yes |
| 151 | MEW | - | static | NEW in wild | - | yes |

### Changed only in code, no gameplay effect

- `data/battle_anims/subanimations.asm`: `Subanim_0CirclesCentering` type COORDFLIP → HVFLIP (the original comment said "should be SUBANIMTYPE_HVFLIP"). Animation fix only.
- `data/items/marts.asm`: rewritten but not included anywhere in Legacy. 10 of its 16 lists differ from the real shop scripts. It has no effect on the ROM.
- `data/trainers/name_pointers.asm`: changed but no longer included (the trainer name is copied from `wTrainerName`).
- `data/trainers/encounter_types.asm`: Joy and Jenny added to the female list, UNUSED_JUGGLER and CHIEF removed (constants follow the class renumbering).
- `data/trainers/ai_pointers.asm`, `move_choices.asm`: class rows follow the new classes; layer changes are in Part 1. Blackbelt uses GenericAI instead of BlackbeltAI.
- `data/types/names.asm`: BIRD name replaced by NORMAL (display only).
- `data/pokemon/menu_icons.asm`: nybble array replaced by one `db` per species (see section 3.9).
- Comments and whitespace in the files above, including the stale trailing comments in `special_moves.asm`.

## Part 4: Possible issues

Found by reading the code. None was reproduced in an emulator, and some may be intentional.

### Mechanics and systems

#### Likely to affect normal play

1. **All balls share one ball factor.** See "Catching Pokémon". (`engine/items/item_effects.asm`, about lines 265–277)
2. **The AI treats neutral moves as super effective.** Layer 3 compares with 10, but the routine it calls still returns 16 for neutral, so both get the same bonus. (`engine/battle/trainer_ai.asm`, line 481; `engine/battle/core.asm`, line 5557)
3. **The "better move" check reads past the move list.** `ld c, $0` follows `ld bc, NUM_MOVES + 1`, which leaves the loop counter at 0. With four moves, the loop reads the Pokémon's DVs as move numbers. Ordinary trainer DVs ($98, $88) match Crabhammer and Hi Jump Kick, so a better move is always "found". (`engine/battle/trainer_ai.asm`, lines 497–498)
4. **The player-prediction logic never runs.** See "AI code that is present but has no effect".
5. **The Pikachu badge boost is reversed.** Every species gains 1/4 per badge boost instead of 1/8, and Pikachu keeps 1/8; the comment and commit b5f9492 meant the reverse. See "Stronger badge boosts for Pikachu". (`engine/battle/core.asm`, `ApplyBadgeStatBoosts` `.applyBoostToStat`)

#### Hard mode, Pokémon above the cap

5. **Experience can lower a level.** If a caught or gift Pokémon is above the cap, gaining experience cuts it down to the cap. The new move loop then counts up from the old level and has to wrap around to finish. (`engine/battle/experience.asm`, lines 163 and 317–324)
6. **Rare Candy works above the cap.** The check is "equal to", not "at or above". (`engine/items/item_effects.asm`, `.useRareCandy`)
7. **The Daycare can miscount.** For a Pokémon above the cap, "levels grown" goes below zero and wraps to a large number, which also sets the fee. (`scripts/Daycare.asm`)

#### Edge cases

8. **Psywave at level 1 never finishes.** No value fits the allowed range, so the loop does not end. The original had this problem for the player only. (`engine/battle/core.asm`, lines 4998 and 5121)
9. **The Pokédex AREA list can overflow.** Poliwag, Goldeen, Horsea and Krabby match all 31 Super Rod maps, plus an end marker, in a 30-byte buffer. The bytes after it include saved ROM bank values. The visible effect was not verified. The same shortcut also lists places where those species are not found. (`data/wild/super_rod.asm`, `CheckMapForFishingMon`; `engine/items/item_effects.asm`, `FindWildLocationsOfMon`)
10. **The female fishing rod loads one tile too many.** The image has two tiles; the female table still asks for three. (`engine/overworld/player_animations.asm`, `GreenFishingTiles`)
11. **Virtual Console builds would disable MOVE.** The patch that blocks Pokédex printing still applies to that menu entry. (`engine/menus/pokedex.asm`)
12. **Unused leftovers.** `BoulderSwitchSoundCheck` is empty, `wStartBattleLevels` is never read, and `gfx/icons/desktop.ini` is a stray Windows file.

### World and scripts

1. `scripts/FuchsiaGoodRodHouse.asm` lines 43-44: `.ReceivedGiftText` (`_FuchsiaGoodRodHouseFishingGuruReceivedGiftText`, the "fished one up in the SEAFOAM ISLANDS" speech) is never printed. The gift is silent apart from the message from `GivePokemon`.
2. `scripts/GameCornerPrizeRoom.asm` lines 28-64: comments say "at least 1000 yen", "Spend 1000 yen" and "Receive 50 coins" in some places and "Spend 11000 yen" in another, but the code buys 500 coins (`$0500`) for 11000 yen (`hMoney` 01 10 00). The player text is correct; the comments are stale.
3. `scripts/SSAnneBow.asm` lines 54-63, two problems in the 500 yen gift. (a) Only the two low bytes of `wAmountMoneyWon` are written. If that memory still holds a value of 10,000 or more, the extra is paid too. (b) The script ends with `predef_jump AddBCDPredef`, so it returns to the text engine without `TextScriptEnd`. The text pointer is then a RAM address (the byte before `wAmountMoneyWon`), and RAM is read as text commands. The visible effect was not reproduced in an emulator.
4. `scripts/PokemonMansion2F.asm` / `data/maps/objects/PokemonMansion2F.asm` line 21: the object says party 8 but `data/trainers/parties.asm` has only 2 Oak parties. The script sets `wTrainerNo=2`, so the real party is 2. The object value 8 is unused but would be out of range if the script ever skipped the set.
5. `text/Route9.asm` and `text/Route9_2.asm`: the labels `_Route9Youngster1*` and `_Route9Youngster2*` are swapped compared with the original. In `scripts/Route9.asm` trainer 6 (object at (22,2), party 13) uses `Route9Youngster1*` and trainer 8 (object at (40,8), party 14) uses `Route9Youngster2*`, so each of these two NPCs says the other's original line. Whether this is deliberate is not known.
6. `scripts/SeafoamIslandsB4F.asm` line 5-6: `ret` after `jp CallFunctionInTable` is unreachable. Harmless.
7. `data/maps/objects/PowerPlant.asm` lines 2-16 and `data/maps/hide_show_data.asm` `PowerPlantHS`: the `const_export` order puts `POWERPLANT_CRAIG` last (15) while the object list puts Craig 10th, so the constants `POWERPLANT_CARBOS`, `POWERPLANT_HP_UP` (11, now no object) and the rest are shifted by one relative to the real object order. The table only holds SHOW rows, and every real object index (10 to 14) has a row, so nothing misbehaves. It is fragile if someone adds a HIDE row.
8. `scripts/VermilionCity.asm` lines 1-6 reset the cans on every frame in the city, and the original reset in `vermilion_gym_trash.asm` lines 50-55 is left as commented-out code. Intent looks deliberate (reset when leaving the gym) but the dead comment block remains.
9. Cinnabar Island map script zeroes `wOpponentAfterWrongAnswer` on every run (`scripts/CinnabarIsland.asm`). The variable is the quiz state of Cinnabar Gym, so the reset is harmless on the island, but the reason for the write is unclear. Not verified.
10. Sabrina's party order is the reverse of Koga's (`scripts/SaffronGym.asm` versus `scripts/FuchsiaGym.asm`). Correct by the code, but easy to break when parties are re-ordered.
11. Craig's text promises "the bird" but nothing is given (`scripts/PowerPlant.asm`, `PowerPlantCraigText`).

### Data

- `data/pokemon/evos_moves.asm`, DragonairEvosMoves: Dragon Rage appears twice in the learnset.
- `data/pokemon/evos_moves.asm`, GolduckEvosMoves: Disable at level 10 follows a level 28 entry (out of level order).
- `data/trainers/special_moves.asm`: Sabrina party 2 writes Substitute twice into party member 2; Prof. Oak party 1 writes move slot 2 of member 5 (Amnesia) twice, line 506.
- Prof. Oak: the Mansion object uses party 8 (`data/maps/objects/PokemonMansion2F.asm`) but the Oak class has parties 1 to 2 only; Part 2 says the script sets `wTrainerNo` to 2. Party 8 does not exist in `parties.asm`.
- `data/items/marts.asm` (Legacy) contains `HYPER_ POTION` (with a space) and `ELIXER`; it is not assembled, so it has no effect. Real shops list `HYPER_POTION` (`scripts/IndigoPlateauLobby.asm`).
- `data/items/prices.asm`: REPEL costs 10 (original 350); PP_UP is 9800 (original 0). X items cost 4000 each.
- The stale `data/items/marts.asm` Celadon 2F clerk 1 list contains TM_REST twice; not assembled.
- `data/moves/moves.asm`: STRUGGLE and 38 status moves are typed BIRD (neutral in the type chart). Struggle now hits Ghosts; status moves that used type checks no longer do. Night Shade (power 60) and Dragon Rage, Sonicboom, Psywave keep power 1 as fixed damage.
- `data/pokemon/base_stats/*.asm`: Hitmonchan Attack drops 105 → 50 while Special rises 35 → 105. Probably intentional but unusual.
- Level-1 move slots of evolved species are emptied in 83 species; they depend on the level-up learnset. A species caught in the wild at a low level may know fewer moves than in the original.
- Trainer parties in unused slots (comments "Unused") were also edited; they are not referenced by map objects (checked: only PROF_OAK 8 is a missing reference).

## Part 5: Not verified

- Nothing in this document was tested by playing. The ROM was only confirmed to build.
- **Original Yellow saves:** the layout comparison shows they would load with shifted data. Not tried with a real save.
- **Link battles** against the original game, or between Normal and Hard: the risk is inferred from the rule differences.
- **Pokédex AREA overflow:** the code can write past its buffer; what the player would see is unknown.
- **S.S. Anne cash gift:** the missing text ending is visible in the code; what the player would see is unknown.
- **Fuchsia City:** block at column 12, row 16 (step coordinates x 24-25, y 32-33) changed from `$50` to `$52`. What it looks like was not checked.
- **Trainer movesets:** the party tables show custom moves only. The other moves come from each species' learnset at that level and were not worked out.
- **All 151 in one playthrough:** every species has a source in the data, but the order of access and the costs of the Safari Zone and Game Corner were not checked.
- **Images** were counted, not compared visually.

## Part 6: Local tweaks on top of Legacy

These changes were made in this clone after V1.0.10 (commit `909b171`), and are not part of the published hack. Saves from V1.0.10 load unchanged: the only new save variables (ENCOUNTERS and REMATCH in the OPTION menu, one byte each) use bytes that were always unused padding.

| Change | Where |
|---|---|
| Talking to a Pokémon Center nurse heals at once: no text box, no question, no button press. The only messages left are for an empty party and for Pikachu asleep in the Pewter center. After the postgame, the Fuchsia nurse still offers the Nurse Joy battle. | `engine/events/pokecenter.asm` `DisplayPokemonCenterDialogue_`; `home/text_script.asm` `DisplayPokemonCenterDialogue`; `engine/menus/display_text_id_init.asm` (no box when text ID 1 is a nurse sprite); `scripts/FuchsiaPokecenter.asm`. The heal texts and `YesNoChoicePokeCenter` were removed. |
| A trainer who spots the player starts the battle without the pre-battle text. Talking to a trainer yourself still shows it. | `home/trainers.asm` `TalkToTrainer`, `DisplayEnemyTrainerTextAndStartBattle` |
| On CONTINUE, the current map's header, connection and tileset pointers are reread from the ROM instead of the save, so a save made with another build loads safely. | `engine/menus/main_menu.asm` `RefreshSavedMapPointers` |
| The second status page shows `EVOLVE:Lnn` under the name when the species evolves by level. | `engine/pokemon/status_screen.asm` `StatusScreen_PrintEvolveLevel` |
| A new OPTION menu row, `ENCOUNTERS`, with three values (right cycles ALL, NEW, OFF; left goes the other way). ALL (default, and what existing saves have) is the normal game. OFF stops random wild encounters (grass, caves, water, Safari Zone) and pauses Repel steps. NEW hides the species you already own from the grass, cave, water and Safari Zone encounters: owned means in the party, in the Day-Care, in the current box or in any other PC box. The Pokédex flags are not used, so evolving or releasing a Pokémon changes what appears (own Pidgey: no wild Pidgey; evolve it into Pidgeotto: Pidgey comes back and wild Pidgeotto stops). The filter runs before the species odds, so the remaining species share them equally. If you own every species of the area there is no encounter. The encounter rate roll and Repel work as before. Fishing (all three rods), static, gift and scripted battles are not filtered or affected. | `engine/menus/options.asm` `OptionsMenu_WildEncounters`; `engine/battle/wild_encounters.asm` `TryDoWildEncounter` (only OFF bails out early); `engine/battle/wild_pick.asm` `WildPickEqualMon`, `WildRemoveOwnedSlots`, `WildMarkOwned`, `WildMarkSRAMBank`, `WildMarkList`, `WildMarkSpecies` (bank $3D; SRAM boxes are read only after the first box change, and only in NEW); `constants/misc_constants.asm` `WILD_ENCOUNTERS_*`; `ram/wram.asm` `wWildEncountersOff` (first byte of the old `ds 54` padding; 0 = ALL, 1 = OFF, 2 = NEW, any other value counts as ALL) |
| All battle experience x5 (stacks with the trainer, traded and Exp. All rules). The quintuple is applied after the 1.5x boosts to the final per-Pokémon amount, so it is exactly 5x today's value; stat experience, the hard-mode level caps and the Day-Care/Rare Candy are unchanged. | `engine/battle/experience.asm` `GainExperience` (call to `QuintupleExp` after `BoostExp`), `QuintupleExp` |
| Wild grass, cave and water encounters: every distinct species in the map's table now has the same chance (1/n, n = number of distinct species, 1 to 10; with ENCOUNTERS : NEW only the species you do not own are counted, see the ENCOUNTERS row), and the level is picked uniformly among the slots that hold that species. Where the species appear is unchanged (except Cerulean Cave, next row), and so are the encounter rate roll, Repel, indoor and forest rules; fishing, static and scripted battles are untouched. The routine was moved from bank 4 to bank $3D and works on a copy of the 20-byte table on the stack. The slot percentages in section 3.7 and `data/wild/probabilities.asm` (`WildMonEncounterSlotChances`, now unused by the code) describe the data only, not the in-game odds. Example: Route 1 was Pidgey 64.5%, Rattata 30.1%, Spearow 5.5%; it is now 33.3% each. | `engine/battle/wild_encounters.asm` `TryDoWildEncounter` (far call; d = level, e = species, carry = no species left); `engine/battle/wild_pick.asm` `WildPickEqualMon`, `WildSlotSpecies`, `WildIsFirstOfSpecies`, `WildRandomIndex` (registers and stack only; no WRAM change; bank $3D) |
| Cerulean Cave (1F, 2F and B1F, walking encounters only) can produce any species except Articuno, Zapdos, Moltres, Mewtwo and Mew: 146 species, each with the same chance (1/146), the same on all three floors, whatever the floor's wild table lists. The level is that of a random slot of the floor's table, independent of the species (each floor: 60 10%, 61 10%, 62 10%, 63 20%, 64 30%, 65 20%). With ENCOUNTERS : NEW the species held in the party, the Day-Care, the current box or any other PC box are left out and the rest share the odds equally (ownership as in the ENCOUNTERS row: the species itself, not the Pokédex flags); if all 146 are held there is no encounter. The encounter rates, Repel and OFF are unchanged, and so are fishing, static encounters and every other map. The species tables in section 3.7 and in `data/wild/maps/CeruleanCave*.asm` no longer describe the cave's species, and the Pokédex AREA screen, which reads those tables, does not show the cave for the other species. | `engine/battle/wild_pick.asm` `WildPickEqualMon` (cave check: `wCurMap` and the grass table), `WildPickCerulean`, `WildCeruleanPool` (146 internal species indices), `WildClearSpeciesSet`, `WildSpeciesBit`, `WildIsMarked`, `WildMarkOwned` (32-byte species bitset on the stack, shared with the NEW filter of other maps through `WildRemoveOwnedSlots`; no WRAM change; bank $3D) |
| Super Rod fishing: every distinct species in the map's 4 slots now has the same chance (1/n, n = 1 to 4), and the level is picked uniformly among the slots that hold that species (a row with the same species twice, even apart, counts that species once). The bite chance, Old Rod and Good Rod (already 50/50 between 2 species) are untouched. The old 40/30/20/10.5 percent weights no longer describe the game: the slots in section 3.7 describe the data only. Example: Fuchsia City was Magikarp 89.5%, Gyarados 10.5%; it is now Magikarp 50% (L5, L10, L15 at 16.7% each) and Gyarados 50%. | `engine/items/super_rod.asm` `GenerateRandomFishingEncounter` (same in/out: hl = first pair, returns e = species, d = level), `SuperRodSlotSpecies`, `SuperRodIsFirstOfSpecies`, `SuperRodRandomIndex` (registers and stack only; no WRAM change; bank $3D) |
| Exp. All no longer halves the experience. Before, the enemy mon's base stats, catch rate and base exp were halved for Exp. All, and the party pass then divided the values that the fighters' pass had already divided. Now the fighters' pass splits the full values by the number of fighters, and the party pass splits the same full values by the party size (fighters included). The 7 bytes are saved on the stack before the fighters' pass and restored before the party pass; no WRAM change. Stat exp follows the same rule. Example, 1000 exp, 2 fighters, 6 in the party: each fighter gets 500 + 166 (was 250 + 41), each other Pokémon 166 (was 41). A party of 1 that fought gets the full amount twice (the split is 1 in both passes). The split is applied to the base values before the level formula, so the numbers are close to exact, with rounding. Without Exp. All nothing changes. The "Party gained" line used to print before any experience was computed and showed the stale amount of the last fighter; it now shows the total exp shared by the party (base exp x level / 7, x1.5 in trainer battles, x5, not divided by the party size; traded 1.5x not included), computed by `CalcPartyExpShare` before `DivideExpDataByNumMonsGainingExp` runs. Each member receives the total divided by the party size (base exp split first, so rounding can make it a little lower). All EXP. Points messages now print 5 digits (4 digits printed a garbage digit once x5 exp reached 10000). | `engine/battle/core.asm` `FaintEnemyPokemon` (Exp. All block; `.hasExpAll`), `engine/battle/experience.asm` `DivideExpDataByNumMonsGainingExp` (unchanged), `CalcPartyExpShare`, `CalcBaseExpGain`; `data/text/text_2.asm` `_ExpPointsText` |
| Trainer battles pay at least ¥5000. A computed prize below 5000 becomes exactly 5000; a prize of 5000 or more is unchanged. Wild battles, Pay Day and link battles are unchanged. | `engine/battle/core.asm` `TrainerBattleVictory` (block `; local tweak: trainer battles pay at least 5000`, before `MoneyForWinningText` is printed, so the message shows the paid amount) |
| Bag and PC items are always kept in one fixed order: normal items (key items included) A to Z by displayed name (é counts as e; the two unnamed `?????` items last), then TM01 to TM50, then HM01 to HM05. The sort is stable, so two stacks of the same item keep their order. It runs after every item added to the bag or the PC, and once when a save is loaded, so existing saves are sorted too (only the order of the entries changes, not the save layout). The SELECT swap/merge of items (also in the original game) and Legacy's START sort are removed: SELECT and START do nothing in item lists. SELECT still swaps moves in battle and party switching is unchanged. The Pallet Town fisher now says the bag keeps everything sorted by itself. | `engine/items/sort_inventory.asm` (new: `SortInventory`, `SortAllInventories`, `GetItemSortRank`, `ItemSortRanks` built from the alphabetical `rank_item` list); `engine/items/inventory.asm` `AddItemToInventory_`; `engine/menus/save.asm` `LoadSAV`; `home/list_menu.asm`; `engine/menus/start_sub_menus.asm` `StartMenu_Item`; `engine/menus/swap_items.asm` (deleted); `data/text/text_4.asm` (sort prompts removed); `text/PalletTown.asm` `_PalletTownFisherText` |
| Bill's PC shows how full the boxes are (display only, no save change). The small window in the PC menu reads `BOX No.NN` with the current box's count `NN/20` under it. The CHANGE BOX list shows the count of all 12 boxes as `NN/20` (empty boxes ` 0/20`) instead of the Poké Ball marker; the list is wider and the window on its left now reads `BOX` with the current box number. | `engine/pokemon/bills_pc.asm` `BillsPCMenu`, `BoxCapacityPCText`; `engine/menus/save.asm` `DisplayChangeBoxMenu`, `BoxNoText`, `BoxCapacityText` (counts from `GetMonCountsForAllBoxes`, unchanged) |
| SORT BOXES replaces PRINT BOX in the Bill's PC menu (the Game Boy Printer box print is no longer reachable there; `PrintPCBox` stays in the ROM, unused). It asks first ("Sort BOX 1-11 by POKéDEX number? Data will be saved. Is that OK?"); NO changes nothing, and if boxes 1-11 hold no Pokémon it only says so. YES sorts every Pokémon of boxes 1-11 by Pokédex number; the same species goes highest level first (levels above 127 count as 127), then in its previous order (box 1 slot 1 first); unknown species (index 0, MissingNo., above 190) go last. They are packed from box 1 on, 20 per box, and the boxes after the last used one end up empty. Box 12 is never touched. The first of boxes 1-11 with room then becomes the current box (box 12 if all 220 slots are full), and the game is saved, as CHANGE BOX does. Each Pokémon moves whole (box_struct, OT name, nickname, species list byte), so the starter Pikachu, recognised by its content, stays the starter. It takes about 0.5 to 1.6 s (measured in CPU cycles, without interrupt time) ("Sorting BOXes…" is shown) and ends with the save sound. Save safety: box 12 is made the current box and the game is saved before anything moves, so the main save stays valid; boxes 1-11 are then changed in place, and a Pokémon is always written to its new slot before its old slot is reused (the first Pokémon of each cycle of moves is also shown in the first free slot after the packed ones). A power-off mid-sort leaves at worst one Pokémon shown twice or one half-written copy, none lost; only when all 220 slots of boxes 1-11 are full is there no free slot, and a power-off during the move phase can then lose one Pokémon. No save layout change; the box checksums (written, never checked by the game) are recomputed. | `engine/pokemon/sort_boxes.asm` (new, bank 8 "Bill's PC" section: `BillsPCSortBoxes`, `SortBoxes`, `SortBoxes_Pack`, `SortBoxes_MakeKeys`, `SortBoxes_OrderByKeys`, `SortBoxes_CountingSort`, `SortBoxes_Permute`, `SortBoxes_BankChecksums` and helpers; scratch tables in `wBoxDataStart`..`wBoxDataEnd` while box 12 is safe in `sCurBoxData`, no new WRAM); `engine/pokemon/bills_pc.asm` `BillsPCMenu` (menu entry 5), `BillsPCMenuText` (`BillsPCPrintBox` removed); `main.asm`; `data/text/text_4.asm` `_SortBoxesConfirmText`, `_SortingBoxesText`, `_BoxesSortedText`, `_NothingToSortBoxesText`. Uses `GetMonCountsForAllBoxes`, `EmptyAllSRAMBoxes`, `SaveSAVtoSRAM` (save.asm, unchanged) and the `IndexToPokedex` predef |
| AUTO BOX SWITCH: when the current box becomes full, the game switches to another box and saves. The box counts as full when a caught Pokémon (party full) or a gift Pokémon (party full) makes it hold 20, or when CONTINUE loads a save whose current box already holds 20. The switch waits for the next moment the player is free to open the START menu: not during battles, text, warps, Safari Zone game over, link/cable club, trainer engagement, door steps, ledge jumps, spin tiles, NPC movement scripts or while a script holds or simulates the joypad (`wJoyIgnore`, `wd730` bits 0/5/7, `wd736` bits 0/1/6/7, `wNPCMovementScriptPointerTableNum`, `wFlags_0xcd60` bit 0, `wd72e` bit 6); until then it stays pending. It then takes the first of boxes 1-11 with room other than the current one; box 12 is never chosen, and a full box 12 also switches to the first of boxes 1-11 with room. If none has room, nothing happens and nothing is shown. Otherwise it switches exactly as CHANGE BOX does (on a save that never changed box, all SRAM boxes are first emptied, as CHANGE BOX does), saves the game, plays the save sound and shows "BOX n is full. / Switched to BOX m / Game saved." The catch-time "The POKéMON BOX is now full… Change the BOX at a POKéMON CENTER!" reminder is only shown when no switch is possible (all other boxes of 1-11 full); otherwise the switch message replaces it. Withdrawing from or depositing into the box at the PC does not trigger a switch, and neither does picking a full box with CHANGE BOX (until the next CONTINUE). The save is needed: as in CHANGE BOX, the new box's SRAM slot is emptied once its contents are the current box, so a switch without a save would lose it on reset. Save safety: the current box is copied to its SRAM slot and the new box read into WRAM (its slot kept), the game is saved, and only then is the new box's slot emptied (CHANGE BOX empties it before saving). A power-off at any point outside the save itself loses and duplicates nothing (checked after every SRAM write in a simulation of the real ROM bytes); a power-off during the save is the same risk as any save ("file data destroyed"). No save layout change: the pending flag is a new WRAM byte in the former padding after `wMartItemList`, not saved; the box checksums (written, never checked) are recomputed. | `engine/pokemon/auto_box_switch.asm` (new, bank 8 "Bill's PC" section after `sort_boxes.asm`: `AutoBoxSwitch`, `AutoBoxSwitch_FindTarget`, text pointer `AutoBoxSwitchTextPointer` shown through `DisplayTextID` as a text predef with ID `$20`; reuses `SortBoxes_GetBoxLocation`, `SortBoxes_CopyBox`, `SortBoxes_EmptyBoxSlot`, `SortBoxes_BankChecksums`, and `EmptyAllSRAMBoxes`, `SaveSAVtoSRAM` from save.asm, unchanged); `home/overworld.asm` `OverworldLoopLessDelay.notSimulating` (15-byte hook: flag check, `farcall AutoBoxSwitch`, restart the loop when it switched); `engine/items/item_effects.asm` `SendNewMonToBox` (sets the flag at 20; used by catching, `_GivePokemon` and the debug menu) and `ItemUseBall.boxCheck` (reminder only without a target); `engine/menus/save.asm` `LoadSAV` (sets the flag on a good load with a full current box; `AutoBoxSwitch` checks the count again, so NEW GAME afterwards is harmless); `ram/wram.asm` `wAutoBoxSwitchPending`; `main.asm`; `data/text/text_4.asm` `_AutoBoxSwitchedText` |
| Every general Poké Mart sells the same 48 items: Viridian, Pewter, Cerulean, Vermilion, Lavender, Celadon 4F, Fuchsia, Cinnabar, Saffron and both Indigo Plateau Lobby clerks. In order: Master, Ultra, Great and Poké Ball; Potion, Super, Hyper and Max Potion, Full Restore; Antidote, Burn, Ice, Awakening, Parlyz and Full Heal; Revive, Max Revive; Repel, Super and Max Repel; Escape Rope, Poké Doll; Moon, Fire, Thunder, Water and Leaf Stone; HP Up, Protein, Iron, Carbos, Calcium, Rare Candy, PP Up; Ether, Max Ether, Elixer, Max Elixer; X Accuracy, Guard Spec., Dire Hit, X Attack, X Defend, X Speed, X Special; Fresh Water, Soda Pop, Lemonade. Both Celadon Mart 2F clerks sell all 50 TMs in number order (no HMs); the 2F item counter is gone (its stock is in the 4F list), and Cinnabar and Indigo no longer sell TMs. Celadon 5F is unchanged. Prices that were 0: MASTER_BALL 50000, MOON_STONE 2100 (as Fire Stone), ETHER 1200, MAX_ETHER 2000, ELIXER 3000, MAX_ELIXER 4500; selling pays half, so these now sell for money. In a mart, buying and selling, the quantity is capped so that the full price times the quantity is at most 999999 (the BCD total stops there): UP, RIGHT and the DOWN wrap from 1 use the capped maximum. Only MASTER_BALL is affected (at most 19 per transaction; every other item and TM still goes to 99, or to the number owned when selling). The item and PC quantity menus outside marts are unchanged. The buy menu copies the list into its own 52-byte buffer (`wItemList` holds only 14 items); no save layout change. `data/items/marts.asm` is still not assembled and was not edited. | `macros/scripts/text.asm` `script_mart_all_items`, `script_mart_all_tms`, `script_mart` (assert on list length); `scripts/{ViridianMart,PewterMart,CeruleanMart,VermilionMart,LavenderMart,CeladonMart2F,CeladonMart4F,FuchsiaMart,CinnabarMart,SaffronMart,IndigoPlateauLobby}.asm`; `data/items/prices.asm`; `constants/menu_constants.asm` `MART_ITEM_LIST_CAPACITY`; `ram/wram.asm` `wMartItemList` ($c698, in the old `ds 80` padding after the tilemap union); `home/text_script.asm` `LoadMartItemList`; `engine/events/pokemart.asm` `DisplayPokemartDialogue_`, `CapMartQuantity`; `engine/battle/misc.asm` `InitList` |
| Trainer rematches. Talking to a regular trainer you have already beaten shows the after-battle text as before; after A or B the game asks "Battle again?" with YES/NO. NO ends the talk as before; YES starts the same battle the way a first fight started by talking does (no pre-battle text; after YES one more button press closes the question box, as the pre-battle text box did). With an empty party only the after-battle text is shown, as before. Trainers who spot you still only walk up while they are not beaten. The rematch team: every Pokémon becomes its final evolution (level and stone evolutions; there are no trade evolutions in this hack, and Eevee is the only branching one). Eevee becomes Vaporeon, Flareon or Jolteon after the type found most often among the trainer's other Pokémon after their own evolution (Water, Fire, Electric, either type slot); a tie for the most, or none of the three, gives Jolteon. Levels: with L the highest level in the trainer's party data and T the top level set by the OPTION row REMATCH (77 at the default 100, see the REMATCH row), each Pokémon gets T - (L - its level), at least T - 3, so at the default a team spans 74 to 77 like the postgame rival. Moves are the normal level-up moves for the new level, the special moves of `data/trainers/special_moves.asm` are still written on top (same party slots, since the order and count of the team do not change; the rematch trainers with special moves are YOUNGSTER 14, whose FISSURE slot becomes Sandslash, which learns it by TM, and Smith, Craig and Weebra, whose teams are already fully evolved); DVs are the usual trainer DVs and stats are computed for the new level. Prize money keeps the usual rule (base × level of the last Pokémon, at least ¥5000), with the raised level; at the default 100: ¥5000 for almost every class, ¥5390 for Gambler, Beauty and Gentleman, ¥6930 for Burglar and ¥7623 for Smith, Craig and Weebra when the last Pokémon is level 77. Never offered (the old after-battle text only): gym leaders, Giovanni, the Elite Four, the rival, Prof. Oak, Nurse Joy and Officer Jenny (by class); Pokémon that use a trainer header (Mew, Mewtwo, Articuno, Zapdos, Moltres, the Power Plant Voltorb and Electrode); the Rocket Hideout B1F Rocket (ROCKET 12, his battle opens the door) and the Rocket Hideout B4F Rocket (ROCKET 18, his battle drops the LIFT KEY). Jessie & James, the Nugget Bridge Rocket, the Pokémon Tower 7F battles and all other scripted battles do not go through trainer headers, so they never offer one either, except Weebra: he has no trainer header, but his own text script makes the same offer after his after-battle text. NO behaves as the after-battle talk did before (he walks away if you stand below him on his original spot); YES starts his battle again, and after a win he says his end battle text and stays where he is (talk again and answer NO to make him move). Smith, Craig and Janine use trainer headers and offer it like any trainer; their parties are one level each, so all of their Pokémon are at the top level (77 at the default). 305 of the 328 trainer headers offer a rematch; every other map script with trainer headers only does the standard post-battle handling. Battles not started by YES are unchanged. No save layout change: the request is a new WRAM byte in the former padding after `wAutoBoxSwitchPending`, not saved, cleared by the prompt and when the battle's party is loaded (link battles included). | `home/trainers.asm` `TalkToTrainer` (beaten branch: after-battle text, `farcall TrainerRematchPrompt`, YES joins the first-fight path at `.rematch`; 12 bytes of ROM0); `engine/battle/trainer_rematch.asm` (new, bank $0E "Battle Engine 6" after `read_trainer_party.asm`: `TrainerRematchPrompt`, `TrainerRematchQuestionText`, `TrainerRematchIsExcluded` (reads only WRAM: the class and number of the talked-to object in `wMapSpriteExtraData`, and `wCurMap`), `TrainerRematchExcludedClasses`, `TrainerRematchExcludedTrainers` (map, class, number), `ReadTrainerRematchParty`, `TrainerRematchCopyParty`, `TrainerRematchEvolveParty`, `TrainerRematchFinalEvolution` (reads `EvosMovesPointerTable` with `GetFarByte`), `TrainerRematchEvolveEevee`, `TrainerRematchAddParty` (level/species pairs in a 12-byte buffer on the stack)); `engine/battle/read_trainer_party.asm` `ReadTrainer` (`.IterateTrainer` branches to `.rematchParty` when the flag is set, `.FinishUp` and `.linkBattle` clear it); `engine/battle/trainer_ai.asm` (include); `scripts/SeafoamIslandsB4F.asm` (`SeafoamIslandsWeebraText1.AlreadyFought` `farcall TrainerRematchPrompt`, `.rematch`; new script `WeebraPostRematchScript` = `SCRIPT_SEAFOAMISLANDSB4F_WEEBRA_POST_REMATCH`, appended after the existing script indexes); `ram/wram.asm` `wTrainerRematch` ($c6cd) |
| Bill's PC WITHDRAW no longer needs a free party slot to open the box. Choosing WITHDRAW opens the box list and the STATS page even with a full party; the "can't take any more" message (CantTakeMonText) now appears only when WITHDRAW is chosen on a full party, and the Pokémon is not taken. The empty-box check is unchanged. | `engine/pokemon/bills_pc.asm` `BillsPCWithdraw` (the `wPartyCount` check moved from before `DisplayMonListMenu` to after `DisplayDepositWithdrawMenu`, where it now runs only for WITHDRAW) |
| HP Up, Protein, Iron, Carbos, Calcium, Rare Candy and PP Up now cost ¥200 (selling pays ¥100). | `data/items/prices.asm` (`ItemPrices`) |
| Several vitamins, Rare Candies or PP Ups can be used on one Pokémon at once. START > ITEM > USE on HP Up, Protein, Iron, Carbos, Calcium, Rare Candy or PP Up first asks how many (1 up to the quantity in that bag slot, the TOSS quantity box; skipped when the slot holds 1), then opens the party menu. B in the quantity box goes back to the item list with nothing used. Only what is applied leaves the bag; if nothing can be applied, the old "no effect" (PP Up: "maxed out", then back to the move choice) message is shown and nothing is removed. Vitamins add 10 to the stat exp MSB while it is below 100, then recalculate once, with one sound and one message. Rare Candy goes level by level: each level shows "grew to level N", learns that level's move and tries to evolve, as when used one at a time (an evolved Pokémon continues as the new species; a cancelled evolution is offered again at the next level); the stats box appears only once, at the last level; it stops at level 100 or the hard mode cap. PP Up raises the chosen move up to 3 times in all, with one sound and one message. Pikachu's happiness changes once per item applied, as before. Rare Candy is now also refused at level 100 in hard mode (the cap check alone let a level 100 Pokémon gain a level). Other items and item use in battle are unchanged. No save layout change: three new WRAM bytes in the former padding after `wTrainerRematch`, not saved. | `engine/items/multi_use.asm` (new, bank 1 "Engine Spillover": `ChooseItemUseQuantity`, `ModifyPikachuHappinessForExtraVitamins`); `engine/menus/start_sub_menus.asm` `StartMenu_Item` (`.useItem_partyMenu` calls `ChooseItemUseQuantity`; `jr z, .tossItem` is now `jp`); `engine/items/item_effects.asm` (`.useVitamin`, `.useRareCandy`, `.usePPUp`, new `RemoveAppliedItems` beside `RemoveUsedItem`); `main.asm`; `ram/wram.asm` `wItemUseQuantity`, `wItemUseCount`, `wItemUsePartyMon` ($c6ce-$c6d0) |
| A new OPTION menu row, `REMATCH`, sets the level of rematch battles: 50 to 130 (percent; the font has no % sign) in steps of 10, shown with the resulting top level, e.g. `REMATCH: 100 L77`. LEFT lowers, RIGHT raises, both stop at the ends. The top level is 77 x percent / 100 rounded down: 50 = 38, 60 = 46, 70 = 53, 80 = 61, 90 = 69, 100 = 77, 110 = 84, 120 = 92, 130 = 100. 100 is the default and what existing saves have; NEW GAME resets it to 100, also if it was changed on the title screen's OPTION menu before. It applies to (a) "Battle again?" rematches (see the trainer rematches row) and (b) the postgame rematch parties of Brock, Misty, Lt. Surge, Erika, Koga, Blaine and Sabrina: their data is level 64-65, and now their strongest Pokémon are at the top level and the others keep their gaps, at most 3 below (so L76-77 at the default, higher than before). Gym leaders keep the species and special moves of their party; the level-up moves follow the new level. Prize money keeps the usual rule on the new level (gym leaders: ¥7623 at the default instead of ¥6435, ¥9900 at 130, ¥5000 at 50). Not affected: the Elite Four and Champion, every first-time battle (first gym leader battles and their badge-count parties included), Giovanni, the rival, Jessie & James, Prof. Oak, Nurse Joy, Officer Jenny, wild Pokémon and link battles. | `engine/menus/options.asm` `OptionsMenu_RematchLevel`, `RematchLevelStrings`, `OptionMenuJumpTable`, `OptionsControl` (the cursor no longer skips the row), `InitOptionsMenu`, `AllOptionsText`; `engine/battle/trainer_rematch.asm` `TrainerIsGymLeaderRematch`, `GymLeaderRematchParties` (class, trainer number), `GetRematchSetting`, `GetRematchTopLevel`, `RematchTopLevels`, `ReadTrainerRematchParty` (no evolution step for gym leaders), `TrainerRematchAddParty`; `engine/battle/read_trainer_party.asm` `ReadTrainer` (`.IterateTrainer`); `constants/misc_constants.asm` `REMATCH_*`; `ram/wram.asm` `wRematchLevel` ($d6ba, first byte of the old `ds 53` padding; signed steps of 10 from 100: 0 = 100, 1..3 = 110..130, $ff..$fb = 90..50, any other value counts as 100) |
| Saving inside Saffron Gym no longer corrupts two bytes of the saved warp list (the 29th and 30th warps). Cause: `SaveSAVtoSRAM2` wrote Pikachu's happiness and mood to the hardcoded save offset `sMainData + $179`, which was correct before the bag was enlarged. Now that `wPikachuHappiness` is at $d4bd and `wMainDataStart` at $d2f6, that offset is $1c7, so the old one overwrote the two warp-list bytes that Saffron Gym's 32 warps use. The offset is now written as `sMainData + (wPikachuHappiness - wMainDataStart)`. | `engine/menus/save.asm` `SaveSAVtoSRAM2` |
| Gym leader rematches play the gym leader battle theme and the gym leader victory music, as the first fights do, and give Pikachu the gym leader happiness boost. Cause: the rematch branches of the gym scripts never wrote the gym leader number. That byte is the same one as `wLoneAttackNo` (`ram/wram.asm`), so during a rematch the music checks, the victory music and the Pikachu boost in `init_battle` all saw 0. `ClearVariablesOnEnterMap` clears the byte on the map reload after the first battle, so a rematch always started with 0. Each rematch branch now writes its leader number (1 to 7), the same number as the first fight, on the accepted path only. | `scripts/PewterGym.asm` `PewterGymBrockText.BrockRematch`, `scripts/CeruleanGym.asm` `CeruleanGymMistyText.MistyRematch`, `scripts/VermilionGym.asm` `VermilionGymLTSurgeText.SurgeRematch`, `scripts/CeladonGym.asm` `CeladonGymErikaText.ErikaRematch`, `scripts/FuchsiaGym.asm` `FuchsiaGymKogaText.KogaRematch`, `scripts/SaffronGym.asm` `SaffronGymSabrinaText.SabrinaRematch`, `scripts/CinnabarGym.asm` `CinnabarGymStartRematchScript`; `audio/play_battle_music.asm` `PlayBattleMusic`; `engine/battle/core.asm` `TrainerBattleVictory`; `engine/battle/init_battle.asm` (Pikachu boost) |
