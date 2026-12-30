; local tweak: AUTO BOX SWITCH. When the current box becomes full (a Pokémon caught or
; received into it, or a CONTINUE with a full current box), wAutoBoxSwitchPending is set.
; The overworld loop calls AutoBoxSwitch at the next moment the START menu could be
; opened; it makes the first box of 1-11 with room (never box 12) the current box and
; saves the game, since the new box's SRAM slot is emptied as ChangeBox does.
; Uses the SORT BOXES helpers of sort_boxes.asm (same section).

DEF AUTOBOXSWITCH_TEXT_ID EQU $20 ; above every sprite ID (up to 16) and below the TEXT_* IDs

; out: carry set if the box was switched and the message shown (the overworld loop then
; starts over), carry clear otherwise. wAutoBoxSwitchPending is kept while the player is
; not in control, and cleared once it has been dealt with.
AutoBoxSwitch::
	ld a, [wJoyIgnore]
	and a
	ret nz ; a script is holding the joypad
	ld a, [wd730]
	and (1 << 0) | (1 << 5) | (1 << 7) ; NPC moved by script, joypad ignored, joypad simulated
	ret nz
	ld a, [wd736]
	and (1 << 0) | (1 << 1) | (1 << 6) | (1 << 7) ; door steps, ledge jump, spin tiles
	ret nz
	ld a, [wNPCMovementScriptPointerTableNum]
	and a
	ret nz ; the game moves the player
	ld a, [wFlags_0xcd60]
	bit 0, a
	ret nz ; engaged by a trainer
	ld a, [wd72e]
	bit 6, a
	ret nz ; link feature in use
	xor a
	ld [wAutoBoxSwitchPending], a
	ld a, [wBoxCount]
	cp MONS_PER_BOX
	ccf
	ret nc ; no longer full
	call AutoBoxSwitch_FindTarget
	ret nc ; boxes 1-11 are all full: stay
	push af
	ld a, [wCurrentBoxNum]
	bit 7, a
	jr nz, .boxesValid
; the SRAM boxes hold garbage until the first box change, as in ChangeBox
	farcall EmptyAllSRAMBoxes
.boxesValid
	ld a, [wCurrentBoxNum]
	and $7f
	inc a
	ld [wStringBuffer], a ; full box, 1-12, for the message
	dec a
	call SortBoxes_GetBoxLocation
	ld d, h
	ld e, l
	ld hl, wBoxDataStart
	call SortBoxes_CopyBox ; current box to its SRAM slot
	pop af
	push af
	call SortBoxes_GetBoxLocation
	ld de, wBoxDataStart
	call SortBoxes_CopyBox ; new box from its SRAM slot
	pop af
	push af
	set 7, a
	ld [wCurrentBoxNum], a
; wCurMapTextPtr is the map's own here, so the plain save is right (not SortBoxes_SaveGame)
	farcall SaveSAVtoSRAM
; only now give up the new box's SRAM slot (it is in sCurBoxData), as ChangeBox does
	pop af
	push af
	call SortBoxes_EmptyBoxSlot
	ld a, BANK(sBox1)
	call SortBoxes_BankChecksums
	ld a, BANK(sBox7)
	call SortBoxes_BankChecksums
	pop af
	inc a
	ld [wStringBuffer + 1], a ; new box, 1-11, for the message
	ld a, SFX_SAVE
	call PlaySoundWaitForCurrent
; show the message the way text predefs are shown: this bank's own text pointer table
	ld hl, AutoBoxSwitchTextPointer - 2 * (AUTOBOXSWITCH_TEXT_ID - 1)
	call SetMapTextPointer
	ld hl, wTextPredefFlag
	set 0, [hl]
	call EnableAutoTextBoxDrawing
	ld a, AUTOBOXSWITCH_TEXT_ID
	ldh [hSpriteIndexOrTextID], a
	call DisplayTextID
	call RestoreMapTextPointer
	scf
	ret

AutoBoxSwitchTextPointer:
	dw AutoBoxSwitchedText

AutoBoxSwitchedText:
	text_far _AutoBoxSwitchedText
	text_end

; out: carry set and a = first box of 1-11 (0-10) other than the current one with room,
; carry clear if there is none. Before the first box change (bit 7 of wCurrentBoxNum
; clear) the SRAM boxes are garbage that the switch empties: the first other box.
; Reads the counts straight from SRAM (wBoxMonCounts shares its bytes with the battle
; HUD, and this also runs right after a catch). Keeps de.
AutoBoxSwitch_FindTarget::
	ld a, [wCurrentBoxNum]
	bit 7, a
	jr nz, .boxesValid
	and $7f
	jr nz, .firstBox
	ld a, 1 ; box 2
	scf
	ret
.firstBox
	xor a ; box 1
	scf
	ret
.boxesValid
	and $7f
	ld c, a
	xor a
.loop
	cp c
	jr z, .next
	push af
	call SortBoxes_GetBoxLocation
	ld a, b
	call SwitchSRAMBankAndLatchClockData
	ld a, [hl] ; count
	call PrepareRTCDataAndDisableSRAM
	cp MONS_PER_BOX
	jr c, .found
	pop af
.next
	inc a
	cp NUM_BOXES - 1 ; never box 12
	jr c, .loop
	ret ; nc
.found
	pop af
	scf
	ret
