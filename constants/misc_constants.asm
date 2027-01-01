; Boolean checks
DEF FALSE EQU 0
DEF TRUE  EQU 1

; flag operations
	const_def
	const FLAG_RESET ; 0
	const FLAG_SET   ; 1
	const FLAG_TEST  ; 2

; wOptions
DEF TEXT_DELAY_FAST   EQU %001 ; 1
DEF TEXT_DELAY_MEDIUM EQU %011 ; 3
DEF TEXT_DELAY_SLOW   EQU %101 ; 5

	const_def 6
	const BIT_BATTLE_SHIFT     ; 6
	const BIT_BATTLE_ANIMATION ; 7

; wWildEncountersOff (local tweak: any other value counts as ALL)
	const_def
	const WILD_ENCOUNTERS_ALL ; 0
	const WILD_ENCOUNTERS_OFF ; 1
	const WILD_ENCOUNTERS_NEW ; 2
DEF NUM_WILD_ENCOUNTERS_MODES EQU const_value

; local tweak: OPTION menu REMATCH, the level of rematch battles. A setting is 0 (50%) to 8 (130%);
; wRematchLevel holds setting - REMATCH_DEFAULT_SETTING, so 0 (existing saves) is 100%.
DEF REMATCH_TOP_LEVEL       EQU 77 ; level of the strongest Pokémon at 100%
DEF REMATCH_MAX_GAP         EQU 3  ; how far below the strongest a Pokémon can be
DEF REMATCH_MIN_PERCENT     EQU 50
DEF REMATCH_PERCENT_STEP    EQU 10
DEF NUM_REMATCH_SETTINGS    EQU 9
DEF REMATCH_DEFAULT_SETTING EQU 5  ; 100%

; wd732 flags
DEF BIT_DEBUG_MODE EQU 1
