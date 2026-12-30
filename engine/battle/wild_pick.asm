DEF NUM_WILD_CERULEAN_POOL EQU NUM_POKEMON - 5
DEF WILD_SPECIES_SET_SIZE EQU 32 ; 256 bits, one per species byte
	ASSERT CERULEAN_CAVE_B1F == CERULEAN_CAVE_2F + 1
	ASSERT CERULEAN_CAVE_1F == CERULEAN_CAVE_2F + 2

; local tweak: which wild Pokémon appears (grass, cave and water).
; Moved here from wild_encounters.asm (bank 4 was nearly full).
; Every distinct species of a wild table gets the same chance (1/n), then the level
; is taken from a random slot of that species. With ENCOUNTERS : NEW the species
; the player already owns are removed from the table first.
; input: de = wGrassMons or wWaterMons (10 slots of level, species)
; output: d = level, e = species, carry clear; carry set if no species is left
; clobbers a, bc, hl. Works on a copy of the table on the stack; no WRAM is written.
; In Cerulean Cave the table's species are not used, see WildPickCerulean.
WildPickEqualMon:
	ld a, [wCurMap]
	sub CERULEAN_CAVE_2F
	cp CERULEAN_CAVE_1F - CERULEAN_CAVE_2F + 1
	jr nc, .table
; the cave's water tables have rate 0: only the grass (cave floor) table is replaced
	ld a, e
	cp LOW(wGrassMons)
	jr nz, .table
	ld a, d
	cp HIGH(wGrassMons)
	jp z, WildPickCerulean
.table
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
	call z, WildRemoveOwnedSlots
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

; input: a = random byte, b = n (1 to 255). output: a = uniform value in [0, n). keeps bc, de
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

; Zeroes every slot of the table copy whose species the player owns.
; input: de = table copy. keeps de
WildRemoveOwnedSlots:
	push de
	add sp, -WILD_SPECIES_SET_SIZE
	ld hl, sp + 0
	ld d, h
	ld e, l ; de = the set of owned species
	call WildClearSpeciesSet
	call WildMarkOwned
	ld hl, sp + WILD_SPECIES_SET_SIZE ; the pushed table pointer
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	ld b, 10
.slot
	ld a, [hl]
	call WildIsMarked
	jr z, .keep
	ld [hl], 0
.keep
	inc hl
	inc hl
	dec b
	jr nz, .slot
	add sp, WILD_SPECIES_SET_SIZE
	pop de
	ret

; Cerulean Cave: every species of WildCeruleanPool has the same chance, whatever the
; floor's table holds; with ENCOUNTERS : NEW only the ones the player does not own.
; The level is that of a random slot of the floor's grass table.
; output: d = level, e = species, carry clear; carry set if every species is owned
WildPickCerulean:
	add sp, -WILD_SPECIES_SET_SIZE
	ld hl, sp + 0
	ld d, h
	ld e, l ; de = the set of species to leave out
	call WildClearSpeciesSet
	ld a, [wWildEncountersOff]
	cp WILD_ENCOUNTERS_NEW
	call z, WildMarkOwned
; n = number of pool species left
	ld hl, WildCeruleanPool
	ld bc, NUM_WILD_CERULEAN_POOL ; b = n = 0, c = entries to check
.count
	ld a, [hli]
	call WildIsMarked
	jr nz, .owned
	inc b
.owned
	dec c
	jr nz, .count
	ld a, b
	and a
	jr z, .none
; pick k in [0, n)
	call Random
	call WildRandomIndex
	ld b, a ; b = k
	ld hl, WildCeruleanPool
.find
	ld a, [hl]
	call WildIsMarked
	jr nz, .next
	ld a, b
	and a
	jr z, .found
	dec b
.next
	inc hl
	jr .find
.found
	ld c, [hl] ; c = species
	call Random
	ld b, 10
	call WildRandomIndex ; a = slot, keeps c
	add a
	ld e, a
	ld d, 0
	ld hl, wGrassMons
	add hl, de
	ld d, [hl] ; level
	ld e, c ; species
	add sp, WILD_SPECIES_SET_SIZE
	and a ; add sp changes the flags, so set carry after it
	ret
.none
	add sp, WILD_SPECIES_SET_SIZE
	scf
	ret

; A species set is one bit per possible species byte, so any byte is a valid index.
; input: de = set. keeps de
WildClearSpeciesSet:
	ld h, d
	ld l, e
	ld b, WILD_SPECIES_SET_SIZE
	xor a
.loop
	ld [hli], a
	dec b
	jr nz, .loop
	ret

; input: a = species, de = set. output: hl = its byte in the set, a = its bit. keeps bc, de
WildSpeciesBit:
	push bc
	ld c, a
	and 7
	ld b, a
	ld a, c
	rrca
	rrca
	rrca
	and WILD_SPECIES_SET_SIZE - 1
	add e
	ld l, a
	adc d
	sub l
	ld h, a
	ld a, 1
	inc b
	jr .start
.shift
	add a
.start
	dec b
	jr nz, .shift
	pop bc
	ret

; input: a = species, de = set. output: nz if the species is in the set. keeps bc, de, hl
WildIsMarked:
	push hl
	call WildSpeciesBit
	and [hl]
	pop hl
	ret

; Adds to the set every species the player owns: in the party, in the Day-Care, in the
; current box (WRAM) or in any other box (SRAM).
; input: de = set. keeps de
WildMarkOwned:
	ld hl, wPartyCount
	ld c, PARTY_LENGTH
	call WildMarkList
	ld a, [wDayCareInUse]
	and a
	jr z, .noDayCare
	ld a, [wDayCareMonSpecies]
	call WildMarkSpecies
.noDayCare
	ld hl, wBoxCount
	ld c, MONS_PER_BOX
	call WildMarkList
; the SRAM boxes hold garbage until the player has changed box for the first time
	ld a, [wCurrentBoxNum]
	bit 7, a
	ret z
; the current box's own SRAM slot is empty, so no Pokémon is read twice
	ld a, BANK(sBox1)
	call WildMarkSRAMBank
	ld a, BANK(sBox7)
	call WildMarkSRAMBank
	jp PrepareRTCDataAndDisableSRAM

; input: a = SRAM bank of 6 boxes, de = set. leaves SRAM enabled. keeps de
WildMarkSRAMBank:
	call SwitchSRAMBankAndLatchClockData
	ld hl, sBox1 ; sBox7
	ld a, NUM_BOXES / 2
.box
	push af
	push hl
	ld c, MONS_PER_BOX
	call WildMarkList
	pop hl
	ld bc, wBoxDataEnd - wBoxDataStart
	add hl, bc
	pop af
	dec a
	jr nz, .box
	ret

; input: hl = a count byte followed by a $ff-terminated species list (party or box),
; c = the most entries it can hold, de = set. keeps de
WildMarkList:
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
	call WildMarkSpecies
	dec b
	jr nz, .loop
	ret

; input: a = species, de = set. keeps bc, de, hl
WildMarkSpecies:
	push hl
	call WildSpeciesBit
	or [hl]
	ld [hl], a
	pop hl
	ret

; Cerulean Cave's species: all of them but Articuno, Zapdos, Moltres, Mewtwo and Mew,
; in Pokédex order
WildCeruleanPool:
	table_width 1, WildCeruleanPool
	db BULBASAUR
	db IVYSAUR
	db VENUSAUR
	db CHARMANDER
	db CHARMELEON
	db CHARIZARD
	db SQUIRTLE
	db WARTORTLE
	db BLASTOISE
	db CATERPIE
	db METAPOD
	db BUTTERFREE
	db WEEDLE
	db KAKUNA
	db BEEDRILL
	db PIDGEY
	db PIDGEOTTO
	db PIDGEOT
	db RATTATA
	db RATICATE
	db SPEAROW
	db FEAROW
	db EKANS
	db ARBOK
	db PIKACHU
	db RAICHU
	db SANDSHREW
	db SANDSLASH
	db NIDORAN_F
	db NIDORINA
	db NIDOQUEEN
	db NIDORAN_M
	db NIDORINO
	db NIDOKING
	db CLEFAIRY
	db CLEFABLE
	db VULPIX
	db NINETALES
	db JIGGLYPUFF
	db WIGGLYTUFF
	db ZUBAT
	db GOLBAT
	db ODDISH
	db GLOOM
	db VILEPLUME
	db PARAS
	db PARASECT
	db VENONAT
	db VENOMOTH
	db DIGLETT
	db DUGTRIO
	db MEOWTH
	db PERSIAN
	db PSYDUCK
	db GOLDUCK
	db MANKEY
	db PRIMEAPE
	db GROWLITHE
	db ARCANINE
	db POLIWAG
	db POLIWHIRL
	db POLIWRATH
	db ABRA
	db KADABRA
	db ALAKAZAM
	db MACHOP
	db MACHOKE
	db MACHAMP
	db BELLSPROUT
	db WEEPINBELL
	db VICTREEBEL
	db TENTACOOL
	db TENTACRUEL
	db GEODUDE
	db GRAVELER
	db GOLEM
	db PONYTA
	db RAPIDASH
	db SLOWPOKE
	db SLOWBRO
	db MAGNEMITE
	db MAGNETON
	db FARFETCHD
	db DODUO
	db DODRIO
	db SEEL
	db DEWGONG
	db GRIMER
	db MUK
	db SHELLDER
	db CLOYSTER
	db GASTLY
	db HAUNTER
	db GENGAR
	db ONIX
	db DROWZEE
	db HYPNO
	db KRABBY
	db KINGLER
	db VOLTORB
	db ELECTRODE
	db EXEGGCUTE
	db EXEGGUTOR
	db CUBONE
	db MAROWAK
	db HITMONLEE
	db HITMONCHAN
	db LICKITUNG
	db KOFFING
	db WEEZING
	db RHYHORN
	db RHYDON
	db CHANSEY
	db TANGELA
	db KANGASKHAN
	db HORSEA
	db SEADRA
	db GOLDEEN
	db SEAKING
	db STARYU
	db STARMIE
	db MR_MIME
	db SCYTHER
	db JYNX
	db ELECTABUZZ
	db MAGMAR
	db PINSIR
	db TAUROS
	db MAGIKARP
	db GYARADOS
	db LAPRAS
	db DITTO
	db EEVEE
	db VAPOREON
	db JOLTEON
	db FLAREON
	db PORYGON
	db OMANYTE
	db OMASTAR
	db KABUTO
	db KABUTOPS
	db AERODACTYL
	db SNORLAX
	db DRATINI
	db DRAGONAIR
	db DRAGONITE
	assert_table_length NUM_WILD_CERULEAN_POOL
