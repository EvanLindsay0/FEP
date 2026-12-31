class_name BattleTuning
extends Resource
## Numbers that shape every battle. Change them in data/battle_tuning.tres.

@export_group("Combat")
## Attack twice when faster than the target by this much.
@export var speed_lead_for_second_attack := 5
@export var critical_multiplier := 3
@export var strike_back := true

@export_group("Types")
## Damage is multiplied by these. Which type beats which is set in data/types.
@export var strong_multiplier := 1.5
@export var weak_multiplier := 0.5
## For attacks of the user's own type.
@export var own_type_multiplier := 1.25

@export_group("Support moves")
## Share of Magic added to a heal's power.
@export var heal_magic_share := 0.5
## Share of full Hit Points a revived creature returns with.
@export var revive_health_share := 0.5
## Rounds a weakened stat stays down, counting the round it happened.
@export var weaken_rounds := 2

@export_group("Experience")
@export var experience_per_level := 100
@export var experience_for_damage := 10
## Replaces the damage amount when the target is knocked out.
@export var experience_for_knockout := 50
@export var experience_for_support := 10
## For each creature still standing when the map is won.
@export var experience_for_map := 40
