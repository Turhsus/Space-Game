# Endings

## Approach

The campaign converges on the **Capital** node, but resolves differently depending on the state of the campaign when the player reaches it. Endings are not selected by an explicit dialogue choice — they are **selected by campaign state**.

The mechanism: when the player triggers a Capital-approach mission, an `EndingResolver` evaluates the current `CampaignState` against a set of **ending predicates**. The highest-priority predicate that is satisfied selects the ending mission. This means the ending the player gets is a consequence of the campaign they actually played — which missions they took, which they skipped, which characters survived, which they recruited.

## Planned Ending Variants

Three endings are planned at design time. The framework is intentionally extensible so more can be added.

| Ending | Fictional shape | Example state predicates (illustrative — not final) |
|--------|-----------------|----------------------------------------------------|
| **Revolutionary war** | Full-scale assault on the Capital — open battle | Player controls most nodes; military-track characters survived; high "open conflict" missions completed |
| **Assassination** | Small strike team eliminates the head of state | Specific stealth missions completed; key infiltrator character recruited and alive |
| **Information-driven coup** | Crucial intel is revealed; the people overthrow the regime themselves | Specific Search-and-Destroy / Recruit missions exposed key information; specific recruits alive |

Each ending is implemented as its own **mission** at the Capital node — a real mission with its own terrain, enemies, and objective. The framework's only job is to pick which one to play.

## What the Framework Needs

- A way for `MissionData` to declare itself as a candidate ending (probably a boolean + a priority).
- An `EndingResolver` static utility that, given the current `CampaignState`, evaluates each candidate ending's predicate and returns the chosen mission.
- A predicate system flexible enough to ask: "Is character X alive?", "Was mission Y completed?", "Are nodes A, B, C controlled?", "Has the day counter passed N?". These all read from existing `CampaignState` fields — no new state should be required.

The predicate authoring style (data on the mission resource vs. small GDScript subclasses) can be decided when the resolver is built. Default to data-on-resource if expressible; subclass only for predicates that need real logic.

## Failed Endings

A failed ending mission still respects its declared stakes (see [missions.md](missions.md)). Endings will typically be HIGH stakes — losing them ends the run. Whether a defeated ending allows a different ending to be attempted afterward (with whatever roster remains) is a tuning question for when the system is in play.

## What's NOT Designed Yet

- The specific predicate set for each ending. The plan above is a sketch — concrete predicates should be written when authoring the actual ending missions.
- Epilogue content for each ending (post-victory dialogue, character fates).
- A "no good ending available" fallback if the player's state matches no predicate. The resolver should at minimum have a default-fallback ending so the campaign always resolves.

These are deferred until the campaign and mission systems are working and the actual ending content is being authored.
