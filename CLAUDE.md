# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Pokémon Yellow Legacy: a ROM hack of Pokémon Yellow (Game Boy Color) written in SM83 assembly, based on the [pret/pokeyellow](https://github.com/pret/pokeyellow) disassembly. The design goal (see `README.md`) is better balance and quality of life while keeping the Gen 1 feel. Core Gen 1 quirks (sleep, speed-based crit rate, trapping moves) are kept **on purpose**; don't "fix" them unless asked.

Much of the custom code was ported from other hacks (shinpokered, pureRGB, KEP, redstarbluestar). Comments such as `shinpokerednote:` and `PureRGBnote:` mark its origin. The pret wiki tutorials for pokeyellow and pokered usually apply here.

## Build

Use **RGBDS 0.6.1**. `rgbdscheck.asm` rejects versions below 0.6.0 but does not reject newer ones. To use a local copy instead of a global install, pass its directory with the trailing slash.

```bash
make                          # pokeyellow.gbc and pokeyellow_debug.gbc (also builds the C helpers in tools/)
make yellow                   # release ROM only
make yellow_debug             # debug ROM only (-D _DEBUG)
make yellow_vc                # Virtual Console patch, pokeyellow.patch (-D _YELLOW_VC)
make RGBDS=rgbds-0.6.1/       # build with a local RGBDS
make tidy                     # remove ROMs, objects, .sym/.map and tools, keep converted graphics
make clean                    # tidy + converted graphics and Pikachu cry .pcm files
tools/free_space.awk BANK=all pokeyellow.map   # free bytes per ROM bank (needs gawk; BANK= must come before the file)
```

There is no test suite or linter. Verification means that the ROM assembles and links, and then playing it in an emulator; `pokeyellow.sym` provides the debugger symbols.

`make compare` is **not** a useful check: `roms.sha1` still holds the hashes inherited from pokeyellow, so it does not match this hack's output.

A change inside `IF DEF(_DEBUG)` or `IF DEF(_YELLOW_VC)`, or near a `vc_hook`/`vc_patch`, needs the matching target built too. The VC patch is generated from those labels plus `vc/pokeyellow.patch.template`.

## Architecture

### Objects, sections and banks

Files are not compiled individually. Each top-level `.asm` (`home`, `main`, `maps`, `text`, `audio`, `ram`, and `gfx/{pics,pikachu,sprites,tilesets}`) is one object that `INCLUDE`s everything else into named `SECTION`s. `layout.link` assigns each section to a ROM bank. Consequently:

- A new file does nothing until it is `INCLUDE`d in the right section, and a new section must also be added to `layout.link`.
- Each bank holds 16 KB. An overflow appears as a link error; the usual fix is to move an include to a section in an emptier bank and make its callers far calls.
- Bank `$30` ("bank30") is filled entirely by garbage data (`garbage/bank30.bin`, release build only). Removing that `INCBIN` in `main.asm` would free the whole bank for new code.
- `includes.asm` (all macros and constants) is pre-included in every object with `-P`.
- Labels referenced from another object need `::`; a single `:` is local to the object.

`home/` is ROM0, always mapped and callable from anywhere, but its space is scarce. Everything else is ROMX and only callable directly from the same bank.

### Calling across banks

- `farcall`/`callfar` (and `farjp`/`jpfar`) go through `Bankswitch`. They overwrite `a`, `b` and `hl` on the way in, and `a` and `bc` on the way out. Pass inputs in `c`, `de` or WRAM; return results in flags, `de`, `hl` or WRAM.
- `predef Name` calls through the table in `data/predef_pointers.asm`. The callee must use `GetPredefRegisters` to recover the caller's `hl`, `de` and `bc`.
- `homecall` is for code in the home bank.

### Maps

One map is spread over several files with the same name (for example `PewterGym`):

| File | Contents |
|------|----------|
| `constants/map_constants.asm` | map ID and dimensions |
| `data/maps/headers/X.asm` | tileset and connections |
| `data/maps/objects/X.asm` | warps, signs, NPCs, item balls, trainers |
| `maps/X.blk` | block layout |
| `scripts/X.asm` | map script, text pointers, trainer headers |
| `text/X.asm` | dialogue strings (`_Label::`), reached with `text_far` |
| `data/wild/maps/X.asm` | wild encounters, where the map has any |

`maps.asm` includes the header, script, objects and blocks; `text.asm` includes the text. `data/maps/map_header_pointers.asm`, `map_header_banks.asm` and other tables are indexed by map ID, so their order must match the constants.

- `X_Script` runs while the map is active and dispatches through `X_ScriptPointers` using `wXCurScript`, which is saved in WRAM.
- `def_text_pointers` with `dw_const` defines both the table and the `TEXT_*` IDs. Entries for object events must come first, in object order, then signs, then script-only text. `def_warps_to` asserts the object/sign boundary.
- `X_2.asm` files hold script overflow placed in another bank and called with `farcall`.
- Story progress uses the `SetEvent`/`CheckEvent` macros with `constants/event_constants.asm`. NPC and item visibility uses `HideObject`/`ShowObject` with the `HS_*` constants and `data/maps/hide_show_data.asm`.

### Constant-indexed tables

Species, moves, items and trainer classes are `const` lists that index many parallel tables, guarded by `table_width`/`assert_table_length`. Adding or reordering an entry means updating every parallel table. Species have two orders: the internal index (`constants/pokemon_constants.asm`, used by names, evos/moves and cries) and the Pokédex number (`constants/pokedex_constants.asm`, used by base stats). `IndexToPokedex` converts between them.

### Trainer battles

- `data/trainers/parties.asm`: parties per class; an entry's position in the class is its trainer number, which `object_event` refers to. A first byte of `$FF` means per-Pokémon levels. Inserting an entry in the middle shifts all later trainer numbers.
- `data/trainers/special_moves.asm`: custom movesets keyed by class and trainer number, as `party slot, move slot, move`. They must be updated when a party's order changes.
- `data/trainers/move_choices.asm`: selects which `AIMoveChoiceModification1`–`4` routines in `engine/battle/trainer_ai.asm` each class uses.

### Features specific to this hack

- **Hard mode** (`wDifficulty`, 0 = normal, 1 = hard), chosen in the Oak intro. It forces Set mode, blocks items in trainer battles, keeps the 1/256 miss and non-crit chances, and adds level caps based on badge count. The caps are repeated in `engine/battle/experience.asm`, `engine/items/item_effects.asm` (Rare Candy), `scripts/Daycare.asm` and the obedience check in `engine/battle/core.asm`; **change all four together**.
- **Postgame** (`wGameStage`, set in `scripts/HallOfFame.asm`): lifts the level caps and switches gym leaders and the Elite Four to rematch parties and dialogue.
- **Player gender** (`wPlayerGender`) selects the player graphics.

### WRAM and save compatibility

`wMainDataStart`–`wMainDataEnd`, the sprite data, the party data and the current box in `ram/wram.asm` are copied directly into SRAM (`ram/sram.asm`). Inserting or resizing a variable there shifts every later one and breaks existing saves. Use the unused `ds` padding instead (for example the bytes after `wPlayerGender`) and reduce it by the same amount. Inserting event or map constants in the middle of their lists also changes the meaning of existing saves.

### Graphics and audio

Edit the source `.png` and `.wav` files; `.1bpp`, `.2bpp`, `.pic` and `.pcm` are generated and gitignored. Files that need extra `tools/gfx` flags have their own rules in the `Makefile`.

### Text

Strings use `constants/charmap.asm`. A dialogue line fits 18 characters. `text`/`line` fill the box, `cont` scrolls, `para` starts a new box, and `done`/`prompt` end it. Strings read by name or copy routines end in `@`.

`docs/bugs_and_glitches.md` lists known bugs of the original game and their suggested fixes.

`docs/MODS.md` documents every change from the original game (fork point: pokeyellow `abc34756`), with file and label for each, plus possible bugs. Update it when a change alters behaviour or data.
