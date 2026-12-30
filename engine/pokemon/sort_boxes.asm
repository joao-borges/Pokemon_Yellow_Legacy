; local tweak: SORT BOXES entry of Bill's PC (replaces PRINT BOX).
; Sorts every Pokémon of boxes 1-11 by Pokédex number (same species: higher level
; first, then the previous order) and packs them from box 1 on. Box 12 is never touched.
;
; Save safety: box 12 is made the current box and the game is saved first, so the
; save in SRAM bank 1 stays valid during the whole sort. Boxes 1-11 are then changed
; in place in SRAM banks 2 and 3, one Pokémon at a time, and a Pokémon is always
; written to its new slot before its old slot is given up: a power-off in the middle
; leaves at worst one Pokémon shown twice (or one half-written copy of it), none lost.
; Only when all 220 slots of boxes 1-11 are full is there no free slot for the copy of
; the Pokémon that starts a cycle of moves: a power-off before that cycle ends loses it.

; box image layout, the same in wBoxDataStart and in every SRAM sBoxN
DEF SORTBOX_SPECIES EQU 1 ; species list after the count byte
DEF SORTBOX_MONS    EQU SORTBOX_SPECIES + MONS_PER_BOX + 1
DEF SORTBOX_OT      EQU SORTBOX_MONS + MONS_PER_BOX * BOXMON_STRUCT_LENGTH
DEF SORTBOX_NICKS   EQU SORTBOX_OT + MONS_PER_BOX * NAME_LENGTH
DEF SORTBOX_SIZE    EQU SORTBOX_NICKS + MONS_PER_BOX * NAME_LENGTH
	assert SORTBOX_MONS == wBoxMons - wBoxDataStart
	assert SORTBOX_OT == wBoxMonOT - wBoxDataStart
	assert SORTBOX_NICKS == wBoxMonNicks - wBoxDataStart
	assert SORTBOX_SIZE == wBoxDataEnd - wBoxDataStart
	assert sBox7 == sBox1 && BANK(sBox7) == BANK(sBox1) + 1
	assert sBank2AllBoxesChecksum == sBox1 + (NUM_BOXES / 2) * SORTBOX_SIZE
	assert sBank2IndividualBoxChecksums == sBank2AllBoxesChecksum + 1

; one Pokémon in a box: box_struct, OT name, nickname and species list byte
DEF SORTBOX_ENTRY   EQU BOXMON_STRUCT_LENGTH + 2 * NAME_LENGTH + 1
DEF SORTBOX_SLOTS   EQU (NUM_BOXES - 1) * MONS_PER_BOX ; boxes 1-11
DEF SORTBOX_INVALID EQU NUM_POKEMON + 1 ; key of an unknown species: sorted last
DEF SORTBOX_BUCKETS EQU SORTBOX_INVALID + 1 ; keys 0..SORTBOX_INVALID
DEF SORTBOX_MAX_LEVEL_KEY EQU $7f ; levels above it share the last level key
	assert SORTBOX_SLOTS < $100
	assert SORTBOX_MAX_LEVEL_KEY < SORTBOX_BUCKETS

; scratch in wBoxDataStart..wBoxDataEnd, free once box 12 is saved in sCurBoxData.
; One byte per packed position 0..N-1 (box = position / 20, slot = position % 20).
DEF SB_ORIG   EQU 0                        ; position before packing (tie-break)
DEF SB_LIST   EQU SB_ORIG                  ; list sorted by level, written over SB_ORIG
DEF SB_DEX    EQU SB_ORIG + SORTBOX_SLOTS  ; Pokédex number
DEF SB_LEVEL  EQU SB_DEX + SORTBOX_SLOTS   ; SORTBOX_MAX_LEVEL_KEY - level: higher level first
DEF SB_ORDER  EQU SB_LEVEL + SORTBOX_SLOTS ; positions in sorted order: where each slot's Pokémon is
DEF SB_COUNT  EQU SB_ORDER + SORTBOX_SLOTS ; SORTBOX_BUCKETS counters
DEF SB_BUF1   EQU SB_COUNT                 ; entry buffers, used when SB_COUNT is not
DEF SB_BUF2   EQU SB_BUF1 + SORTBOX_ENTRY
DEF SB_VARS   EQU SB_COUNT + SORTBOX_BUCKETS
	assert SB_BUF2 + SORTBOX_ENTRY <= SB_VARS
DEF SB_VAR_COUNTS EQU SB_VARS                       ; counts of boxes 1-11
DEF SB_VAR_TOTAL  EQU SB_VAR_COUNTS + NUM_BOXES - 1 ; N
DEF SB_VAR_HOLE   EQU SB_VAR_TOTAL + 1 ; box of the free slot after the packed ones, $ff = none
DEF SB_VAR_INDEX  EQU SB_VAR_HOLE + 1
DEF SB_VAR_OTHER  EQU SB_VAR_INDEX + 1
DEF SB_VAR_SLOT   EQU SB_VAR_OTHER + 1 ; slot of the selected entry
DEF SB_VAR_BASE   EQU SB_VAR_SLOT + 1  ; 2 bytes: SRAM address of its box
	assert SB_VAR_BASE + 2 <= SORTBOX_SIZE

BillsPCSortBoxes:
	call SortBoxes_CountMons
	and a
	jr nz, .haveMons
	ld hl, NothingToSortBoxesText
	call PrintText
	jp BillsPCMenu
.haveMons
	ld hl, SortBoxesConfirmText
	call PrintText
	call YesNoChoice
	ld a, [wCurrentMenuItem]
	and a
	jp nz, BillsPCMenu
	ld hl, SortingBoxesText
	call PrintText
	call SortBoxes
	ld a, SFX_SAVE
	call PlaySoundWaitForCurrent
	call WaitForSoundToFinish
	ld hl, BoxesSortedText
	call PrintText
	jp BillsPCMenu

SortBoxesConfirmText:
	text_far _SortBoxesConfirmText
	text_end

SortingBoxesText:
	text_far _SortingBoxesText
	text_end

BoxesSortedText:
	text_far _BoxesSortedText
	text_end

NothingToSortBoxesText:
	text_far _NothingToSortBoxesText
	text_end

; out: a = number of Pokémon in boxes 1-11
SortBoxes_CountMons:
	ld a, [wCurrentBoxNum]
	bit 7, a
	jr nz, .boxesValid
; the SRAM boxes hold garbage until the first box change: only the current box counts
	and $7f
	cp NUM_BOXES - 1
	ld a, 0
	ret nc
	ld a, [wBoxCount]
	ret
.boxesValid
	farcall GetMonCountsForAllBoxes
	ld hl, wBoxMonCounts
	ld b, NUM_BOXES - 1
	xor a
.loop
	add [hl]
	inc hl
	dec b
	jr nz, .loop
	ret

SortBoxes:
	ld a, [wCurrentBoxNum]
	bit 7, a
	jr nz, .boxesValid
	farcall EmptyAllSRAMBoxes
.boxesValid
; make box 12 the current box and save, so that boxes 1-11 are all in SRAM
	ld a, [wCurrentBoxNum]
	and $7f
	cp NUM_BOXES - 1
	jr z, .onBox12
	call SortBoxes_GetBoxLocation
	ld d, h
	ld e, l
	ld hl, wBoxDataStart
	call SortBoxes_CopyBox ; current box to its SRAM slot
	ld a, NUM_BOXES - 1
	call SortBoxes_GetBoxLocation
	ld de, wBoxDataStart
	call SortBoxes_CopyBox ; box 12 from its SRAM slot
.onBox12
	ld a, (NUM_BOXES - 1) | (1 << 7)
	ld [wCurrentBoxNum], a
	call SortBoxes_SaveGame
; the current box's own SRAM slot is kept empty, as ChangeBox does
	ld a, NUM_BOXES - 1
	call SortBoxes_EmptyBoxSlot
	call SortBoxes_ReadCounts
	call SortBoxes_Pack
	call SortBoxes_MakeKeys
	call SortBoxes_OrderByKeys
	call SortBoxes_Permute
; the first box with room becomes the current box (box 12 if 1-11 are full)
	ld a, [wBoxDataStart + SB_VAR_TOTAL]
	call SortBoxes_PosToBoxSlot
	push bc
	ld b, BANK(sCurBoxData)
	ld hl, sCurBoxData
	ld de, wBoxDataStart
	call SortBoxes_CopyBox ; box 12 back from the save
	pop bc
	ld a, b
	cp NUM_BOXES - 1
	jr z, .stayOnBox12
	push af
	ld a, NUM_BOXES - 1
	call SortBoxes_GetBoxLocation
	ld d, h
	ld e, l
	ld hl, wBoxDataStart
	call SortBoxes_CopyBox ; box 12 to its SRAM slot
	pop af
	push af
	call SortBoxes_GetBoxLocation
	ld de, wBoxDataStart
	call SortBoxes_CopyBox ; new current box from its SRAM slot
	pop af
	push af
	set 7, a
	ld [wCurrentBoxNum], a
	call SortBoxes_SaveGame
	pop af
	call SortBoxes_EmptyBoxSlot
	jr .checksums
.stayOnBox12
	call SortBoxes_SaveGame
.checksums
	ld a, BANK(sBox1)
	call SortBoxes_BankChecksums
	ld a, BANK(sBox7)
	jp SortBoxes_BankChecksums

; saves the game the way ChangeBox does: the PC runs as a text predef, so the map's
; own text pointer is put back in place while the main data is saved
SortBoxes_SaveGame:
	ld hl, wCurMapTextPtr
	ld de, wChangeBoxSavedMapTextPointer
	ld a, [hli]
	ld [de], a
	inc de
	ld a, [hl]
	ld [de], a
	call RestoreMapTextPointer
	farcall SaveSAVtoSRAM
	ld hl, wChangeBoxSavedMapTextPointer
	jp SetMapTextPointer

; in: a = box (0-11). out: b = SRAM bank, hl = SRAM address of the box. keeps c, de
SortBoxes_GetBoxLocation:
	ld b, BANK(sBox1)
	cp NUM_BOXES / 2
	jr c, .gotBank
	inc b ; BANK(sBox7)
	sub NUM_BOXES / 2
.gotBank
	push bc
	ld hl, sBox1 ; sBox7
	ld bc, SORTBOX_SIZE
	call AddNTimes
	pop bc
	ret

; copies a whole box from hl to de with SRAM bank b
SortBoxes_CopyBox:
	ld a, b
	call SwitchSRAMBankAndLatchClockData
	ld bc, SORTBOX_SIZE
	call CopyData
	jp PrepareRTCDataAndDisableSRAM

; in: a = box (0-11)
SortBoxes_EmptyBoxSlot:
	call SortBoxes_GetBoxLocation
	ld a, b
	call SwitchSRAMBankAndLatchClockData
	xor a
	ld [hli], a
	dec a
	ld [hl], a
	jp PrepareRTCDataAndDisableSRAM

SortBoxes_ReadCounts:
	ld de, wBoxDataStart + SB_VAR_COUNTS
	xor a
.loop
	push af
	call SortBoxes_GetBoxLocation
	ld a, b
	call SwitchSRAMBankAndLatchClockData
	ld a, [hl]
	cp MONS_PER_BOX + 1
	jr c, .gotCount
	ld a, MONS_PER_BOX ; never index past the box
.gotCount
	ld [de], a
	inc de
	pop af
	inc a
	cp NUM_BOXES - 1
	jr nz, .loop
	jp PrepareRTCDataAndDisableSRAM

; moves the last Pokémon of the last used box to the end of the first box with room
; until boxes 1-11 are packed. SB_ORIG keeps each Pokémon's position from before.
SortBoxes_Pack:
	ld hl, wBoxDataStart + SB_ORIG
	xor a
.initOrig
	ld [hli], a
	inc a
	cp SORTBOX_SLOTS
	jr nz, .initOrig
.loop
	call SortBoxes_FindFirstWithRoom
	ld d, a
	call SortBoxes_FindLastUsed
	cp $ff
	ret z
	cp d
	ret c
	ret z
	ld e, a
	push de ; d = box to fill, e = box to take from
	call SortBoxes_GetCountAddress
	ld c, [hl]
	dec c
	ld b, e
	call SortBoxes_BoxSlotToPos
	push af ; source position
	ld de, wBoxDataStart + SB_BUF1
	call SortBoxes_ReadEntry
	pop af
	ld c, a
	pop de
	push de
	ld b, 0
	ld hl, wBoxDataStart + SB_ORIG
	add hl, bc
	ld c, [hl] ; c = original position of the Pokémon moved
	ld a, d
	call SortBoxes_GetCountAddress
	ld a, [hl]
	ld hl, wBoxDataStart + SB_ORIG
	push bc
	ld c, a
	ld b, d
	call SortBoxes_BoxSlotToPos
	pop bc
	call SortBoxes_AddAToHL
	ld [hl], c
	pop de
	push de
	ld a, d
	ld hl, wBoxDataStart + SB_BUF1
	call SortBoxes_AppendEntry ; the Pokémon is in both boxes from here
	pop de
	ld a, e
	call SortBoxes_RemoveLast
	jr .loop

; out: a = first of boxes 1-11 with room, NUM_BOXES - 1 if none. keeps de
SortBoxes_FindFirstWithRoom:
	ld hl, wBoxDataStart + SB_VAR_COUNTS
	ld b, 0
.loop
	ld a, [hli]
	cp MONS_PER_BOX
	jr c, .found
	inc b
	ld a, b
	cp NUM_BOXES - 1
	jr nz, .loop
.found
	ld a, b
	ret

; out: a = last of boxes 1-11 holding a Pokémon, $ff if none. keeps de
SortBoxes_FindLastUsed:
	ld hl, wBoxDataStart + SB_VAR_COUNTS + NUM_BOXES - 1
	ld b, NUM_BOXES - 1
.loop
	dec hl
	dec b
	ld a, b
	cp $ff
	ret z
	ld a, [hl]
	and a
	jr z, .loop
	ld a, b
	ret

; fills SB_DEX and SB_LEVEL for the N packed Pokémon
SortBoxes_MakeKeys:
	ld hl, wBoxDataStart + SB_VAR_COUNTS
	ld b, NUM_BOXES - 1
	xor a
.sum
	add [hl]
	inc hl
	dec b
	jr nz, .sum
	ld [wBoxDataStart + SB_VAR_TOTAL], a
	xor a
.loop
	ld [wBoxDataStart + SB_VAR_INDEX], a
	call SortBoxes_SelectEntry
	call SortBoxes_SpeciesAddress
	ld b, [hl]
	push bc
	ld hl, SortBoxes_EntryParts ; box_struct first
	call SortBoxes_PartAddress
	pop bc
	ld de, MON_BOX_LEVEL
	add hl, de
	ld a, [hl]
	call PrepareRTCDataAndDisableSRAM
	cp SORTBOX_MAX_LEVEL_KEY + 1
	jr c, .levelKey
	ld a, SORTBOX_MAX_LEVEL_KEY
.levelKey
	xor SORTBOX_MAX_LEVEL_KEY ; = SORTBOX_MAX_LEVEL_KEY - level
	ld c, a
	ld a, [wBoxDataStart + SB_VAR_INDEX]
	ld e, a
	ld d, 0
	ld hl, wBoxDataStart + SB_LEVEL
	add hl, de
	ld [hl], c
	ld a, b
	call SortBoxes_DexKey
	ld hl, wBoxDataStart + SB_DEX
	add hl, de
	ld [hl], a
	ld a, [wBoxDataStart + SB_VAR_INDEX]
	inc a
	ld hl, wBoxDataStart + SB_VAR_TOTAL
	cp [hl]
	jr nz, .loop
	ret

; in: a = species. out: a = Pokédex number, SORTBOX_INVALID if unknown. keeps bc, de
SortBoxes_DexKey:
	and a
	jr z, .invalid
	cp NUM_POKEMON_INDEXES + 1
	jr nc, .invalid
	ld [wd11e], a
	push bc
	push de
	predef IndexToPokedex
	pop de
	pop bc
	ld a, [wd11e]
	and a
	jr z, .invalid
	cp NUM_POKEMON + 1
	ret c
.invalid
	ld a, SORTBOX_INVALID
	ret

; fills SB_ORDER with the positions in sorted order
SortBoxes_OrderByKeys:
; the positions in their order from before packing, so that ties keep it
	ld hl, wBoxDataStart + SB_ORDER
	ld bc, SORTBOX_SLOTS
	ld a, $ff
	call FillMemory
	ld de, wBoxDataStart + SB_ORIG
	ld c, 0
.byOrig
	ld a, [de]
	inc de
	ld hl, wBoxDataStart + SB_ORDER
	call SortBoxes_AddAToHL
	ld [hl], c
	inc c
	ld a, [wBoxDataStart + SB_VAR_TOTAL]
	cp c
	jr nz, .byOrig
	ld hl, wBoxDataStart + SB_ORDER
	ld d, h
	ld e, l
	ld b, SORTBOX_SLOTS
.squeeze
	ld a, [hli]
	cp $ff
	jr z, .nextSlot
	ld [de], a
	inc de
.nextSlot
	dec b
	jr nz, .squeeze
; stable counting sorts: by level (higher first), then by Pokédex number
	ld hl, wBoxDataStart + SB_LEVEL
	ld de, wBoxDataStart + SB_ORDER
	ld bc, wBoxDataStart + SB_LIST
	call SortBoxes_CountingSort
	ld hl, wBoxDataStart + SB_DEX
	ld de, wBoxDataStart + SB_LIST
	ld bc, wBoxDataStart + SB_ORDER
	; fallthrough

; stable counting sort of the N positions listed at de into the list at bc, by the
; key table at hl (one key below SORTBOX_BUCKETS per position)
SortBoxes_CountingSort:
	push bc
	push de
	push hl
	ld hl, wBoxDataStart + SB_COUNT
	ld bc, SORTBOX_BUCKETS
	xor a
	call FillMemory
	pop hl
	push hl
	ld a, [wBoxDataStart + SB_VAR_TOTAL]
	ld b, a
	ld de, wBoxDataStart + SB_COUNT
.count
	ld a, [hli]
	push hl
	ld h, d
	ld l, e
	call SortBoxes_AddAToHL
	inc [hl]
	pop hl
	dec b
	jr nz, .count
	ld hl, wBoxDataStart + SB_COUNT
	ld b, SORTBOX_BUCKETS
	ld c, 0
.starts
	ld a, [hl]
	ld [hl], c
	add c
	ld c, a
	inc hl
	dec b
	jr nz, .starts
	pop hl
	pop de
	pop bc
	ld a, [wBoxDataStart + SB_VAR_TOTAL]
	ld [wBoxDataStart + SB_VAR_INDEX], a
.place
	ld a, [de]
	inc de
	push de
	push hl
	ld e, a
	call SortBoxes_AddAToHL
	ld a, [hl]
	ld hl, wBoxDataStart + SB_COUNT
	call SortBoxes_AddAToHL
	ld a, [hl]
	inc [hl]
	ld h, b
	ld l, c
	call SortBoxes_AddAToHL
	ld [hl], e
	pop hl
	pop de
	ld a, [wBoxDataStart + SB_VAR_INDEX]
	dec a
	ld [wBoxDataStart + SB_VAR_INDEX], a
	jr nz, .place
	ret

; moves every Pokémon to its sorted position, one cycle of the permutation at a time:
; the cycle's first Pokémon waits in SB_BUF2 (and in the free slot after the packed
; ones, when there is one), then each slot of the cycle gets the Pokémon it needs
SortBoxes_Permute:
	ld a, [wBoxDataStart + SB_VAR_TOTAL]
	cp SORTBOX_SLOTS
	ld b, $ff
	jr z, .gotHole
	call SortBoxes_PosToBoxSlot
.gotHole
	ld a, b
	ld [wBoxDataStart + SB_VAR_HOLE], a
	xor a
.nextCycle
	ld [wBoxDataStart + SB_VAR_INDEX], a
	ld hl, wBoxDataStart + SB_ORDER
	call SortBoxes_AddAToHL
	ld a, [wBoxDataStart + SB_VAR_INDEX]
	cp [hl]
	jr z, .placed
	ld de, wBoxDataStart + SB_BUF2
	call SortBoxes_ReadEntry
	ld a, [wBoxDataStart + SB_VAR_HOLE]
	cp $ff
	jr z, .noBackup
	ld hl, wBoxDataStart + SB_BUF2
	call SortBoxes_AppendEntry ; shown twice from here
.noBackup
	ld a, [wBoxDataStart + SB_VAR_INDEX]
.pull ; a = slot to fill
	ld [wBoxDataStart + SB_VAR_OTHER], a
	ld hl, wBoxDataStart + SB_ORDER
	call SortBoxes_AddAToHL
	ld b, [hl]
	ld a, [wBoxDataStart + SB_VAR_OTHER]
	ld [hl], a ; done
	ld a, [wBoxDataStart + SB_VAR_INDEX]
	cp b
	jr z, .closeCycle
	ld a, b
	push af
	ld de, wBoxDataStart + SB_BUF1
	call SortBoxes_ReadEntry
	ld a, [wBoxDataStart + SB_VAR_OTHER]
	ld hl, wBoxDataStart + SB_BUF1
	call SortBoxes_WriteEntry ; the Pokémon is in both slots until its old one is filled
	pop af
	jr .pull
.closeCycle
	ld a, [wBoxDataStart + SB_VAR_OTHER]
	ld hl, wBoxDataStart + SB_BUF2
	call SortBoxes_WriteEntry
	ld a, [wBoxDataStart + SB_VAR_HOLE]
	cp $ff
	call nz, SortBoxes_RemoveLast
	ld a, [wBoxDataStart + SB_VAR_INDEX]
.placed
	inc a
	ld hl, wBoxDataStart + SB_VAR_TOTAL
	cp [hl]
	jr nz, .nextCycle
	ret

; in: a = box (0-10), hl = entry buffer. Adds the entry after the box's last Pokémon.
SortBoxes_AppendEntry:
	push hl
	push af
	call SortBoxes_GetCountAddress
	ld c, [hl]
	pop af
	ld b, a
	push bc
	call SortBoxes_BoxSlotToPos
	push af
	call SortBoxes_SelectEntry
	call SortBoxes_SpeciesAddress
	inc hl
	ld [hl], $ff ; the new end of the species list
	pop af
	pop bc
	pop hl
	push bc
	call SortBoxes_WriteEntry
	pop bc
	ld a, b
	inc c
	jr SortBoxes_SetCount

; in: a = box (0-10). Drops the box's last Pokémon.
SortBoxes_RemoveLast:
	push af
	call SortBoxes_GetCountAddress
	ld c, [hl]
	dec c
	pop af
	push af
	push bc
	call SortBoxes_SetCount
	pop bc
	pop af
	ld b, a
	call SortBoxes_BoxSlotToPos
	call SortBoxes_SelectEntry
	call SortBoxes_SpeciesAddress
	ld [hl], $ff
	jp PrepareRTCDataAndDisableSRAM

; in: a = box (0-10), c = its new count (SB_VAR_COUNTS and SRAM). keeps c
SortBoxes_SetCount:
	push af
	call SortBoxes_GetCountAddress
	ld [hl], c
	pop af
	call SortBoxes_GetBoxLocation
	ld a, b
	call SwitchSRAMBankAndLatchClockData
	ld [hl], c
	jp PrepareRTCDataAndDisableSRAM

; in: a = box (0-10). out: hl = its count in SB_VAR_COUNTS
SortBoxes_GetCountAddress:
	ld hl, wBoxDataStart + SB_VAR_COUNTS
	; fallthrough

SortBoxes_AddAToHL:
	add l
	ld l, a
	ret nc
	inc h
	ret

; in: a = position. out: b = box, c = slot. keeps de, hl
SortBoxes_PosToBoxSlot:
	ld b, 0
.loop
	cp MONS_PER_BOX
	jr c, .done
	sub MONS_PER_BOX
	inc b
	jr .loop
.done
	ld c, a
	ret

; in: b = box, c = slot. out: a = position. keeps de, hl
SortBoxes_BoxSlotToPos:
	ld a, c
	inc b
.loop
	dec b
	ret z
	add MONS_PER_BOX
	jr .loop

; in: a = position. Enables SRAM with the entry's bank and sets SB_VAR_SLOT/SB_VAR_BASE.
SortBoxes_SelectEntry:
	call SortBoxes_PosToBoxSlot
	ld a, c
	ld [wBoxDataStart + SB_VAR_SLOT], a
	ld a, b
	call SortBoxes_GetBoxLocation
	ld a, l
	ld [wBoxDataStart + SB_VAR_BASE], a
	ld a, h
	ld [wBoxDataStart + SB_VAR_BASE + 1], a
	ld a, b
	jp SwitchSRAMBankAndLatchClockData

; out: hl = species list byte of the selected entry
SortBoxes_SpeciesAddress:
	ld a, [wBoxDataStart + SB_VAR_BASE]
	ld l, a
	ld a, [wBoxDataStart + SB_VAR_BASE + 1]
	ld h, a
	ld a, [wBoxDataStart + SB_VAR_SLOT]
	add SORTBOX_SPECIES
	jr SortBoxes_AddAToHL

; in: hl = SortBoxes_EntryParts row. out: hl = that part of the selected entry,
; bc = its length
SortBoxes_PartAddress:
	ld a, [hli]
	push af
	ld c, [hl]
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [wBoxDataStart + SB_VAR_BASE]
	ld e, a
	ld a, [wBoxDataStart + SB_VAR_BASE + 1]
	ld d, a
	add hl, de
	ld b, 0
	ld a, [wBoxDataStart + SB_VAR_SLOT]
	call AddNTimes
	pop af
	ld c, a
	ld b, 0
	ret

; length, stride, offset in the box. The species list byte is written last.
SortBoxes_EntryParts:
	db BOXMON_STRUCT_LENGTH, BOXMON_STRUCT_LENGTH
	dw SORTBOX_MONS
	db NAME_LENGTH, NAME_LENGTH
	dw SORTBOX_OT
	db NAME_LENGTH, NAME_LENGTH
	dw SORTBOX_NICKS
	db 1, 1
	dw SORTBOX_SPECIES
	db 0 ; end

; in: a = position, de = SORTBOX_ENTRY-byte buffer
SortBoxes_ReadEntry:
	push de
	call SortBoxes_SelectEntry
	pop de
	ld hl, SortBoxes_EntryParts
.loop
	push hl
	push de
	call SortBoxes_PartAddress
	pop de
	call CopyData
	pop hl
	inc hl
	inc hl
	inc hl
	inc hl
	ld a, [hl]
	and a
	jr nz, .loop
	jp PrepareRTCDataAndDisableSRAM

; in: a = position, hl = SORTBOX_ENTRY-byte buffer
SortBoxes_WriteEntry:
	push hl
	call SortBoxes_SelectEntry
	pop de
	ld hl, SortBoxes_EntryParts
.loop
	push hl
	push de
	call SortBoxes_PartAddress
	pop de
	push de
	ld d, h
	ld e, l
	pop hl
	call CopyData
	ld d, h
	ld e, l
	pop hl
	inc hl
	inc hl
	inc hl
	inc hl
	ld a, [hl]
	and a
	jr nz, .loop
	jp PrepareRTCDataAndDisableSRAM

; in: a = SRAM bank of boxes 1-6 or 7-12. Recomputes its checksums the way
; CopyBoxToOrFromSRAM does (they are written by the game but never checked).
SortBoxes_BankChecksums:
	call SwitchSRAMBankAndLatchClockData
	ld hl, sBox1 ; sBox7
	ld de, sBank2IndividualBoxChecksums ; sBank3IndividualBoxChecksums
	ld a, NUM_BOXES / 2
.box
	push af
	push de
	ld bc, SORTBOX_SIZE
	ld d, 0
.byte
	ld a, [hli]
	add d
	ld d, a
	dec bc
	ld a, b
	or c
	jr nz, .byte
	ld a, d
	cpl
	pop de
	ld [de], a
	inc de
	pop af
	dec a
	jr nz, .box
; the sum of all six boxes is the sum of their own sums
	ld hl, sBank2IndividualBoxChecksums ; sBank3IndividualBoxChecksums
	ld b, NUM_BOXES / 2
	ld d, 0
.sum
	ld a, [hli]
	cpl
	add d
	ld d, a
	dec b
	jr nz, .sum
	ld a, d
	cpl
	ld [sBank2AllBoxesChecksum], a ; sBank3AllBoxesChecksum
	jp PrepareRTCDataAndDisableSRAM
