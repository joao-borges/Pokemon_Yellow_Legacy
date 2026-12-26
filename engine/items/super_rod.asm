ReadSuperRodData:
	ld a, [wCurMap]
	ld c, a
	ld hl, SuperRodFishingSlots
.loop
	ld a, [hli]
	cp $ff
	jr z, .notfound
	cp c
	jr z, .found
	ld de, $8
	add hl, de
	jr .loop
.found
	call GenerateRandomFishingEncounter
	ret
.notfound
	ld de, $0
	ret

; local tweak: every distinct species of the map's 4 slots is equally likely (1/n),
; then the level is taken from a random slot of that species.
; input: hl = first pair (species, level) of the map's 4 slots
; output: e = species, d = level (same as before). Clobbers a, bc, hl. Only registers and the stack are used.
GenerateRandomFishingEncounter:
	ld d, h
	ld e, l ; de = first pair
; pass 1: n = number of distinct species (slots that are the first of their species)
	ld bc, 0 ; b = n, c = slot
.countDistinct
	call SuperRodIsFirstOfSpecies
	jr nz, .notFirst
	inc b
.notFirst
	inc c
	ld a, c
	cp 4
	jr nz, .countDistinct
; pick k in [0, n)
	call Random
	call SuperRodRandomIndex
; pass 2: find the k-th slot that is the first of its species
	ld b, a ; b = k
	ld c, 0
.findDistinct
	call SuperRodIsFirstOfSpecies
	jr nz, .nextDistinct
	ld a, b
	and a
	jr z, .foundDistinct
	dec b
.nextDistinct
	inc c
	jr .findDistinct
.foundDistinct
	call SuperRodSlotSpecies
	ld b, a ; b = species
; pass 3: m = number of slots holding that species
	push de
	ld h, d
	ld l, e
	ld c, 4
	ld e, 0
.countSame
	ld a, [hli]
	cp b
	jr nz, .notSame
	inc e
.notSame
	inc hl
	dec c
	jr nz, .countSame
	push bc ; keep the species in b
	ld b, e
	call Random
	call SuperRodRandomIndex ; a = r in [0, m)
	pop bc
	ld c, a ; c = r
	pop de
; pass 4: the level of the r-th slot holding the species
	ld h, d
	ld l, e
.findSame
	ld a, [hli]
	cp b
	jr nz, .nextSame
	ld a, c
	and a
	jr z, .foundSame
	dec c
.nextSame
	inc hl
	jr .findSame
.foundSame
	ld d, [hl] ; level
	ld e, b ; species
	ret

; input: de = first pair, c = slot. output: a = species of that slot. clobbers hl
SuperRodSlotSpecies:
	ld h, 0
	ld l, c
	add hl, hl
	add hl, de
	ld a, [hl]
	ret

; input: de = first pair, c = slot. output: z if no earlier slot holds the same species. keeps bc
SuperRodIsFirstOfSpecies:
	push bc
	call SuperRodSlotSpecies
	ld b, a
	ld h, d
	ld l, e
.compareEarlier
	ld a, c
	and a
	jr z, .first
	ld a, [hli]
	inc hl
	cp b
	jr z, .duplicate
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

; input: a = random byte, b = n (1 to 4). output: a = uniform value in [0, n). keeps bc, de
; A byte at or above 256 - (256 mod n) is thrown away and a new one is drawn with Random,
; so there is no modulo bias.
SuperRodRandomIndex:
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

INCLUDE "data/wild/super_rod.asm"
