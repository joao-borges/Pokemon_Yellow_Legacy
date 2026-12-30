; local tweak: the bag and the PC item storage are always kept in this order:
; normal items (key items included) A-Z by displayed name, then TM01-TM50, then HM01-HM05

DEF NUM_ITEM_SORT_RANKS = 0

MACRO rank_item
	DEF ITEMSORTRANK_{d:\1} EQU NUM_ITEM_SORT_RANKS
	DEF NUM_ITEM_SORT_RANKS += 1
ENDM

; every item ID from 1 to NUM_ITEMS, in the alphabetical order of its name
; in data/items/names.asm (é sorts as e)
	rank_item ANTIDOTE
	rank_item AWAKENING
	rank_item BICYCLE
	rank_item BIKE_VOUCHER
	rank_item BOULDERBADGE
	rank_item BURN_HEAL
	rank_item CALCIUM
	rank_item CARBOS
	rank_item CARD_KEY
	rank_item CASCADEBADGE
	rank_item COIN
	rank_item COIN_CASE
	rank_item DIRE_HIT
	rank_item DOME_FOSSIL
	rank_item EARTHBADGE
	rank_item ELIXER
	rank_item ESCAPE_ROPE
	rank_item ETHER
	rank_item EXP_ALL
	rank_item FIRE_STONE
	rank_item FRESH_WATER
	rank_item FULL_HEAL
	rank_item FULL_RESTORE
	rank_item GOLD_TEETH
	rank_item GOOD_ROD
	rank_item GREAT_BALL
	rank_item GUARD_SPEC
	rank_item HELIX_FOSSIL
	rank_item HP_UP
	rank_item HYPER_POTION
	rank_item ICE_HEAL
	rank_item IRON
	rank_item ITEMFINDER
	rank_item LEAF_STONE
	rank_item LEMONADE
	rank_item LIFT_KEY
	rank_item MARSHBADGE
	rank_item MASTER_BALL
	rank_item MAX_ELIXER
	rank_item MAX_ETHER
	rank_item MAX_POTION
	rank_item MAX_REPEL
	rank_item MAX_REVIVE
	rank_item MOON_STONE
	rank_item NUGGET
	rank_item OAKS_PARCEL
	rank_item OLD_AMBER
	rank_item OLD_ROD
	rank_item PARLYZ_HEAL
	rank_item POKE_BALL
	rank_item POKE_DOLL
	rank_item POKE_FLUTE
	rank_item POKEDEX
	rank_item POTION
	rank_item ITEM_32 ; named "PP UP"
	rank_item PP_UP
	rank_item PROTEIN
	rank_item RAINBOWBADGE
	rank_item RARE_CANDY
	rank_item REPEL
	rank_item REVIVE
	rank_item S_S_TICKET
	rank_item SAFARI_BALL
	rank_item SECRET_KEY
	rank_item SILPH_SCOPE
	rank_item SODA_POP
	rank_item SOULBADGE
	rank_item SUPER_POTION
	rank_item SUPER_REPEL
	rank_item SUPER_ROD
	rank_item THUNDERBADGE
	rank_item THUNDER_STONE
	rank_item TOWN_MAP
	rank_item ULTRA_BALL
	rank_item VOLCANOBADGE
	rank_item WATER_STONE
	rank_item X_ACCURACY
	rank_item X_ATTACK
	rank_item X_DEFEND
	rank_item X_SPECIAL
	rank_item X_SPEED
; no name ("?????")
	rank_item SURFBOARD
	rank_item ITEM_2C

	ASSERT NUM_ITEM_SORT_RANKS == NUM_ITEMS, "rank_item list must name every item once"

; ranks of the machines, above every normal item
DEF ITEMSORTRANK_TMS EQU $80
DEF ITEMSORTRANK_HMS EQU $c0
	ASSERT NUM_ITEMS < ITEMSORTRANK_TMS

ItemSortRanks:
; indexed by item ID - 1
	FOR item_id, 1, NUM_ITEMS + 1
		db ITEMSORTRANK_{d:item_id}
	ENDR

SortAllInventories::
; sort the bag and the PC item storage
	ld hl, wNumBagItems
	call SortInventory
	ld hl, wNumBoxItems
	; fallthrough

SortInventory:
; stable insertion sort of an inventory, in place
; input: hl = inventory (count byte, then ID/quantity pairs, $ff terminated)
; uses registers and the stack only; clobbers a, bc, de, hl
	ld a, [hli]
	cp 2
	ret c ; fewer than 2 entries
	dec a
	ld e, a ; e = entries still to insert
	ld d, 1 ; d = number of sorted entries
	inc hl
	inc hl ; hl = second entry
.insertLoop
	push de
	push hl
	ld a, [hli]
	ld b, a ; b = ID of the entry being inserted
	ld c, [hl] ; c = its quantity
	dec hl
	call GetItemSortRank
	ld e, a ; e = its rank
.shiftLoop ; hl = free slot, d = number of sorted entries before it
	dec hl
	dec hl ; hl = previous entry
	ld a, [hl]
	call GetItemSortRank
	cp e
	jr c, .found ; previous entry goes first
	jr z, .found ; equal ranks keep their order
; move the previous entry up into the free slot
	ld a, [hli]
	inc hl
	ld [hld], a
	ld a, [hli]
	inc hl
	ld [hld], a
	dec hl
	dec hl ; hl = new free slot
	dec d
	jr nz, .shiftLoop
	jr .insert
.found
	inc hl
	inc hl ; hl = free slot
.insert
	ld a, b
	ld [hli], a
	ld [hl], c
	pop hl
	inc hl
	inc hl
	pop de
	inc d
	dec e
	jr nz, .insertLoop
	ret

GetItemSortRank:
; input: a = item ID
; output: a = sort rank; preserves bc, de, hl
	cp HM01
	jr c, .notMachine
	cp TM01
	jr c, .hm
	sub TM01 - ITEMSORTRANK_TMS
	ret
.hm
	sub HM01 - ITEMSORTRANK_HMS
	ret
.notMachine
	dec a ; the table is indexed by ID - 1
	cp NUM_ITEMS
	jr nc, .unknown
	push hl
	push bc
	ld c, a
	ld b, 0
	ld hl, ItemSortRanks
	add hl, bc
	ld a, [hl]
	pop bc
	pop hl
	ret
.unknown
	ld a, NUM_ITEMS ; after the normal items, before the TMs
	ret
