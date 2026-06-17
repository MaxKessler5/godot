extends Node
## Global signal bus for the text game.

signal choice_made(choice_index: int)
signal node_displayed(node_id: String)
signal story_ended(ending_id: String)
signal game_saved
signal game_loaded
