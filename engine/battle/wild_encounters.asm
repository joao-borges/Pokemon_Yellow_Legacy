; try to initiate a wild pokemon encounter
; returns success in Z
TryDoWildEncounter:
; wild encounters turned OFF in the OPTION menu: no encounter, and the repel steps stay
	ld a, [wWildEncountersOff]
	cp 1
	jr z, .CantEncounter
	ld a, [wPartyCount]
	and a
	jp z, .CantEncounter
	ld a, [wNPCMovementScriptPointerTableNum]
	and a
	ret nz
	ld a, [wd736]
	and a
	ret nz
	callfar IsPlayerStandingOnDoorTileOrWarpTile
	jr nc, .notStandingOnDoorOrWarpTile
.CantEncounter
	ld a, $1
	and a
	ret
.notStandingOnDoorOrWarpTile
	callfar IsPlayerJustOutsideMap
	jr z, .CantEncounter
	ld a, [wRepelRemainingSteps]
	and a
	jr z, .next
	dec a
	jr z, .lastRepelStep
	ld [wRepelRemainingSteps], a
.next
; determine if wild pokemon can appear in the half-block we're standing in
; is the bottom left tile (8,9) of the half-block we're standing in a grass/water tile?
; note that by using the bottom left tile, this prevents the "left-shore" tiles from generating grass encounters
	hlcoord 8, 9
	ld c, [hl]
	ld a, [wGrassTile]
	cp c
	ld a, [wGrassRate]
	jr z, .CanEncounter
	ld a, $14 ; in all tilesets with a water tile, this is its id
	cp c
	ld a, [wWaterRate]
	jr z, .CanEncounter
; even if not in grass/water, standing anywhere we can encounter pokemon
; so long as the map is "indoor" and has wild pokemon defined.
; ...as long as it's not Viridian Forest or Safari Zone.
	ld a, [wCurMap]
	cp FIRST_INDOOR_MAP ; is this an indoor map?
	jr c, .CantEncounter2
	ld a, [wCurMapTileset]
	cp FOREST ; Viridian Forest/Safari Zone
	jr z, .CantEncounter2
	ld a, [wGrassRate]
.CanEncounter
; compare encounter chance with a random number to determine if there will be an encounter
	ld b, a
	ldh a, [hRandomAdd]
	cp b
	jr nc, .CantEncounter2
; determine which wild pokemon (grass or water) can appear in the half-block we're standing in
	ld de, wGrassMons
	lda_coord 8, 9
	cp $14 ; is the bottom left tile (8,9) of the half-block we're standing in a water tile?
	jr nz, .gotWildEncounterType ; else, it's treated as a grass tile by default
	ld de, wWaterMons
.gotWildEncounterType
; local tweak: every distinct species in the table is equally likely, see WildPickEqualMon
	call WildPickEqualMon
	ld [wCurEnemyLVL], a
	ld a, b
	ld [wcf91], a
	ld [wEnemyMonSpecies2], a
	ld a, [wRepelRemainingSteps]
	and a
	jr z, .willEncounter
	ld a, [wPartyMon1Level]
	ld b, a
	ld a, [wCurEnemyLVL]
	cp b
	jr c, .CantEncounter2 ; repel prevents encounters if the leading party mon's level is higher than the wild mon
	jr .willEncounter
.lastRepelStep
	ld [wRepelRemainingSteps], a
	ld a, TEXT_REPEL_WORE_OFF
	ldh [hSpriteIndexOrTextID], a
	call EnableAutoTextBoxDrawing
	call DisplayTextID
.CantEncounter2
	ld a, $1
	and a
	ret
.willEncounter
	xor a
	ret

; Every distinct species of a wild table gets the same chance (1/n), then the level
; is taken from a random slot of that species.
; input: de = wGrassMons or wWaterMons (10 slots of level, species)
; output: a = level, b = species
; clobbers c, de, hl. Only registers and the stack are used as scratch.
WildPickEqualMon:
; pass 1: n = number of distinct species (slots that are the first of their species)
	ld bc, 0 ; b = n, c = slot
.countDistinct
	call WildIsFirstOfSpecies
	jr nz, .notFirst
	inc b
.notFirst
	inc c
	ld a, c
	cp 10
	jr nz, .countDistinct
; pick k in [0, n) from the random byte the old slot pick used
	ldh a, [hRandomSub]
	call WildRandomIndex
; pass 2: find the k-th slot that is the first of its species
	ld b, a ; b = k
	ld c, 0
.findDistinct
	call WildIsFirstOfSpecies
	jr nz, .nextDistinct
	ld a, b
	and a
	jr z, .foundDistinct
	dec b
.nextDistinct
	inc c
	jr .findDistinct
.foundDistinct
	call WildSlotSpecies
	ld b, a ; b = species
; pass 3: m = number of slots holding that species
	push de
	ld h, d
	ld l, e
	inc hl
	ld e, 0
	ld c, 10
.countSame
	ld a, [hl]
	cp b
	jr nz, .notSame
	inc e
.notSame
	inc hl
	inc hl
	dec c
	jr nz, .countSame
	push bc ; keep the species in b
	ld b, e
	call Random
	call WildRandomIndex ; a = r in [0, m)
	pop bc
	ld c, a ; c = r
	pop de
; pass 4: the level of the r-th slot holding the species
	ld h, d
	ld l, e
	inc hl
.findSame
	ld a, [hl]
	cp b
	jr nz, .nextSame
	ld a, c
	and a
	jr z, .foundSame
	dec c
.nextSame
	inc hl
	inc hl
	jr .findSame
.foundSame
	dec hl
	ld a, [hl] ; level
	ret

; input: de = table, c = slot. output: a = species of that slot. clobbers hl
WildSlotSpecies:
	ld h, 0
	ld l, c
	add hl, hl
	add hl, de
	inc hl
	ld a, [hl]
	ret

; input: de = table, c = slot. output: z if no earlier slot holds the same species. keeps bc
WildIsFirstOfSpecies:
	push bc
	call WildSlotSpecies
	ld b, a
	ld h, d
	ld l, e
	inc hl
.compareEarlier
	ld a, c
	and a
	jr z, .first
	ld a, [hl]
	cp b
	jr z, .duplicate
	inc hl
	inc hl
	dec c
	jr .compareEarlier
.first
	xor a
	pop bc
	ret
.duplicate
	ld a, 1
	and a
	pop bc
	ret

; input: a = random byte, b = n (1 to 10). output: a = uniform value in [0, n). keeps bc, de
; A byte at or above 256 - (256 mod n) is thrown away and a new one is drawn with Random,
; so there is no modulo bias.
WildRandomIndex:
	push bc
	push de
	ld c, a
	xor a
	sub b ; 256 - n
.mod256
	sub b
	jr nc, .mod256
	add b ; a = 256 mod n
	ld d, a
.try
	ld a, c
	add d ; carry if the byte is in the thrown-away top range
	jr nc, .accept
	call Random
	ld c, a
	jr .try
.accept
	ld a, c
.reduce
	cp b
	jr c, .done
	sub b
	jr .reduce
.done
	pop de
	pop bc
	ret

INCLUDE "data/wild/probabilities.asm"
