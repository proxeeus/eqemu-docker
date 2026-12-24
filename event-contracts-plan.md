# Plan: event contracts, how bots earn the 10th Coldain ring and the last prayer shawl

Written 2026-12-24. **Status: stage 1 (the shawl) is live and was finished in game on 2026-12-24. Stage 2 (the ring) is written and tested on a database copy, not yet played.** It follows [epic-contracts-plan.md](epic-contracts-plan.md): errands while camped, one real fight, the reward bound to the bot. Function names refer to `server` at `fbe7c7347` and `content/quests` at `54d2eefa`, which has the Ring War fixes of 2026-12-24.

## Goal

A bot earns the **Ring of Dain Frostreaver IV** (30385) or the **Runed Coldain Prayer Shawl** (1199) without the player repeating the ten ring quests or the seven shawl quests.

**Rules that do not bend:**

- **The events run as they are.** Same waves, same strength, same loot, same hand-ins. This is the opposite of the epic contracts, where a called boss carries no loot.
- **The bot that starts the war gets the 10th ring.** No other bot does.
- **The contract takes no loot.** Narandi's head stays on his corpse, so a player with a ninth ring can finish their own quest from the same war.
- The bot's reward stays with that bot. The player never gets it from the contract.
- The normal quests stay as they are.

## What the two quests really are

| | 10th ring | Last shawl |
|---|---|---|
| Chain before it | rings 1 to 9 | shawls 1 to 6 |
| Last step | the Ring War in the Great Divide | crafting: brewing, fletching, jewelry, pottery, tailoring |
| Raid event | **yes**, over an hour | **none** |
| Boss | Narandi the Wretched, 285,000 HP | none |
| Reward | AC 10, +10 STR and STA, +100 HP, +10 magic resist, and a click (below) | AC 7, +7 STA, CHA, WIS, INT, +7 fire, cold and poison resist, Flowing Thought I |
| Good for | tanks and melee | everybody with mana |
| Works by itself on a bot | the stats; the click needs work (stage 3) | yes, it is a worn effect |

**The last shawl is number 7.** The wiki marks number 8, the Blessed Coldain Prayer Shawl, as Luclin. Here its item (1200) and General Bragmur exist, but no script gives the shawl. It stays out.

## The Ring War, as it runs here

From `greatdivide/encounters/ring_war.lua` and the database:

1. Sentry Badain (141, -1086 by `#loc`) takes the Declaration of War and the ninth ring, and gives the ring back.
2. The council meets near Thurgadin. Seneschal Aldikar wants to see the ninth ring and hands out the Orders of Engagement.
3. Zrelik takes the orders, from anybody, and follows that player. The war starts. If nobody hands them over within 30 minutes of step 1, the zone goes back to normal, and Badain is gone for his three days.
4. **13 waves, then Narandi.** 189 giants and Narandi, 5.3 million HP together. The next wave comes one minute after the wave's leader (captain, general or warlord) dies, five minutes after waves 6 and 10.
5. **Lost** when Aldikar dies or one giant reaches the end of its path.
6. **Won** when Narandi dies. Aldikar and the surviving officers stay for 30 minutes.
7. Sentry Badain is back after three days. So there is **one war every three days**, and the contract needs no cooldown of its own.

**Narandi's loot is right and stays.** He always drops his head (1739) and his Lance (1738), as on the wiki. The head and a ninth ring give the 10th ring and the Shorn Head (1741). Each surviving officer then trades a look at the Shorn Head for one item: Crown, Eye, Earring, Faceguard or Choker. Those five can be given to bots.

**What this means for a bot raid:**

- **Kill the leader of a wave last.** His death starts the clock for the next wave.
- **Called dwarves follow Zrelik**, and walk back to their posts once he stands still for 5 seconds.
- **Keep the dwarves away from Narandi.** If one of them lands the killing blow, he leaves no corpse: no head, no Lance.
- At the damage of the Dain kill (400,000 HP in 361 seconds), the giants alone take about 80 minutes.

## How the ring contract plays

1. **Start.** Target a level 60 bot: `^ring start`.
2. **Errands.** Rings 1 to 9, while it is camped: 48 hours. Then it has the ninth ring and the Declaration of War, in its story only. No item exists.
3. **The bot starts the war.** `^ring summon` next to Sentry Badain. The council meets as usual, and Aldikar gives **you** the orders, so you command the dwarves. From here on this is that bot's war.
4. **Narandi dies** with that bot in the fight. It has its kill, even if it fell. The loot is on his corpse.
5. **The turn-in.** `^ring finish` next to Aldikar, within the 30 minutes. If you miss it, the bot can finish with the Seneschal Aldikar of Icewell Keep. Every bot makes this trip, as with the shawl.

### Who gets the 10th ring

**One war gives one ring by contract, to the bot that started it.** Two or three bots may have finished their errands: only the one you tell to `^ring summon` gets anything, and the others wait for their own war.

The head is separate. It is normal loot, and works as in the real quest:

| Who started the war | The bot's ring | Narandi's head |
|---|---|---|
| **a bot**, and you have a ninth ring | goes to that bot | hand it to Aldikar with your ninth ring: **you get your own 10th ring too**, and the Shorn Head |
| **a bot**, and you have no ninth ring | goes to that bot | keep it in your bags: `^ring finish` lets Aldikar shave it and give you the Shorn Head |
| **you**, with your ninth ring and declaration | no bot gets one | the normal quest, nothing changes |

- So when a bot is waiting, let the bot start the war. You lose nothing by it: your own turn-in works the same.
- The head can go to any player in the raid who has a ninth ring, not only to the bot's owner.
- The Shorn Head opens the five officers' items in every case.
- One head gives one Shorn Head, whoever hands it in.
- Both heads are temporary items: they are gone if you log out. Do all hand-ins in the 30 minutes after the war.

**If it goes wrong:** after a lost war the contract stays open, and the bot can start the next one when Sentry Badain is back, after three days. The same goes for a bot that was not there when Narandi died. `^ring summon` says so when he is away or a war is already running.

**Coldain faction is out of scope.** All war dwarves, Aldikar included, are on the Coldain faction, and bots are judged by their owner's standing. You need to be dubious (-500) or better, or they fight your raid. Getting there is up to the player; the contract neither checks nor changes it.

## How the shawl contract plays

1. **Start.** `^shawl start`.
2. **Errands.** Shawls 1 to 6 and most of the seventh: **96 hours**, twice the ring's. See below.
3. **The missing piece: Royal Kromrif Blood**, the ink for the rune. It comes from Iceshard Manor in Kael Drakkel. Your raid kills **Klaggan Iceshard** (1143, -840 by `#loc`) with the bot present.
4. **The turn-in.** `^shawl finish` next to Loremaster Borannin in Thurgadin, who inspects the shawl in the real quest too. Every bot makes this trip, not only the first.

**"Same goes for the shawl" applies to the loot, not to an event.** Klaggan keeps his loot table. The blood he really drops is tradeable, so you can use it for your own shawl. The contract does not take it, and does not need it to drop: here he has it 22% of the time.

**He is no boss.** Level 45, about 10,000 HP. The challenge is getting a raid through Kael to him. He is back after 28 minutes, so several bots can get their kill in one evening. One kill counts for one bot.

### Why 96 hours

- **Time is the shawl's price.** The ring costs a war of over an hour, once every three days. The shawl costs one level 45 giant.
- **It fits the real quest.** Baking up to 122, pottery and fletching up to 168, brewing 168, jewelry 162, and tailoring 208 for the sixth shawl, where combines often fail and the materials are gone.
- **Longer would hurt.** Nearly every class with mana wants a shawl, and three contracts run at once. With 50 such bots, 96 hours already means about ten weeks for all of them, and a full week each would mean four months. If that is still too slow, raise the number of contracts before cutting the time.
- **You hear about the work.** Seven messages, one per shawl, so there is news about every 14 hours.
- **Skipping costs twice as much too**, 20,000 platinum. Otherwise the longer time would mean nothing to a rich player.

Both numbers are server rules, so they can change after the first few shawls.

## Building it

**New tables, same shape as the epic ones.** `bot_epic_contracts` holds one row per bot and one class per row, so a bot with an epic has no room for a ring. The new key is bot **and** event. SQL in `utils/sql/git/bots/optional/`; without the tables, both commands are off.

| Table | Holds |
|---|---|
| `bot_event_contracts` | bot, event, owner, state, free time, times |
| `bot_event_defs` | reward, the fight and its place, turn-in NPC, texts |
| `bot_event_bosses` | the NPCs that count. Klaggan has two ids (113019, 113251) |
| `bot_event_steps` | the errand messages |
| `bot_event_finished` | events the player finished for real |

**Code.** `zone/bot_events.cpp`, with the commands `^ring` and `^shawl`. Both have `start`, `finish`, `pay`, `list`, and the status when used alone; `^ring` also has `summon`.

- Reuse the parts of `bot_epics.cpp` that do not know about classes: free time, reminders, fallen bots (`NoteEpicFallen`), sides (`OwnersOnSideOf`), and the vault gift. They are now in `zone/bot_contracts.cpp`, moved word for word. The epic contracts must behave exactly as before.
- **Do not use `SpawnFor`.** It creates bosses without loot. Narandi comes from the war itself.
- `^botdelete` warns about these rewards, and `^botclone` does not copy them.

**The war script** needs one addition: `^ring summon` signals Sentry Badain, and the script then does what the hand-in does. Both must run the same code, so that the 30-minute limit for the orders starts too. The bot and the player who gets the orders are passed along as entity variables. The existing hand-ins stay.

**Whose war it is.** The zone remembers the bot that started it, until the war is lost or the zone is reset, 30 minutes after a victory. When Narandi dies, only that bot's contract is looked at. A war started by hand has no bot, so it counts for no contract. This differs from the epics, where the contract that started first gets the kill; the shawl keeps the epic way.

**Server rules**, in seconds like the epic ones:

| Rule | Default |
|---|--:|
| `Bots:EventMinLevel` | 60 |
| `Bots:RingErrandSeconds` | 172800 (48 hours) |
| `Bots:ShawlErrandSeconds` | 345600 (96 hours) |
| `Bots:RingSkipCost` | 10000 |
| `Bots:ShawlSkipCost` | 20000 |
| `Bots:EventMaxContracts` | 3, counted apart from epics |

Skipping is free if your character already has the real reward.

### Errand stories

All from the quest chains on the wiki. The final texts are checked against our scripts.

**Ring**, five messages:

1. a hunting blanket and a new knife for Garadain Glacierbane
2. his nephew Boridain and the rabid kodiak
3. Scarbrow's attack on the camp, and what happened to Icefang's masters
4. Corbin Blackwell, freed from the giants' prison
5. five heads of traitors for the Dain, and the ninth ring

**Shawl**, seven messages:

1. four giant toes for Loremaster Borannin: the burlap shawl
2. ten Kromrif heads for the Dain's trophy room: the cloth shawl
3. cooking for half of Thurgadin with Mordin Frostcleaver: the woven shawl
4. Tanik Greskil, found in the snow with a vial of velium vapors: the fur-lined shawl
5. crystalline silk and glowing worm bile, sewn for Rexx Frostweaver: the silk shawl
6. sacred thread and the hardest embroidery there is, for Betti Frostweaver: the embroidered shawl
7. the prayer to Brell, the rune and its casing. Only the ink is missing

## Stages

**Stage 0: the war itself.** Play it once as it is. No log or note says a bot raid has ever finished it, and the ring contract depends on it. Not done when stage 2 was written, so the first war of a bot tests both.

The remarks made here at first, checked again on 2026-12-24:

| Remark | Now |
|---|---|
| After a loss, one more wave could come | Fixed, quests PR 190 |
| Zrelik did not know "Garadain to my side!" | Fixed, quests PR 189 |
| The Dain did not take the 10th ring | Fixed, quests PR 189. An ally gets Protection of the Dain and the ring back; **below ally he keeps the ring**, on purpose |
| The Narandi who only shouts (118126) shares the real one's loot | Not changed, and no problem: nobody can attack him |
| 13 waves here, 21 on the wiki | Left alone: as it is |

The fixes were tested outside the server only, so this first war is their test too.

**Stage 1: the shared code and the shawl.** No trigger, no script, so it tests the new tables with the simplest fight. **Written on 2026-12-24.** What the plan had left open:

- Free time counts for all contracts of a bot at once. A bot on its epic errands loses nothing by working on a shawl too.
- The Blessed shawl (1200) and the one approved by the Dain (8895) count like the last shawl: a bot with one needs no contract, and a player with one skips the errands for free.
- Every bot finishes at Loremaster Borannin. The epics' shortcut, where later bots finish anywhere, does not exist here (decided 2026-12-24).
- `^shawl` also understands plain words: "How is your shawl going?".

To go live: run `utils/sql/git/bots/optional/2026_12_24_bots_event_contracts.sql` on the live database, build the image and restart the stack.

For testing, the errands take 60 seconds with the rule `Bots:ShawlErrandSeconds`, as the epics do now. Set it just before the restart on the new image: the old server deletes rules it does not know. While the server runs, change it in `rule_values` and use `#reload rules`.

```sql
REPLACE INTO rule_values (ruleset_id, rule_name, rule_value) VALUES (1, 'Bots:ShawlErrandSeconds', '60');
```

For normal play, set it back to 345600.

**Stage 2: the ring.** `^ring summon`, the bot that owns the war, and the head. **Written on 2026-12-24.** What the plan had left open:

- `ringtenmaster`, the hidden NPC that runs the war, keeps the bot and its owner (`war_bot`, `war_owner`). The script sets and clears them, and the server reads them when Narandi dies.
- Aldikar gives you the orders when the council is over and you stand within 100 of him. If you lose them, hail him.
- While the bot waits, `^ring` says when Sentry Badain is back.
- The bot gets its ring even if dwarves did most of the damage to Narandi: it was its war. If it was not in the fight, you are told, and the contract stays open.
- If you have a ninth ring, also in the bank or lent to a bot, `^ring finish` does not touch the head and tells you to hand in both. So it can never cost you your own 10th ring.
- `^ring finish` can be said again while Aldikar stands there, if you loot the head later.
- Found on the way and fixed: a second set of orders, handed to Zrelik during the war, started the whole war again. Now he hands them back.
- Tested with 127 checks on a copy of the live database, and the 148 of the shawl and the epics again. The 13 waves themselves were not fought: that is for the first war in game.

`utils/sql/git/bots/optional/2026_12_24_bots_event_ring.sql` was run on the live database on 2026-12-24. Still to do to go live: the merged quests and the new image together, and a restart of the stack. For testing with 60 seconds, set the rule just before the restart, as for the shawl:

```sql
REPLACE INTO rule_values (ruleset_id, rule_name, rule_value) VALUES (1, 'Bots:RingErrandSeconds', '60');
```

For normal play, set it back to 172800.

**Stage 3: the ring's click.** Frostreaver's Blessing (1350): 10 HP every 6 seconds and a damage shield of 10, for an hour, on the wearer. A tank should keep it up by itself, like the epics that need a click.

**Every stage:** a branch in `server/`, new quest scripts in Lua, the allaclone guide updated, and checked in game.

## Done when

- a bot starts the war and gets its ring, and a player with a real ninth ring gets the 10th ring and the five officers' items from the same head;
- the same war without a ninth ring ends with the Shorn Head and the officers' items for the player;
- with two bots waiting, only the one that started the war gets its ring;
- a war the player starts by hand gives no bot a ring, and works as it does today;
- the head cannot be used twice;
- a lost war leaves the contract open, and the bot can try again when Badain is back;
- a bot can hold an epic, a ring and a shawl contract at the same time;
- both rewards show up in the bot's stats, and the shawl's mana regeneration works;
- a wipe or a zone restart in each state loses nothing in the contract. The war itself does not survive a zone restart, today either.

## Decisions

Made on 2026-12-24.

| Question | Decision |
|---|---|
| Who gets the 10th ring | The bot that starts the war. Narandi's head stays free for a player's own turn-in |
| Coldain faction | Out of scope, the player repairs it |
| Shawl fight | Klaggan Iceshard in Kael |
| Shawl length | 96 hours and 20,000 platinum, both server rules; 60 seconds while testing |
| Shawl turn-in | Always at Loremaster Borannin, for every bot |
| Shawl 8 | Left out, not from this era |
| Order | The war as it is, then the shawl, then the ring, then the ring's click |

## What this rests on

The offline P99 wiki, the quest scripts, the live database (only read) and the server code, on 2026-12-24. **Only the shawl has been played in game.** The 80 minutes are an estimate from one Dain kill, and giants walking on three roads at once may take longer.
