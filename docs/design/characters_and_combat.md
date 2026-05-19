# Characters & Combat

## The Roster

The player commands a small, growing roster of **named characters**. Each character has a persistent identity (`CharacterData`) and persistent runtime state that lives across battles (status, location, recovery). Characters join through Recruit missions (see [missions.md](missions.md)) and are kept on the world map between deployments.

## Wound & Death States

> **Note:** This supersedes the earlier "no permadeath" design. Conditional permadeath is now the model.

A character is always in one of three states:

| State | Meaning | Effect on deployment |
|-------|---------|---------------------|
| **Healthy** | Full availability | Can be deployed normally |
| **Wounded** | Recently downed in battle | Can still be deployed, but at risk — going down again while Wounded = permanent death |
| **Dead** | Permanently lost | Removed from the roster; cannot be deployed |

### State transitions

- Healthy → Wounded: character is downed (HP reaches 0) during a battle. They retreat from that battle. After the battle, they enter Wounded with a recovery clock.
- Wounded → Healthy: recovery clock reaches zero. Clock decrements as in-game days pass on the campaign clock.
- Wounded → Dead: character is downed again while still in the Wounded state. Removed from the roster permanently.
- Healthy → Dead: not possible in a single fall. Death always requires a prior wound.

### Recovery time

Recovery is measured in **in-game days** (the same clock used for squad travel — see [world_and_progression.md](world_and_progression.md)). The specific duration is a tunable per character/severity and is not fixed at design time; the system just needs to support per-character recovery counters that tick on day advance.

### Design intent

The Wounded state creates an explicit, named tension: deploy a wounded character (faster turnaround, weaker squad, risk of permadeath) or bench them (full safety, weaker squad short-term). This avoids both the "free retries" feel of no-consequence death and the "save-scum or restart" feel of pure permadeath.

The **main character** still triggers mission failure on being downed in a single battle (existing prototype behavior). On the campaign layer, the main character follows the same wound rules as everyone else — but losing them permanently is a special-cased game over (since most endings assume their presence). This special case is implemented as a campaign-state check, not as an exception in the wound system itself.

## Travel

Characters travel as a **squad** between nodes along edges. Travel consumes days equal to the edge cost from the squad's current location to the destination. While traveling, characters are unavailable for other deployments.

Fast-travel points (unlocked by specific missions — see [world_and_progression.md](world_and_progression.md)) reduce travel cost between specific node pairs.

## Combat Rules (inherited from prototype)

The single-battle combat layer is already implemented and is not changed by the campaign work. Combat conventions live in [../../CLAUDE.md](../../CLAUDE.md) (`GridSystem`, `CombatCalculator`, `TurnController`, etc.) and are kept as-is. New mission types may introduce new battle-end conditions through the existing `Objective` subclass mechanism (see [missions.md](missions.md)).

## Open Questions (deferred)

- Whether characters level up / gain skills between battles. Currently no — base stats from `UnitStats` are used directly.
- Whether wounds carry stat penalties beyond the death-risk flag (e.g. reduced HP cap while Wounded).
- Equipment / loadout system.

These are intentionally not designed yet. Decide after the wound/recovery loop has been played and the right level of consequence becomes clearer.
