# Space Tactics — Design Overview

## Pitch

A turn-based tactical game about a guerrilla rebellion fought across a continent. The player commands a small squad of named characters and gradually wrests control of locations from a ruling power, working toward a final confrontation at the enemy capital. The story that emerges — and the ending the player reaches — is shaped by which missions they choose to take, which they skip, and which they fail.

## Themes & Inspirations

- **Andor**: a slow, costly rebellion. Operations have stakes; people get hurt; small choices ripple.
- **One Piece**: a charismatic, scrappy crew growing through encounters; recruitment as a core loop.
- **Fire Emblem / XCOM** (mechanical lineage from the prototype): grid-based tactics, named units with persistent identity, consequences across battles.

The tonal target is "guerrilla cell working against a larger power" — not heroic war epic. Missions skew toward sabotage, recruitment, rescue, and information, with full-scale battles reserved for late-campaign or high-stakes moments.

## Setting

**TBD** — currently undecided between two directions:

- **Space fantasy** (current prototype theming)
- **Sword & sorcery fantasy**

The architecture, mission types, and campaign systems described in the other design docs are setting-agnostic. The choice can be deferred until we start authoring the first non-prototype content (art, faction names, character lore). When picked, this section should be updated and `characters_and_combat.md` revisited for any setting-specific stat or skill tweaks.

## Design Pillars

1. **Your campaign tells your story.** Branching is driven by which missions the player takes, skips, and fails — not by explicit dialogue choices. A "lost" node can unlock alternate paths or characters rather than just being a failure.
2. **Named characters matter.** The roster is small. Wounds and (conditional) permadeath give every deployment weight.
3. **Locations have arcs.** A node visited early might host a stealthy recruitment mission; the same location later might host a siege. Mission pools per node carry the location's story forward.
4. **Stakes are explicit and asymmetric.** High-stakes missions can end the run; low-stakes missions reshape the campaign without ending it.
5. **The capital is the destination, not the only path.** Multiple endings (open war, assassination, information-driven coup) all converge on the Capital node but resolve differently based on campaign state.

## Scope Target

Approximately **15 world nodes** in the final game, including the Rebellion HQ (starting node) and the Capital (final node). Each node hosts a small pool of missions that become available based on campaign progression.

## Related Docs

- [world_and_progression.md](world_and_progression.md) — world graph, nodes, edges, the campaign loop
- [characters_and_combat.md](characters_and_combat.md) — roster, wounds, recovery, travel, conditional permadeath
- [missions.md](missions.md) — mission types, pools per node, terrain reuse, stakes
- [endings.md](endings.md) — branching ending framework
- [../architecture/scaling_roadmap.md](../architecture/scaling_roadmap.md) — sequenced build order from prototype to full game
