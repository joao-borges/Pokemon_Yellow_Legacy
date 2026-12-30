; local tweak: which wild Pokémon appears (grass, cave and water).
; Moved here from wild_encounters.asm (bank 4 was nearly full).
; Every distinct species of a wild table gets the same chance (1/n), then the level
; is taken from a random slot of that species. With ENCOUNTERS : NEW the species
; the player already owns are removed from the table first.
; input: de = wGrassMons or wWaterMons (10 slots of level, species)
; output: d = level, e = species, carry clear; carry set if no species is left
; clobbers a, bc, hl. Works on a copy of the table on the stack; no WRAM is written.
WildPickEqualMon:
	add sp, -20
	ld hl, sp + 0
	ld b, 20
.copy
	ld a, [de]
	ld [hli], a
	inc de
	dec b
	jr nz, .copy
	ld hl, sp + 0
	ld d, h
	ld e, l ; de = the copy
	ld a, [wWildEncountersOff]
	cp WILD_ENCOUNTERS_NEW
	call z, WildRemoveOwned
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
	ld a, b
	and a
	jr z, .none ; every species is owned (WildRandomIndex must never get n = 0)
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
	ld d, [hl] ; level
	ld e, b ; species
	add sp, 20
	and a ; add sp changes the flags, so set carry after it
	ret
.none
	add sp, 20
	scf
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

; input: de = table, c = slot. output: z if the slot holds a species (not 0, which marks
; a removed slot) and no earlier slot holds the same one. keeps bc
WildIsFirstOfSpecies:
	push bc
	call WildSlotSpecies
	and a
	jr z, .notCandidate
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
	jr z, .notCandidate
	inc hl
	inc hl
	dec c
	jr .compareEarlier
.first
	xor a
	pop bc
	ret
.notCandidate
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

; Zeroes every slot of the table copy whose species the player owns: in the party,
; in the Day-Care, in the current box (WRAM) or in any other box (SRAM).
; input: de = table copy. keeps de
WildRemoveOwned:
	ld hl, wPartyCount
	ld c, PARTY_LENGTH
	call WildRemoveList
	ld a, [wDayCareInUse]
	and a
	jr z, .noDayCare
	ld a, [wDayCareMonSpecies]
	call WildRemoveSpecies
.noDayCare
	ld hl, wBoxCount
	ld c, MONS_PER_BOX
	call WildRemoveList
; the SRAM boxes hold garbage until the player has changed box for the first time
	ld a, [wCurrentBoxNum]
	bit 7, a
	ret z
; the current box's own SRAM slot is empty, so no Pokémon is read twice
	ld a, BANK(sBox1)
	call WildRemoveSRAMBank
	ld a, BANK(sBox7)
	call WildRemoveSRAMBank
	jp PrepareRTCDataAndDisableSRAM

; input: a = SRAM bank of 6 boxes, de = table copy. leaves SRAM enabled. keeps de
WildRemoveSRAMBank:
	call SwitchSRAMBankAndLatchClockData
	ld hl, sBox1 ; sBox7
	ld a, NUM_BOXES / 2
.box
	push af
	push hl
	ld c, MONS_PER_BOX
	call WildRemoveList
	pop hl
	ld bc, wBoxDataEnd - wBoxDataStart
	add hl, bc
	pop af
	dec a
	jr nz, .box
	ret

; input: hl = a count byte followed by a $ff-terminated species list (party or box),
; c = the most entries it can hold, de = table copy. keeps de
WildRemoveList:
	ld a, [hli]
	cp c
	jr c, .gotCount
	ld a, c
.gotCount
	and a
	ret z
	ld b, a
.loop
	ld a, [hli]
	cp $ff
	ret z
	call WildRemoveSpecies
	dec b
	jr nz, .loop
	ret

; input: a = species, de = table copy. keeps bc, de, hl
WildRemoveSpecies:
	push hl
	push bc
	ld c, a
	ld h, d
	ld l, e
	inc hl
	ld b, 10
.slot
	ld a, [hl]
	cp c
	jr nz, .keep
	ld [hl], 0
.keep
	inc hl
	inc hl
	dec b
	jr nz, .slot
	pop bc
	pop hl
	ret
