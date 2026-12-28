# RECHECK_17 — Talent tree planning, refunds and built-in combat automation

Дата: 2026-12-27  
Область: SkillTreeUIController, SkillTreeView, PaidTalentProjection, RunLifecycleService, RunController, CombatUIController, economy.skill_rules / idle_automation.  
Статус: PARTIAL — player-facing auto skill mode and tree mutation paths traced; full 744-node build graph and all skill-specific automation rules remain.

## 1. Skill tree is a real planner, not only a static unlock screen

- The global tree contains 744 nodes and is shared across four class-role roots: warrior_center, mage_center, rogue_center and cleric_center.
- SkillTreeUIController builds a world-map view, supports filters and pan/zoom, and provides a plan side panel.
- The plan side panel aggregates planned passive stat changes, lists selected keystones, calculates total point cost and can ask Main.evaluate_hero_power_with_talent_preview_multi for estimated Power Index delta.
- Planned allocations are separate from unlocked nodes; the plan view previews a build without immediately spending points.
- The actual unlock action goes through RunLifecycleService.upgrade_skill, rechecks requirements and cost, updates progression, applies the profile to RunController and requests an autosave checkpoint.

### Unlock requirements

- Nodes may be unlocked from a connected adjacency, via entry_origin, or via explicit requires.
- Most nodes require at least one unlocked adjacent node.
- cross_path nodes can require all adjacency nodes; missing required neighbors block the unlock.
- Travel nodes require a separate stat choice among str_flat, dex_flat and int_flat.
- Costs come from the node definition; the service consumes unspent_talent_points first, then skill_points.
- Successful unlock updates unlocked_skill_nodes and talent_allocations, and stores travel_talent_choices where relevant.

## 2. Refund algorithm protects tree connectivity

PaidTalentProjection uses REFUND_ALGORITHM regret_refund_v3.

The refund eligibility computation builds an undirected graph from unlocked nodes and adjacency, adds entry_origin connections, and uses a graph articulation-point algorithm to identify nodes whose removal would disconnect the remaining unlocked tree.

A node is refundable only if:
- it is unlocked and not a pre_unlocked root;
- it is not an articulation point that would disconnect the tree;
- it passes cross_path validity rules;
- it is the requested node and has a valid node definition.

Costs by node kind:
- minor: 1 Orb of Regret;
- notable: 1 Orb of Regret;
- keystone: 2 Orbs of Regret.

Single-node refund also removes granted skill from equipped_active_skills if that node granted the skill. Starting class nodes cannot be refunded. Nodes with dependent unlocked branches are rejected as not_leaf/not eligible.

There is also a full-reset path with free-reset allowance and otherwise a calculated Orb of Regret cost; UI locks input during the reset animation and checks the refund context again before commit.

### Future value

A future build planner should model the same graph rules. It must not recommend refunding a node just because it has no direct child in a simple tree: the game uses adjacency graph connectivity and cross-path constraints.

## 3. Skill progression and subclass economy

From runtime economy.skill_rules:
- active skill slots: 3;
- skill point per dungeon clear: 1;
- skill points per prestige: 5;
- skill-level upgrade cost per rank is defined as an array;
- subclass pick unlocks at dungeon progression index 1;
- tier completion gives a bonus skill point;
- subclass mastery can be upgraded to rank 10, with configured bonus per rank and Orb of Regret refund cost.

This connects run completion, prestige and character build progression. A future planner should account for both talent-node points and skill points; they are separate currencies and are consumed by different actions.

## 4. Built-in combat auto mode is a real player-facing feature

CombatUIController has a visible cycle with three states:
- AUTO OFF;
- AUTO SKILLS;
- AUTO FULL.

It calls RunLifecycleService.set_auto_mode and refreshes the label. RunController.set_auto_mode maps modes as follows:
- mode 0: auto_cast=false, auto_ult=false, auto consumable threshold=0;
- mode 1: auto_cast=true, auto_ult=false, auto consumable threshold from economy.auto_consume_threshold_when_on;
- mode 2: auto_cast=true, auto_ult=true, same consumable threshold.

### Auto skill behavior

RunController._attempt_auto_skill_cast is called during normal combat tick processing.

When auto_cast is enabled:
- it may cast one active skill per tick, walking the active skill list;
- it checks cooldown and resource affordability;
- passive skills are excluded;
- heal skills are only cast below the configured HP threshold (default 85%);
- self-buffs are cast only when the same effect is not already active;
- enemy debuffs are refreshed only when the relevant mark/effect is absent or expired;
- summon skills use their own auto_cast_rule, e.g. missing_or_weak, below_30, spirit_below_35, totem_alive_4s or boar_rule;
- unique item/keystone rules can suppress damage skills or redirect heal behavior.

When auto_ult is enabled, the controller uses the ultimate once charge reaches the configured maximum and the use succeeds.

### Implication for future bot control

The bot should first detect the game's current AUTO mode. If AUTO SKILLS/FULL is active, it should not blindly tap the same skill buttons on its own schedule. The game is already making cooldown/resource/effect-aware decisions. A future bot could instead monitor cast outcomes and intervene only when manual control is needed.

## 5. Possible mismatch: AUTO FULL consumable automation

There is a static code-path inconsistency worth tracking:

- set_auto_mode(1/2) writes auto_use_consumables_hp_pct to the configured threshold (default 0.65).
- _process_idle_automation reads this setting and calls _attempt_auto_use_consumable.
- But _attempt_auto_use_consumable immediately returns unless _agent_turbo_mode is true.
- set_agent_turbo_mode has no discovered caller in the recovered GDScript tree; its only other occurrence is the RunLifecycleService passthrough.
- No other caller of _attempt_auto_use_consumable or _auto_use_consumable_from_inventory was found.

Therefore the AUTO FULL UI mode appears to configure automatic consumable use, but the normal runtime path appears gated behind the internal agent turbo flag. This is a **static suspected mismatch**, not a verified user-visible bug; native/plugin calls or an alternate runtime path remain possible. No device test was performed.

For future bot planning, do not assume AUTO FULL will actually use healing consumables. Treat consumable usage as a separately observed behavior until verified.

## 6. Auto escape is separate from the player-facing auto mode

economy.idle_automation contains auto_escape_dungeon_hp_pct=0.4, but:
- this key is not included in the normal automation settings/defaults/availability dictionary;
- RunController has a separate set_auto_escape_on_low_hp_enabled setter and a post-combat survival prediction;
- the setter's only discovered caller is QATestHarness, with a matching restore call after the test;
- RunLifecycleService only exposes a passthrough.

This confirms the distinction already noted in RECHECK_06: low-HP auto escape is an automation/QA control path, not a confirmed ordinary player-facing toggle.

## 7. Other automation state the bot should observe

The skill tree snapshot exposes:
- unlocked nodes and refund eligibility;
- learned skill levels;
- equipped active skill slots;
- automation state and unlock levels;
- travel talent choices;
- current talent/skill point balances and Orb of Regret balance.

This single snapshot is a strong model for a future build/account observer. It can detect unspent points, missing automation unlocks, active auto mode, and build changes without parsing every tree node from scratch.

## 8. Next checks

1. Map all 744 nodes by lane, prerequisites, passive effects, keystones, travel nodes and grants_skill_id.
2. Trace the world-map planner's path validation: whether planned nodes must be contiguous and how it previews cross_path requirements.
3. Inspect subclass choice, mastery upgrade/refund and subclass switching flows.
4. Verify AUTO FULL consumable path through native/UI or alternate runtime paths if such evidence exists in the project.
5. Map all auto_cast_rule values from the summon skill definitions to actual runtime behavior.
6. Compare skill point balances and talent points through save migration and profile/run synchronization.

## 9. Confidence and limitations

- Player-facing AUTO mode cycle and auto skill logic are confirmed by CombatUIController and RunController.
- The consumable gate mismatch is a static call-graph finding; no device behavior is claimed.
- Auto escape is confirmed in QA harness and code path; normal UI activation was not found.
- Talent refund graph rules are explicit in PaidTalentProjection and RunLifecycleService.
- No talent unlock/refund, auto mode change, APK build, bot change or phone test was performed.
