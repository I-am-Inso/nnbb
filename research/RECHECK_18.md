# RECHECK_18 — Atlas Tower Blacksmith contracts and item-risk rules

Дата: 2026-12-27  
Область: AtlasBlacksmith, AtlasBlacksmithPanel, AtlasTowerRun, AtlasTowerFlow, atlas_towers.blacksmith content section.  
Статус: PARTIAL — all six contract transformations and main guards traced; full server settlement and every contract edge case still require review.

## 1. Blacksmith is a full item-crafting activity inside Atlas Tower

The runtime content snapshot defines:
- spawn chance per layer: 0.12;
- guaranteed layer in each segment: 7;
- maximum 2 visits per segment;
- one contract per visit;
- input items come from run inventory and auto-salvage queue;
- equipped items and stash are excluded;
- locked items require confirmation;
- results are lost on death;
- sealed online contracts are held until settlement.

The blacksmith is a separate pending screen in AtlasTowerRun, opened through AtlasTowerFlow and AtlasBlacksmithPanel. It is not a generic shop and does not use the ordinary vendor purchase flow.

## 2. Six contracts and their exact transformations

### K1 — Three Uniques

Inputs:
- exactly 3 unique items;
- each input rank must be above 8;
- output is a random unique from the current host dungeon pool;
- if the pool has more than 3 entries, input unique IDs are excluded;
- output rank is the minimum rank among inputs;
- stage is derived from rank - 8.

Online League marks K1 sealed until settlement.

### K2 — Shared Affix

Inputs:
- exactly 3 rare items;
- all three must share an affix family;
- the two non-base items must have that affix at rank >= the selected base item's rank;
- selected base must have a higher family version available within its rank window.

Output:
- selected affix on base item advances by one rank;
- stat value preserves its relative position within the old affix value range when mapped to the new range;
- other affixes remain.

### K3 — Isolate Affix

Inputs:
- exactly 3 uncommon/rare items, no uniques;
- all three share the same affix family at exactly the same rank.

Output:
- selected item becomes uncommon/magic-grade;
- only the selected shared affix remains;
- its value/rank and item rank are preserved;
- other affixes and qualities are removed.

### K4 — Clean Base

Inputs:
- exactly 3 non-unique items with the same item_id/base.

Output:
- a new common item of the same base;
- no affixes;
- rank equals the highest input rank.

### K5 — Unique Reforge

Inputs:
- exactly 1 unique + 2 rare items;
- all three must be the same equipment slot;
- unique must have at least one rerollable variable affix value.

Output:
- same unique item and rank;
- one uniformly chosen variable affix value is rerolled within its allowed range;
- affix family/rank remains unchanged.

Online League marks K5 sealed until settlement.

### K6 — Rank Reforge

Inputs:
- exactly 3 non-unique items of the same slot;
- selected target must be uncommon/rare;
- target must have at least one unlocked affix with another available rank in the current window.

Output:
- one random eligible unlocked affix is selected;
- a different rank is chosen using affix rank weights (current rank excluded);
- stat value preserves its relative position when mapped to the new rank range.

Online League marks K6 sealed until settlement.

## 3. Preview and commit are separate and guarded

AtlasBlacksmithPanel:
- requires exactly three distinct instance IDs;
- previews the selected contract before enabling Confirm;
- requests additional choice data for contracts that need a base/target/family selection;
- marks items from the salvage queue;
- displays lock state and asks explicit confirmation before using locked items;
- checks again before execution.

AtlasBlacksmith.execute:
- rejects if affix rules are unavailable or input items carry unsupported affix_rules;
- calls preview again at execution time;
- uses a deterministic RNG seed based on run seed + contract ordinal for local execution;
- consumes input items from inventory and/or auto_salvage_queue;
- preserves the selected target only for contracts that transform an existing item;
- creates new item instances for K1/K4;
- records the contract in tower.blacksmith and rebuilds stats.

This is a valuable pattern for future automation: never trust a stale preview. Recompute the contract immediately before mutation and verify the exact instance IDs.

## 4. Online settlement is not the same as local execution

SEALED = K1, K5, K6.

For online League:
- preview reports sealed=true;
- execute consumes the selected input items and appends a contract record;
- it does not mint/apply the final result locally;
- result is marked sealed until settlement;
- finish_payload serializes contract records for server settlement and removes the local result ID;
- Main protects unsettled result items from other inventory operations.

For local/offline tower, the same contracts can apply immediately using deterministic local RNG and create/update the item in run inventory.

The content rule death_loses_results=true is important: blacksmith results belong to the current tower run and are not guaranteed if the run ends in death. In online mode, the server decides final settlement of sealed contracts.

## 5. Interaction with Auto Salvage

The blacksmith input pool includes both:
- normal run inventory;
- auto_salvage_queue.

Therefore an item queued for salvage may still be a valid blacksmith input. The queue is not an irreversible destruction list until salvage is actually committed.

This is an important cross-system dependency:
- the salvage panel can present a queued item;
- the blacksmith can select it as an input;
- blacksmith execution consumes it from the queue if used;
- the two systems must refresh their item lists after a contract.

## 6. Potential bot capabilities

A future Atlas Blacksmith helper could:
1. recognize the current contract and its input requirements;
2. list eligible items by rarity, rank, slot and affix family;
3. preview exact output and show which item IDs will be consumed;
4. detect locked or salvage-queued items;
5. show whether the result is immediate or sealed;
6. warn that death loses the result;
7. require explicit user confirmation before commit;
8. verify the output/record after execution or server settlement.

It should not automatically execute a contract just because three items fit. K1/K5/K6 can destroy valuable items for a random outcome, and K2/K3/K4 may consume items with carefully chosen affixes.

## 7. Open questions

1. Verify exact server-side settlement for sealed K1/K5/K6 and behavior on escaped/defeated/completed tower runs.
2. Confirm how equipped items are removed from the eligible input pool in every local/League inventory state.
3. Audit lock/unlock confirmation path for local vs online and stale item IDs.
4. Compare rank windows and affix versions across Atlas rules and League craft rules.
5. Check whether a contract is counted as a visit if the panel is opened but left without commit.
6. Confirm if the guaranteed layer-7 spawn is per segment or once per tower segment as intended by the content rules.

## 8. Confidence and limitations

- Six contract rules, input sources, spawn limits, sealed list and death-loss rule are explicit in runtime content data and AtlasBlacksmith code.
- Local preview/execute and online sealed execution are explicit in GDScript.
- Backend settlement behavior is not independently verified.
- No items were modified, no blacksmith contract was executed, no APK was built and no phone test was performed.
