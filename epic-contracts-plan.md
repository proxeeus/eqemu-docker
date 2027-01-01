# Plan: epic contracts, how bots earn their epics

Written 2026-12-23. **Status: stage 1 (warrior and rogue) is merged; both were finished in game the same day. Stage 2 (Shadow Knight, paladin, ranger, bard) is merged; the Shadow Knight was finished in game the same day, the other three are not played yet. Stage 3 (the eight epics that need a click) and most of stage 4 are written and tested on a copy of the database, not yet played in game.** Two parts of stage 4 are open: helping, and the lucky find. Line numbers are from `server` at `f676f656a`; search for the function name if they have moved.

## Goal

A bot earns its class epic without the player repeating the whole quest chain, and without it being a purchase. The bot does the errands itself, between raids. The player's raid wins one real fight for it.

**Rules that do not bend:**

- The epic goes to the bot. The player never holds it, and it never leaves that bot.
- The player's class and faction never matter: the bot does all the dealing.
- Only Classic and Kunark bosses count. Epics are what a raid earns before Velious.
- The bot stays available for raids the whole time.
- No limit on raid size. It is a guild effort: everybody comes.
- The normal epic quests stay as they are, for players who want to do them.

## How it plays

1. **Start.** Target a level 60 bot and tell it to start its epic.
2. **Errands.** It works on them whenever it is camped, also while you are offline. When you call it, it tells you what it has been up to.
3. **The missing piece.** After 48 hours of free time it has everything but one piece, and names the boss that has it.
4. **The fight.** Your raid kills that boss with the bot present.
5. **The turn-in.** You travel to the quest NPC together and tell the bot to go ahead. The epic goes into its vault, and `^vaultequip` puts it on. You make this trip once per class: later bots know the way and go alone. `^epic finish` sends them off, and they have their epic after 6 hours of camped time (added 2027-01-01).

**Platinum is optional.** Paying 10,000 platinum skips step 2: the bot buys its pieces from other adventurers, as players used to do. It never replaces the fight.

**Finished the real quest yourself?** Then bots of that class do not count toward the limit of three. Skipping the errands is free for them too. The fight stays.

**Limits:** three bots questing at once per player, one kill counts for one bot, and one epic per boss per day (the Chardok bosses are back after two hours).

**Server rules.** Every number above can be changed. All times are in seconds, so a whole contract can be tested in a minute:

| Rule | Default | Meaning |
|---|--:|---|
| `Bots:EpicMinLevel` | 60 | lowest level a bot can start at |
| `Bots:EpicErrandSeconds` | 172800 | free time a bot needs for its errands (48 hours); 0 = ready at once |
| `Bots:EpicTripSeconds` | 21600 | free time a later bot of a class needs to go and finish alone (6 hours); 0 = at once |
| `Bots:EpicSkipCost` | 10000 | platinum to skip the errands; 0 = free (stage 4) |
| `Bots:EpicMaxContracts` | 3 | bots on errands at once, per player |
| `Bots:EpicBossCooldownSeconds` | 86400 | time before the same boss counts again for the same player |
| `Bots:EpicSummonCooldownSeconds` | 86400 | time before a triggered fight can be started again |
| `Bots:EpicSummonedBossSeconds` | 1800 | a called boss leaves after this time, once nobody is fighting it; 0 = it stays |

A contract stores the free time it has collected, not an end date. A changed rule then applies at once to contracts that are already running.

**First and later epics.** The first bot of a class always gets its signature fight. A class only opens once that fight works, so nobody misses it. Later ones get another boss that holds a piece of that class's chain, then a boss from the shared pool, never the same twice until the list is used up.

## Can every class be done this way?

**Yes, all 14.** Every class has a real fight and a place to finish.

- **Eight have a signature boss that spawns on its own:** warrior, ranger, druid, bard, necromancer, wizard, magician, enchanter.
- **Six have one that needs a trigger:** cleric, rogue, Shadow Knight, paladin, monk, shaman. "Trigger" means the fight only starts after a hand-in, so the contract has to start it.

| Class | Signature fight | Trigger? | Later bosses from its chain | Turn-in | Verdict |
|---|---|---|---|---|---|
| Warrior | Queen Velazul Di\`zok, Chardok | no | Fright, Dread, Terror, Talendor, Severilous | none, see below | Ready |
| Cleric | Zordak Ragefire, then his dragon form, Nagafen's Lair | yes | Overking Bathezid | Omat Vastsea, Timorous Deep | Ready |
| Paladin | Miragul, Everfrost | yes | thought destroyer, Plane of Hate | Irak Altil, Plane of Fear | Ready |
| Ranger | Maestro of Rancor, Plane of Hate | no | Magi P\`Tasa and the other Hate bosses | Xanuusus, North Karana | Ready |
| Shadow Knight | Lhranc, City of Mist | yes | Fright, Dread, Terror | Marl Kastane, Toxxulia Forest | Ready |
| Druid | Faydedar, Timorous Deep | no | shared pool | Xanuusus, North Karana | Ready |
| Monk | Vorash, then Xenevorash, Lake of Ill Omen | yes | shared pool | Kaiaren, Trakanon's Teeth | Ready |
| Bard | Trakanon, Old Sebilis | no | Talendor, Gorenaire | Baldric Slezaf, Dreadlands | Ready |
| Rogue | General V\`ghera, Kithicor Forest | yes | Phinigel Autropos | Stanos Herkanor, Highpass Hold | Ready, NPC must be called |
| Shaman | Lord Rak\`Ashiir, City of Mist | yes | shared pool | Spirit Sentinel, Emerald Jungle | Ready |
| Necromancer | Fright, Dread or Terror, Plane of Fear | no | Magi P\`Tasa | Kazen Fecae, Lake Rathetear | Ready |
| Wizard | Venril Sathir, Karnor's Castle | no | Phinigel Autropos | Solomen, Temple of Solusek Ro | Ready |
| Magician | Magi P\`Tasa, Plane of Hate | no | Phinigel Autropos | Master of Elements, Plane of Sky | Ready, NPC must be called |
| Enchanter | The Tangrin, Field of Bone | no | Wraith of a Shissar, Plane of Fear | a sarnak imitator, Burning Woods | Ready, weakest story |

**Shared pool** (all spawn on their own): Phinigel Autropos (12 h), Venril Sathir, Trakanon, Maestro of Rancor, Fright, Dread, Terror (3 days), Faydedar, Severilous, Talendor, Gorenaire (7 days).

**Left out:** Nagafen and Vox (level 52 cap), Innoruuk and Cazic Thule (far stronger than the rest), Veeshan's Peak, all of Velious.

### Classes that need care

- **Warrior.** No NPC gives this epic. The four parts are combined in the Red Scabbard, which bots cannot do. The bot finishes the weapon itself, next to Kargek Redblade in East Freeport. The epic has two forms, and the bot gets **the two swords** by default: Blade of Tactics (10909) and Blade of Strategy (10910). `^epic swap` turns them into the two-hander, Jagged Blade of War (10908), and back.
- **Magician.** It ends where the real quest ends, with the Master of Elements in the Plane of Sky.
  - He is called, not a normal spawn. Saying "see the master" to Kihun Solstin brings him, with no item needed, and he leaves after three minutes. If you miss him, ask again.
  - **No keys and no islands to clear.** Both stand in the quest room under the arrival island. The portal down (533, 1614) needs no key. Kihun is at 654, 1467 and the Master appears at 604, 1346. The arrival island has level 50 to 53 thunder spirits, and the zone needs level 46.
  - The script already does this for anyone, so nothing has to change. `^epic finish` only checks that the Master is near.
  - He normally gives a scroll that summons the orb. The contract gives the Orb of Mastery (28034) itself.
- **Rogue.** Stanos only appears when Anson McBale calls him, and Anson checks faction. The contract calls Stanos itself.
- **Shadow Knight.** The cursed Lhranc has a 7-day respawn and disappears after his hand-in. The contract spawns the real Lhranc (90187) directly. Marl Kastane also appears where Lhranc dies.
- **Shaman.** Rak\`Ashiir has a 10% chance to appear when a black reaver dies, and he is not always hostile. The contract spawns him directly instead. The normal quest also asks for the highest faction; the contract does not.
- **Paladin.** The Lich of Miragul has a 7-day respawn. The contract spawns Miragul directly. The thought destroyer has a 30% chance to appear when a scorn banshee dies in Hate.
- **Druid.** Faydedar has a 7-day respawn, the longest wait for a first epic.
- **Bard.** Old Sebilis needs the Trakanon Idol key.

### Will the bot get anything out of it?

**As a weapon, yes.** Nekoto's five rogues average a damage-to-delay ratio of 0.23, with daggers like 4/22. Ragebringer is 15/25, or 0.60.

**The special effect is another matter.** Bots click an item only when told to with `^clickitem`: `Bot::TryItemClick` (`zone/bot.cpp:12342`) has no other caller.

| Works by itself (proc or worn effect) | Needs a click |
|---|---|
| Warrior, rogue, paladin, Shadow Knight, ranger, bard | Cleric, druid, monk, shaman, necromancer, wizard, magician, enchanter |

This decides the build order: the six that work by themselves come first. A click class opens only when its bots use the click.

**The cleric gains the least.** Bots already resurrect each other without spending mana (`Bot::TryTacticsResurrect`), once the fight is over. Only resurrecting the player costs them mana, and an empty cleric has to wait before it can do it (`Bot::TryRezOwnerCorpse`). With the Sprinkler it works right after a wipe, with no mana left. **No resurrecting during combat:** clerics belong in the CH chain, and one that stops to resurrect breaks it.

## Stage 1: warrior and rogue

The smallest version that shows whether this is fun. Two classes, both with an epic that works by itself: one whose boss spawns on its own (**warrior**, Queen Velazul) and one that needs a trigger (**rogue**, General V\`ghera). No paying yet.

**Tables**, SQL in `utils/sql/git/bots/optional/`. The server must run without them.

- `bot_epic_contracts`: one row per bot, with owner, state (errands, ready, killed, done, trip), free time collected, time it was last counted, named boss, and times of start, kill, finish and last reminder.
- `bot_epic_classes`: per class the epic's item ids, the turn-in NPC, where it stands and its zone.
- `bot_epic_bosses`: per class the bosses, their order, the name of the missing piece, and for triggered fights what to spawn and where. The shared pool uses class 0.
- `bot_epic_steps`: per class the errand messages, in order.
- `bot_epic_finished`: the classes whose real epic a player character has finished.

**Command `^epic`**, on the targeted bot, plain chat text without saylinks (Trilogy client):

| Command | Does |
|---|---|
| `^epic` | shows where this bot stands, and what it needs |
| `^epic start` | starts the contract |
| `^epic summon` | starts a triggered fight, at the right place |
| `^epic finish` | the turn-in, near the right NPC; anywhere once you have done that class, and the bot then goes alone in its free time |
| `^epic pay` | tells the price of skipping the errands; `^epic pay confirm` pays |
| `^epic use on`, `^epic use off` | whether the bot clicks its epic by itself (on by default, saved with the bot) |
| `^epic swap` | warriors only: two swords to two-hander, and back |
| `^epic list` | all your bots with a contract or an epic |

The code is in `zone/bot_epics.cpp`, the command in `zone/bot_commands/epic.cpp`, the tables in `utils/sql/git/bots/optional/2026_12_23_bots_epic_contracts.sql`.

**How:**

- **Free time.** When the bot comes back, add the time since `bot_data.last_spawn`. The server already writes that when the bot is camped, zones, or is autosaved (every five minutes), so nothing has to run while it is away, and a crash costs nothing.
- **The kill.** Check it where `NPC::Death` raises `EVENT_DEATH_COMPLETE` (`zone/attack.cpp:3306`). It counts if the bot took part: it fought the boss, and is in the group or raid that made the kill. **A bot that died in the fight still counts**, so a tank who falls at 1% gets its due. Dead bots leave the zone, so note them when they engage, and forget them when the boss resets. If two bots named the same boss, the one that started first gets it.
- **The reward goes into the vault**, through `BotDatabase::SaveVaultItem`. Do not use `Bot::AddBotItem`: it replaces what is in the slot and deletes the old weapon (`BotDatabase::SaveItemBySlot`).
- **No second copy.** Refuse a contract if the bot already has the epic, worn or in the vault. For warriors, either form counts.
- **`^epic swap`.** Out of combat only. The new form goes where the old one was, worn or in the vault. Taking the old form and saving the new one is one database transaction, so a crash can never leave both or neither. Should the epic of a finished contract ever be missing, `^epic` gives it back. It also works for bots that had both swords before this existed (Teenkvash), but not for swords the player gave as a gift.
- **The errands tell a story from day one.** Four or five steps per class from the real chain, as short messages when the bot is called, for example about the parchment from Renux. Text comes from the quest scripts and `EverQuest.chm`, never invented quest facts. The steps are equal shares of `Bots:EpicErrandSeconds`, so they also work when that is set to seconds.
- **Reminders.** A bot that waits for its boss or its turn-in sends one tell when it is called, at most once an hour, and one when it arrives in the zone where it can go on. Never on a timer, in a fight, or for merely zoning along (away for less than two minutes).
- **Triggered fights.** One summon per contract and per `Bots:EpicSummonCooldownSeconds`. The boss leaves after a limited time. **No free loot:** these NPCs drop real quest pieces, so a boss called by a contract carries none, or they become a farm.
- **The player's own epic.** When `^epic start` runs, look for the class epic on the player, in the bank, or on a bot the player gave it to. Remember it in `bot_epic_finished`, so it still counts if the item is lost later. For warriors any of the three weapons counts, for magicians the orb, its scroll (19436) or the scribed spell. No quest script has to change.
- **Never to the player.** An item without the owner-gift tag already goes only to the bot's vault. Two gaps closed: `^botclone` (GM only) no longer copies epics, and `^botdelete` warns first and wants `^botdelete confirm`.
- **Turn-in.** The NPC within say range, the bot alive and out of combat. No item changes hands, so the existing quest scripts stay untouched.

**Done when**

- both classes go from start to a worn epic in game, first with the times set to seconds, then once with the defaults;
- the warrior gets two swords, and `^epic swap` works both ways, worn and in the vault;
- the triggered fight can be started, lost, retried after the cooldown and won, and leaves nothing behind;
- a second rogue gets another boss than the first, and makes the trip alone;
- a wipe, a zone restart and a server restart in each state lose nothing;
- a kill without the bot or by somebody else does not count, and a kill where the bot died does;
- the weapon the bot wore before is still in its vault, or back with the owner if it was a gift;
- the player cannot get the epic by `^inventoryremove`, by replacing it, or by deleting the bot;
- **it was fun.** If not, change it here, before 12 more classes are built.

## Stage 2: the other epics that work by themselves

Shadow Knight, paladin, ranger and bard. Mostly data and errand texts, plus two triggered fights:

| Class | Spawn | Where |
|---|---|---|
| Shadow Knight | 90187 | City of Mist |
| Paladin | 30134 | Everfrost |

(The rogue's spawn from stage 1 is 20252, Kithicor Forest.)

The data is in `utils/sql/git/bots/optional/2026_12_23_bots_epic_contracts_stage_2.sql`. Run it after the one from stage 1, and restart the zones: they read these tables once.

**What the scripts and the database showed:**

- **All four turn-in NPCs spawn on their own**, so nobody has to be called. Irak Altil roams the Plane of Fear and takes 8 hours to come back when he is killed; the other three take 10 minutes.
- **Lhranc** (90187) appears exactly where the quest puts him, which is also where his cursed form (90093) stands when that one is up. When he dies, his own script brings Marl Kastane, so the first Shadow Knight can finish on the spot. As in the real quest, Marl then stays until the zone shuts down.
- **Miragul** (30134) appears where the Lich of Miragul spawns. Neither boss needs anything from the steps the contract skips.
- **Later bosses**, each with a piece of the class's own chain:
  - Shadow Knight: Fright, Dread, Terror (Soul Leech).
  - Paladin: a thought destroyer (Tainted Darksteel Breastplate).
  - Ranger: Magi P\`Tasa, Avatar of Abhorrence, Master of Spite, Mistress of Scorn (Shattered Emerald of Corruption).
  - Bard: Talendor, Gorenaire, Phinigel Autropos (dragon scales, Kedge Backbone).
- **Rangers get both swords**, Earthcaller (20488) and Swiftwind (20487).

**Done when** all six classes finish once, each with its own item, and the proc or worn effect shows in a fight.

## Stage 3: the epics that need a click

One class at a time. First the bots learn to use the effect, then the contract opens.

1. **Cleric**, with the Ragefire fight. A cleric wearing the Sprinkler uses it instead of the spell when it resurrects the player, after the fight, so it keeps its mana. Nothing changes during combat, and the CH chain is not touched. Salopasse (Connardos) already has one, so this can be tested before the contract exists.
2. **Enchanter** (Speed of the Shissar) and **shaman** (Curse of the Spirits).
3. **Druid, monk, necromancer, wizard, magician**, each judged on its own: is the effect useful in a raid at all? If not, the epic is still a weapon with stats, and that is a decision, not an accident.

| Class | Spawn | Where |
|---|---|---|
| Cleric | 32084; his script then spawns the dragon 32085 | Zordak Ragefire's spot, Nagafen's Lair |
| Monk | 85211; his script then spawns Xenevorash 85208 | Lake of Ill Omen |
| Shaman | 90174 | City of Mist |

The data is in `utils/sql/git/bots/optional/2026_12_23_bots_epic_contracts_stage_3.sql`, the clicks are in `zone/bot_epic_clicks.cpp`. Run the SQL after the ones from stages 1 and 2, and restart the zones.

**What each bot does with its epic.** A click costs no mana and does not wait for the spell bar.

| Class | By itself |
|---|---|
| Cleric | resurrects the player with the Sprinkler, after the fight, never in one |
| Enchanter | the staff's haste (66%) is its only haste, before and in fights. It replaces 58% and 50% hastes; a 70% Wonderous Rapidity that is already there stays until it runs out |
| Druid, shaman, necromancer | the damage over time spell, on a mob between 98% and 15% that lives long enough. Druid and shaman not while somebody needs a heal |
| Monk | Celestial Tranquility, again whenever it runs out |
| Wizard | Barrier of Force, between fights |
| Magician | the orb's elemental between fights. Summon Orb gives the charge back: 500 mana, once in 5 minutes. `^petsettype` wins over it |

**What building it showed:**

- **Two forms.** Contracts count the second form (32085, 85208). The first one is called, and the server brings the second one itself, without loot. `Vorash.pl` must then use `quest::unique_spawn`, or a second Xenevorash with loot appears (branch in the quests repository). The normal quest fights are unchanged.
- **The Master of Elements** is called by Kihun Solstin and stands 150 away from him: the bot says which way, and `^epic finish` is typed again there.
- **Turn-ins:** Omat Vastsea, Xanuusus, Kaiaren, the Spirit Sentinel, Kazen Fecae, Solomen, the Master of Elements, and Jeb Lumsed (the sarnak imitator).

**Done when**, per class, the bot uses its epic without being told, and the class finishes once.

## Stage 4: extras

Written:

- **Paying.** `^epic pay` tells the price (`Bots:EpicSkipCost`, 10,000 platinum), `^epic pay confirm` pays. Free for classes the player finished. The money and the new state are saved together, and nothing is taken once the errands are done.
- **Plain words.** A bot listens for "your epic" in what its owner says to it: "How is your epic going?". It never pays by itself.

Open:

- **Helping.** Killing the current step's target with the bot in your group finishes that step at once. The errands as written have no targets, and a bot only tells of a step once it is done. So this needs a target per errand, and the bot has to name its next one.
- **The lucky find.** A rare PlayerBot that already did its errands. Recruiting it skips step 2, but not the fight. To decide: how rare, and how you notice one. Today `^invite` is free and has no conditions, so it needs a check for this.

## Every stage

- Server work on a branch in `server/` (proxeeus/Server). New quest scripts in Lua.
- Update the guide in `web/EQEmuAllakhazamClone/pages/player_bots/` (`player_bots_commands.php`, `player_bots_gear.php`).
- Check in game; a compile is not a test.

## Decisions

Made on 2026-12-23. Nothing is open before stage 1.

| Question | Decision |
|---|---|
| Raid size | No limit, it is a guild effort |
| Boss strength | Unchanged. Most have 18,000 to 33,000 HP and may fall fast to a full raid. Look at it again after stage 1 |
| Price to skip the errands | 10,000 platinum, built in stage 4 |
| Free time needed | 48 hours by default, a server rule in seconds |
| Warrior: which form | Two swords by default, `^epic swap` to switch |
| Magician: where to finish | At the Master of Elements in the Plane of Sky |
| The player finished that class's epic for real | Its bots do not count toward the limit of three; skipping the errands is free for them |
| Lowest level | 60, a server rule |
| Resurrecting during combat | No. Clerics belong in the CH chain |
| Bot dies during the fight | Still counts |
| Later bots of a class | Go to the quest NPC alone: 6 hours of camped time, a server rule in seconds (2027-01-01; before that they finished on the spot, which felt like cheating) |
| Build order | Epics that work by themselves first |
| Bots that already have an epic | Keep it, no contract needed |

## What this rests on

Quest scripts in `content/quests`, the live database and the server code, read on 2026-12-23. **Nothing was tried in game**, and no epic chain was played through. The errands skip most of each chain, so a broken early step does not matter here. A wrong boss, NPC or item id would.
