; local tweak: trainer rematches and the level of rematch battles.
; Talking to a regular trainer who is already beaten shows the after-battle text and then asks
; "Battle again?" (TrainerRematchPrompt, far-called from TalkToTrainer in home/trainers.asm).
; YES sets wTrainerRematch and starts the battle as a first fight does. ReadTrainer then loads the
; party through ReadTrainerRematchParty: every Pokémon becomes its final evolution, and its level
; becomes T - (highest level of the party data - its own level), at least T - 3. T is the level set
; by the OPTION menu row REMATCH (77 at 100%, see GetRematchTopLevel).
; Special moves (data/trainers/special_moves.asm) are applied afterwards by ReadTrainer, as usual.
; The postgame rematch parties of seven gym leaders (GymLeaderRematchParties) get the same levels,
; but keep the species of the party data.

; Far-called from TalkToTrainer once a beaten trainer's after-battle text is printed
; (party not empty), and by Weebra's text script (scripts/SeafoamIslandsB4F.asm). Reads [wSpriteIndex].
; Returns carry if the player chose YES (wTrainerRematch set), no carry otherwise.
TrainerRematchPrompt::
	xor a
	ld [wTrainerRematch], a
	call TrainerRematchIsExcluded
	jr c, .noRematch
	call ManualTextScroll ; the after-battle text ends with "done": wait for A or B first
	ld hl, TrainerRematchQuestionText
	call PrintText
	call YesNoChoice
	ld a, [wCurrentMenuItem]
	and a
	jr nz, .noRematch ; NO or B
	inc a
	ld [wTrainerRematch], a
	scf
	ret
.noRematch
	and a
	ret

TrainerRematchQuestionText:
	text "Battle again?"
	done

; Returns carry if the trainer talked to never offers a rematch:
; a Pokémon in a trainer header (Mew, Mewtwo, the legendary birds, the Power Plant Voltorb and
; Electrode), a class in TrainerRematchExcludedClasses, or a trainer in TrainerRematchExcludedTrainers.
; Only WRAM is read (the trainer header itself is in the map script's bank, not in this one).
TrainerRematchIsExcluded:
	ld a, [wSpriteIndex]
	dec a
	add a
	ld e, a
	ld d, 0
	ld hl, wMapSpriteExtraData
	add hl, de
	ld a, [hli] ; trainer class + OPP_ID_OFFSET, or a species
	cp OPP_ID_OFFSET
	ret c
	sub OPP_ID_OFFSET
	ld b, a ; class
	ld c, [hl] ; trainer number
	ld hl, TrainerRematchExcludedClasses
.classLoop
	ld a, [hli]
	cp -1
	jr z, .checkTrainers
	cp b
	jr nz, .classLoop
	scf
	ret
.checkTrainers
	ld a, [wCurMap]
	ld d, a
	ld hl, TrainerRematchExcludedTrainers
.trainerLoop
	ld a, [hli]
	cp -1
	jr z, .notExcluded
	cp d
	jr nz, .skipClass
	ld a, [hli]
	cp b
	jr nz, .skipNumber
	ld a, [hli]
	cp c
	jr nz, .trainerLoop
	scf
	ret
.skipClass
	inc hl
.skipNumber
	inc hl
	jr .trainerLoop
.notExcluded
	and a
	ret

; Gym leaders, Giovanni, the Elite Four, the rival, Prof. Oak, Nurse Joy and Officer Jenny.
TrainerRematchExcludedClasses:
	db BROCK, MISTY, LT_SURGE, ERIKA, KOGA, BLAINE, SABRINA, GIOVANNI
	db LORELEI, BRUNO, AGATHA, LANCE
	db RIVAL1, RIVAL2, RIVAL3
	db PROF_OAK, JOY, JENNY
	db -1 ; end

; Regular trainers whose battle does more than the standard post-battle handling: map, class, number
; (as in the map's object_event; each is the only object with that class and number on its map).
TrainerRematchExcludedTrainers:
	db ROCKET_HIDEOUT_B1F, ROCKET, 12 ; end-battle text opens the door
	db ROCKET_HIDEOUT_B4F, ROCKET, 18 ; end-battle text drops the LIFT KEY
	db -1 ; end

; Returns carry if the party about to be loaded is a gym leader's rematch party. Keeps hl.
TrainerIsGymLeaderRematch:
	push hl
	ld a, [wTrainerClass]
	ld b, a
	ld a, [wTrainerNo]
	ld c, a
	ld hl, GymLeaderRematchParties
.loop
	ld a, [hli]
	cp -1
	jr z, .notFound
	cp b
	jr nz, .skipNumber
	ld a, [hli]
	cp c
	jr nz, .loop
	scf
	jr .done
.skipNumber
	inc hl
	jr .loop
.notFound
	and a
.done
	pop hl
	ret

; class, trainer number of the postgame rematch party (see scripts/*Gym.asm)
GymLeaderRematchParties:
	db BROCK, 2
	db MISTY, 2
	db LT_SURGE, 2
	db ERIKA, 4
	db KOGA, 3
	db BLAINE, 2
	db SABRINA, 3
	db -1 ; end

; Returns e = the REMATCH setting of the OPTION menu, 0 (50%) to NUM_REMATCH_SETTINGS - 1 (130%).
; Also far-called from OptionsMenu_RematchLevel.
GetRematchSetting::
	ld a, [wRematchLevel]
	add REMATCH_DEFAULT_SETTING
	cp NUM_REMATCH_SETTINGS
	jr c, .valid
	ld a, REMATCH_DEFAULT_SETTING ; any other value counts as 100%
.valid
	ld e, a
	ret

; Returns e = the level of the strongest Pokémon of a rematch party. Keeps bc and hl.
GetRematchTopLevel:
	push hl
	call GetRematchSetting
	ld d, 0
	ld hl, RematchTopLevels
	add hl, de
	ld e, [hl]
	pop hl
	ret

RematchTopLevels:
FOR setting, NUM_REMATCH_SETTINGS
	db REMATCH_TOP_LEVEL * (REMATCH_MIN_PERCENT + setting * REMATCH_PERCENT_STEP) / 100
ENDR

; Called by ReadTrainer instead of its own party loops when [wTrainerRematch] is set, and for a
; gym leader's rematch party ([wTrainerRematch] clear).
; hl = the trainer's party data (first byte: the level of every Pokémon, or $FF for one level each).
ReadTrainerRematchParty:
	add sp, -PARTY_LENGTH * 2 ; level and species of each Pokémon
	ld d, h
	ld e, l
	ld hl, sp+0
	call TrainerRematchCopyParty
	ld a, b
	and a
	jr z, .done
	ld a, [wTrainerRematch]
	and a
	jr z, .add ; gym leader: the listed species
	ld hl, sp+0
	call TrainerRematchEvolveParty
	ld hl, sp+0
	call TrainerRematchEvolveEevee
.add
	ld hl, sp+0
	call TrainerRematchAddParty
.done
	add sp, PARTY_LENGTH * 2
	ret

; de = party data, hl = buffer. Copies up to PARTY_LENGTH level/species pairs.
; Returns b = number of Pokémon.
TrainerRematchCopyParty:
	ld b, 0
	ld a, [de]
	inc de
	ld c, a ; $FF, or the level of every Pokémon
.loop
	ld a, c
	cp $ff
	jr nz, .haveLevel
	ld a, [de]
	inc de
	and a
	ret z
.haveLevel
	ld [hli], a
	ld a, [de]
	inc de
	and a
	ret z
	ld [hli], a
	inc b
	ld a, b
	cp PARTY_LENGTH
	jr c, .loop
	ret

; hl = buffer, b = number of Pokémon. Replaces each species with its final evolution (Eevee kept).
TrainerRematchEvolveParty:
	push bc
	ld c, b
.loop
	inc hl
	ld a, [hl]
	call TrainerRematchFinalEvolution
	ld [hli], a
	dec c
	jr nz, .loop
	pop bc
	ret

; a = species, returns a = its final evolution, following the first evolution of each stage
; (only Eevee has more than one, and it is returned unchanged). Keeps bc, de and hl.
TrainerRematchFinalEvolution:
	push hl
	push de
	push bc
.nextStage
	cp EEVEE
	jr z, .done
	ld c, a
	dec a
	ld l, a
	ld h, 0
	add hl, hl
	ld de, EvosMovesPointerTable
	add hl, de
	ld a, BANK(EvosMovesPointerTable)
	call GetFarByte
	ld e, a
	inc hl
	ld a, BANK(EvosMovesPointerTable)
	call GetFarByte
	ld h, a
	ld l, e ; hl = evolutions and learnset of the species
	ld a, BANK(EvosMovesPointerTable)
	call GetFarByte ; evolution method, 0 = none
	and a
	jr z, .final
	inc hl
	inc hl ; skip the method and the level (EVOLVE_LEVEL), item (EVOLVE_ITEM) or min level (EVOLVE_TRADE)
	cp EVOLVE_ITEM
	jr nz, .readSpecies
	inc hl ; EVOLVE_ITEM also has a min level
.readSpecies
	ld a, BANK(EvosMovesPointerTable)
	call GetFarByte
	jr .nextStage
.final
	ld a, c
.done
	pop bc
	pop de
	pop hl
	ret

; hl = buffer, b = number of Pokémon. Each Eevee becomes Vaporeon, Flareon or Jolteon, after the
; type found most often among the other Pokémon (Water, Fire, Electric, either type slot, each
; Pokémon counted once per type). A tie for the most, or none of the three, gives Jolteon.
TrainerRematchEvolveEevee:
	push bc
	push hl
	ld c, b
	ld de, 0 ; d = Water, e = Fire
	ld b, 0 ; b = Electric
.countLoop
	inc hl
	ld a, [hli]
	cp EEVEE
	jr z, .nextCount
	ld [wd0b5], a
	call GetMonHeader
	ld a, WATER
	call .hasType
	jr nz, .notWater
	inc d
.notWater
	ld a, FIRE
	call .hasType
	jr nz, .notFire
	inc e
.notFire
	ld a, ELECTRIC
	call .hasType
	jr nz, .nextCount
	inc b
.nextCount
	dec c
	jr nz, .countLoop
	ld a, d
	cp e
	jr c, .notVaporeon
	jr z, .notVaporeon
	cp b
	jr c, .notVaporeon
	jr z, .notVaporeon
	ld a, VAPOREON
	jr .replace
.notVaporeon
	ld a, e
	cp d
	jr c, .jolteon
	jr z, .jolteon
	cp b
	jr c, .jolteon
	jr z, .jolteon
	ld a, FLAREON
	jr .replace
.jolteon
	ld a, JOLTEON
.replace
	ld d, a
	pop hl
	pop bc
	push bc
	ld c, b
.replaceLoop
	inc hl
	ld a, [hl]
	cp EEVEE
	jr nz, .nextReplace
	ld [hl], d
.nextReplace
	inc hl
	dec c
	jr nz, .replaceLoop
	pop bc
	ret

; z if a is one of the two types in wMonHTypes
.hasType
	push hl
	ld hl, wMonHType1
	cp [hl]
	jr z, .foundType
	inc hl
	cp [hl]
.foundType
	pop hl
	ret

; hl = buffer, b = number of Pokémon. Adds each Pokémon to the enemy party at its rematch level,
; leaving [wCurEnemyLVL] at the last Pokémon's level for the prize money.
TrainerRematchAddParty:
	call GetRematchTopLevel ; e = level of the strongest
	push hl
	ld c, b
	ld d, 0 ; highest level
.highestLoop
	ld a, [hli]
	inc hl
	cp d
	jr c, .notHigher
	ld d, a
.notHigher
	dec c
	jr nz, .highestLoop
	pop hl
	ld c, b
.addLoop
	ld a, d
	sub [hl] ; levels below the highest
	inc hl
	cp REMATCH_MAX_GAP + 1
	jr c, .inRange
	ld a, REMATCH_MAX_GAP
.inRange
	cpl
	add e
	inc a ; e - a
	ld [wCurEnemyLVL], a
	ld a, [hli]
	ld [wcf91], a
	ld a, ENEMY_PARTY_DATA
	ld [wMonDataLocation], a
	call AddPartyMon ; keeps bc, de and hl
	dec c
	jr nz, .addLoop
	ret
