extends Unit
class_name Character

# A named roster member on the battle map.
# Unit handles grid placement, HP, and faction; Character adds the persistent
# identity (CharacterData) and the campaign-level Status used to track
# lifespan across battles.

enum Status { HEALTHY, WOUNDED, DEAD }

var character_data: CharacterData = null
var status: Status = Status.HEALTHY
