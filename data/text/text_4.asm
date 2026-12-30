_FileDataDestroyedText::
	text "The file data is"
	line "destroyed!"
	prompt

; _WouldYouLikeToSaveText::
; 	text "Would you like to"
; 	line "SAVE the game?"
; 	done

; _SavingText::
; 	text "Saving..."
; 	done

_GameSavedText::
	text "<PLAYER> saved"
	line "the game!"
	done

_OlderFileWillBeErasedText::
	text "The older file"
	line "will be erased to"
	cont "save. Okay?"
	done

_WhenYouChangeBoxText::
	text "When you change a"
	line "#MON BOX, data"
	cont "will be saved."

	para "Is that okay?"
	done

; local tweak: SORT BOXES in Bill's PC
_SortBoxesConfirmText::
	text "Sort BOX 1-11 by"
	line "#DEX number?"

	para "Data will be"
	line "saved. Is that OK?"
	done

_SortingBoxesText::
	text "Sorting BOXes…"
	done

_BoxesSortedText::
	text "BOX 1-11 are now"
	line "sorted!"
	prompt

_NothingToSortBoxesText::
	text "BOX 1-11 hold no"
	line "#MON to sort!"
	prompt

_AutoBoxSwitchedText:: ; local tweak: AUTO BOX SWITCH
	text "BOX @"
	text_decimal wStringBuffer, 1, 2
	text " is full."
	line "Switched to BOX @"
	text_decimal wStringBuffer + 1, 1, 2
	text_start
	cont "Game saved."
	done

_ChooseABoxText::
	text "Choose a"
	line "<PKMN> BOX.@"
	text_end

_EvolvedText::
	text_ram wStringBuffer
	text " evolved"
	done

_IntoText::
	text_start
	line "into @"
	text_ram wcd6d
	text "!"
	done

_StoppedEvolvingText::
	text "Huh? @"
	text_ram wStringBuffer
	text_start
	line "stopped evolving!"
	prompt