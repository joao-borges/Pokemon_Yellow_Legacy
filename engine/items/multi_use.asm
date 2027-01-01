; local tweak: use several vitamins, Rare Candy or PP Up on one Pokémon at once.
; The count asked for is in wItemUseQuantity; the item code counts what it
; applies in wItemUseCount and removes only that many from the bag.

; START menu > ITEM > USE: ask how many before the party menu opens.
; INPUT: [wcf91] = item, [wMaxItemQuantity] = quantity in the chosen bag slot
; OUTPUT: carry set if the player backed out with B
ChooseItemUseQuantity::
	ld a, [wcf91]
	cp PP_UP
	jr z, .multiUseItem
	sub HP_UP
	cp RARE_CANDY - HP_UP + 1 ; HP_UP to RARE_CANDY are consecutive
	jr nc, .done
.multiUseItem
	xor a
	ld [wItemUseCount], a
	inc a
	ld [wItemUseQuantity], a
	ld a, [wMaxItemQuantity]
	dec a
	jr z, .done ; only one owned, nothing to ask
	call DisplayChooseQuantityMenu
	inc a
	jr z, .cancelled
	ld a, [wItemQuantity]
	ld [wItemUseQuantity], a
.done
	and a
	ret
.cancelled
	scf
	ret

; Each vitamin raises Pikachu's happiness, as when used one at a time.
; ItemUseMedicine already did it for the first one; this does the rest.
ModifyPikachuHappinessForExtraVitamins::
	ld a, [wWhichPokemon]
	push af
	ld a, [wItemUsePartyMon]
	ld [wWhichPokemon], a
	ld a, [wItemUseCount]
.loop
	dec a
	jr z, .done
	push af
	callabd_ModifyPikachuHappiness PIKAHAPPY_USEDITEM
	pop af
	jr .loop
.done
	pop af
	ld [wWhichPokemon], a
	ret
