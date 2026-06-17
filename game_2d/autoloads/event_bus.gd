extends Node
## Global signal bus. Emit upward from children; connect here from any node.
## Never holds state — just routes signals.

signal player_died
signal score_changed(new_score: int)
signal level_completed(level_id: String)
signal scene_transition_requested(scene_path: String)
