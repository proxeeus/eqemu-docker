# Trilogy client vs. server: findings from re-sourcing the comments

2026-12-19. When the comments in [proxeeus/Server](https://github.com/proxeeus/Server) that cited EQClassic or EQMac
were checked against the decompiled client (`eqgame.exe` and `eqmain.dll`, built 21 Aug 2001), these are the places
where the client and the server's code disagree. **No code was changed.** Each one is marked `CLIENT DISAGREES:` in
the source (47 markers), and the claims that couldn't be settled are marked `(not yet confirmed in the client)` (32).

Addresses are in `eqgame.exe` unless marked `eqmain`. Server opcodes are written byte-swapped relative to the client
(server `0x9220` = client `0x2092`).

**How sure.** *Checked*: I read the client code myself. *Two agents*: two independent readers found the same thing.
*Read*: one agent read the client; not yet checked a second time. Nothing here was tried in game.

## Likely visible in play

| # | What | Client evidence | Server code | How sure |
|---|---|---|---|---|
| 1 | Making someone group leader removes them from the client's group window | Group update `0x2640` action 1 removes a name (`0x4a3050` -> `0x4a2f7c`). There is no "new leader" action; 0 add, 3 replace, 4 load all, 5 full | Sends 1 as "new leader" (`zone/trilogy_client.cpp` ~7595) | Checked. **Fixed in [Server#122](https://github.com/proxeeus/Server/pull/122)** |
| 2 | Incoming `0x3e20` went to the group-invite handler, but it is an item gift ("You received a %s from %s", sent from `0x4cf46a`); the invite is `0x4020` | `0x4cf46a` runs only for spell effect 60 (`0x42131a`) or as the answer to a server packet. No spell has effect 60, in `spells_new` or in the client's `spdat.eff` | Route removed 2026-12-27. Nothing to build: players hand items over in the trade window | Checked |
| 3 | Bind point written into a slot the client doesn't use | The array starts at PP 3832, not 3828: character creation fills all 15 floats from there (`0x47f019`), and gate, death and translocate use the first slot | Wrote every slot 4 bytes too early, so the client gated to the second bind. **Fix written 2026-12-27, not yet tried in game** | Checked |
| 4 | Zone safe point has X and Y swapped | NewZone offset 344 is Y, 348 is X (`0x414e9b`, `/loc` `0x4a93b9`) | Wrote `safe_x` at 344. The DB is right as stored: in 84 of 99 zones the safe point is nearer a spawn that way round than swapped. The client goes there when it falls under the world (`0x415083`). **Fix written 2026-12-27, not yet tried in game** | Checked |
| 5 | Hair colour corrupts deity on other players' spawns | Spawn byte 153 is the high byte of the int16 deity at 152 (`0x4a39e3`) | Wrote hair colour there. **Fixed in [Server#161](https://github.com/proxeeus/Server/pull/161)** | Read |
| 6 | Character select can only pick slots 0-7 | `0x4310f2`, `0x4c22ba`; last selection clamped below 8 | Lists up to 10. The down arrow reaches the 9th and 10th, the buttons don't. Left as is: it is the client's limit, and an account can't create past it | Checked |
| 7 | A refused character delete leaves character select locked | `0x4d2f41` sets the lock `0x6b6490`; only a new character list (`0x4923c8`) or zone-unavailable clears it | A refused delete only got an ACK; now the list is sent again. **Fix written 2026-12-27, not yet tried in game** | Checked |
| 8 | Guild MOTD never shown as a MOTD | Inbound MOTD is `0x0422` (prints +0x24, colour 15); `0x0322` is client-to-server only (`0x4a54c8`) | Never sends `0x0422`; uses guild chat. Left as is: the packet does nothing but print the text | Checked |
| 9 | Tradeskill station window doesn't close when you walk away | `0x40c30a` closes on distance using the object id the server sent; `0x4176a0` echoes it on close | Sent object id 0. It closes past 20 units, the same distance you can click from (`0x4cba05`). **Fix written 2026-12-27, not yet tried in game** | Checked |
| 10 | 30th corpse item lands in the wrong place | The `0x5220` handler treats wire slot >= 30 as bag content | Handed out 1..30, now 0..29 (`zone/trilogy_loot.h`, test in `tests/trilogy_loot_test.h`). **Fix written 2026-12-27, not yet tried in game** | Checked |
| 11 | "Destroy one charge" deletes the whole item | `0x2c21` with to_slot -1 frees the item and never reads the count (`0x492102`) | Mapped a one-charge decrement onto it. **Fixed in [Server#126](https://github.com/proxeeus/Server/pull/126)** | Read |
| 12 | Bags and books in a player trade arrive as plain items | `0xdf20` kind byte: 0 item, 1 container, 2 book | Always sends 0 | Checked. **Fixed for the trade window** in Server#141; not yet tried in game |
| 13 | Possible duplicate self-entity at zone-in | Client takes its own entity id from ServerZoneEntry +132 | Not a bug. Leaves it 0, then appearance type 0x10 for spawn 0 gives the player their id (`0x4939eb`). That goes out before the player's own spawn packet, and the client drops a spawn whose id it knows (`0x49286e`) | Checked |
| 14 | GM full rez not applied | Resurrect +48: from 100 up, full health and mana; below, resurrection sickness (`0x495d83`) | Sent 0, so the client gave itself sickness after a GM resurrection. Now sends the spell's percentage, and the server restores fully for 994 Customer Service Resurrection too. **Fix written 2026-12-27, not yet tried in game** | Checked |
| 15 | Summoned-item queue is server-side only | The client keeps its own 36-slot list (`0x494884`) and only rejects duplicates | Still queues every item, on purpose: two of the same id can't be sent together. Its reading of the client's answers was wrong, see below | Checked |

## Network, login and world

| # | What | Client evidence | Server code | How sure |
|---|---|---|---|---|
| 16 | Fragmentation edge | Sender `0x4f3570` splits when opcode+payload > 512, into `(n+0x1ff)>>9` pieces | Split at payload >= 512, so 511 bytes went out as one 513-byte packet. Whether the client minded was never seen. Now cuts like the client (`common/patches/trilogy_net.h`). **Fix written 2026-12-27, not yet tried in game** | Checked |
| 17 | `0x08` header flag: the 2-byte ack is not skipped | `0x4f2990` treats 0x04 and 0x08 as separate ack forms; `0x4f60a0` writes 0x08 + 2 bytes | World and zone skipped nothing for 0x08, so the packet was misread. The client uses this form when it misses a packet but holds later ones; it confirms only that one packet, not all before it (`0x4f2cd0`). **Fix written 2026-12-27, not yet tried in game** | Checked |
| 18 | Login session id packet has fixed positions | `eqmain 0x10021c20` reads string, string, int32 back to back | Put the second string at byte 10, so it and the number were misread for most account numbers. The id itself was read fine up to 7 digits, and nothing visible came of the rest. **Fix written 2026-12-27, not yet tried in game** | Checked |
| 19 | Server list is a stream | `eqmain 0x1001f140`: count, then per server name, address, int8, int32, then trailer | Fixed struct; `showusercount`, `kunark`, `velious` are never read | Read |
| 20 | The 40-byte DES login block goes to the login server, not world | `eqmain 0x100217e0`; world `0x5818` is 196 plaintext bytes (`0x4e013c`) | `world/client.cpp`'s DES path and the size-40 signature assume world | Read |
| 21 | Packets the client never reads | EnterWorld ack `0x0180`, ClientError echo `0x4721`, SetAvatar `0x6f20`, GroupUpdate `0x2620` (the real one is `0x2640`): no handler in `0x496743` | Sent or defined anyway; harmless | Read |
| 22 | World echoes opcodes that don't exist | No `0x80a9`, `0xab00`-`0xad00` anywhere in the client | Echo case in `world/trilogy_world.cpp` ~466 | Read |

## Cursor, stacks and trade window

Added 2026-12-22 after a character lost 10 Flawless Diamonds. All read in the client (*checked*); the server side is in
[Server#141](https://github.com/proxeeus/Server/pull/141), with the rules in `zone/trilogy_cursor.h` and a test against a model of the client in
`tests/trilogy_cursor_test.h`. Seen in game on 2026-12-22 (Skyshrine): an item stuck on
the cursor came back to its bag at login, and a stack put back in its own slot and three splits kept every unit. **Not yet
tried in game:** merges, swaps, two purchases in a row, a cancelled trade, a trade between players.

| What the client does | What the server did |
|---|---|
| Lifting a stack and putting it back sends `{0, slot, 0}` for the slot it came from | Merged the row with itself, then deleted it. This destroyed 9 diamonds |
| `{0, 0, 0}` means a listed item was just pulled **onto** the cursor (`0x4dd0c2`) | Read it as "cursor emptied" and sent the next item |
| A second item of an id already held or listed is destroyed, answered `{0, -1, 0}` (`0x494884`) | Read it as the player destroying the held item. This lost 1 diamond |
| A merge sends the units moved; the rest **stays on the cursor** (`0x4a1c7c`). A swap leaves the displaced item there (`0x463651`) | Treated the cursor as empty, so the next drop was ignored or moved another row |
| Thrown weapons split straight from range to ammo, `{11, 21, n}` (`0x4b3a16`) | Moved the whole stack |
| An item in the trade window frees its old slot, and can be stacked, swapped or taken back (`0x457cd6`) | Left the row in the old slot; a second item in a trade slot replaced the first in the record |
| Any change to an offer clears both accept flags | Kept the earlier Give, and didn't show the partner what was taken back |

## A full bag on the cursor

Added 2026-12-27, all read in the client (*checked*). The server side is written, with a test against a model of the
client in `tests/trilogy_cursor_test.h`. **Not yet tried in game.**

An empty bag or a book sent as a plain item (`0x2178`) mostly worked: the client copies the same bytes and goes by the
kind byte at 129. What didn't work was a bag with something in it:

| What the client does (`0x4dd0c2`) | What the server did |
|---|---|
| Keeps a new item on a list until its next tick, then puts it on the cursor | Sent the contents right after the bag, for slots 330-339. With no bag on the cursor yet, `0x496213` refuses them |
| Empties a bag as it puts it on the cursor, then fills it from the same list: the bag has slot 10000 + key, each content 30000 + index * 100 + key | Sent the bag with slot 0, so nothing on the list could match. Now the contents go first, then the bag |
| Answers `{10000 + key, 0, 0}` for such a bag, not `{0, 0, 0}` | Now read as the same "item is on the cursor" |

`0x2178` also refuses ids below 1000 or above 32767 ("Got a bogus item"); `0x2179` and `0x217a` don't check the id.

## Disciplines

Added 2026-12-27, all read in the client (*checked*). The server sends the number of the running discipline (`0x21f2`,
the same number `/discipline` sends) and 0 when it ends. **Not yet tried in game.** The client uses it for:

| Discipline | What the client does | Server |
|---|---|---|
| Resistant (30) | Adds 3 to each resist, 4 from level 35, 5 from 41, up to 10 at 50 (`0x41a7a0` and four like it) | Spell 4585 gives up to 20. **Differs, not changed** |
| Puretone (29) | A bard needs no instrument (`0x423edb`); Denon's Desperate Dirge does 1.2 times the damage | Asked for the instrument anyway; now it doesn't |
| Unholy Aura (26) | The next Harm Touch does 1.5 times the damage (`0x420505`) | Same: spell 4520, 50%, one use |

## Bolt spells

Added 2026-12-27, all read in the client (*checked*), and the fire bolt was seen in game the same day; the ice one is **not yet tried**. The client has a real bolt: projectile
type 9 with the spell id in the packet (`0x2045` -> `0x4ac67c`). The server sent an arrow with spell id 0.

- **Trail:** the flight stage of the spell's record in `spells.eff` (`0x4ad1a4`). Record 0 (fire) for Lightning Bolt and
  every fire bolt, 23 (ice) for Frost Bolt. Lightning Bolt with a fire trail is how the 2001 files have it.
- **Model:** `PLAYER_1`, in all 121 zone files, with nothing to see. Without it the client draws `IT63` instead.
- **Flight:** speed 1.5, the server's own default, from half the caster's height, homing like an arrow (`0x4ad574`).
- **Gesture:** the client makes the caster's gesture (44) from this packet, so the server's own one is not sent as well.
- **Not in the 2001 client:** Ball of Lava (3005) and Firebolt of Tallon (3318). They borrow Lava Bolt's look.

## Small leftovers

Added 2026-12-27, all read in the client (*checked*), **not yet tried in game**.

| What | Client | Before, and now |
|---|---|---|
| Burning, drowning, falling, traps, seen by others | Text for types 250 to 253 in the damage packet `0x2058` (`0x4c5e50`): "X was injured by falling.", "X was skewered by a spear." It reads no `0x201e` | The server passed on `0x201e`. Now it sends `0x2058` to those nearby |
| What killed them | "X has burned / choked / fallen to death" goes by the type byte in the death packet `0x204a` (`0x4c555f`) | The type was lost, so others read "X died." or "X has been slain". Now it is kept |
| /kick | `0x206d`: "Thou hast been expelled by the gods", then it closes the connection | Never sent. Now it is, for /kick, `#kick` and kicks from another zone |
| /kill on a player | `0x206c`: "X HAS BEEN STRUCK DOWN BY THE GODS". Only the death packet really kills | Never sent, and a player in another zone wasn't killed at all. Now both work |
| PvP question | `0x21cf`, empty: opens the question for 20 seconds; Yes sends `0x21cf` back, No sends nothing | A quest switched PvP on without asking. Now the client asks first. `#set pvp` doesn't ask |
| Sky | `0x21e2` {u32 sky type, 8 at most} | `#set zone sky` showed nothing. Now it does, also for players who zone in later |

Not needed:

- **Corpse "freshening" (`0x2106`):** spell effect 72. No spell has it, in the client's `spdat.eff` or in `spells_new`.
- **Weapon lost to a disarm (`0x21b2`):** only follows `0x20aa`, which the server never sends.
- **"The door says" (`0x2116`):** nothing on the server speaks as a door.

## World objects

Added 2026-12-27, read in the client, its zone files and the live database (*checked*). No code was needed.

- **Placed objects (`0x20f6`, `0x4b00af`):** a model at a spot, with a size from 0.1 to 10. A door packet does the same
  without the size. The zone files place 94 ladders and all the grass themselves. The only props with a size of their own
  that the client has are five crates in Kerra Isle, next to a door to `tutorialb`, a zone from years after 2001.
- **Numbered keys (`0x210f`, `0x2115`):** the server can stamp a number on a key (item type 39), and the client sends it
  when that key is used on a door of type 56. No door or item of ours works that way.
- **Changing a door's number (`0x2122`):** a respawned door (`0x2095`) carries it already.
- **All doors in one packet (`0x21f7`):** the same as one packet per door.
- **Ambient effects (door type 53):** the packets were right, the data isn't. 726 of 733 had no effect number; 53 were restored
  for Stonebrunt and the Plane of Growth, 690 are still blank (see `audit/ambient_effects/`).

## GM tools

Added 2026-12-27, read in the client (*checked*). Written, not yet tried in game.

- **Mute, no attack, snoop:** the client has a switch for each (`0x2079`, `0x2078`, `0x207a`) but no command to start one.
  New: `#set mute`, `#set no_attack` (kept across zones and logins, and enforced by the server as well) and `#snoop`
  (until one of the two leaves the zone).
- **Popups (server fault):** `#show stats`, `#show skills` and about 35 other places, some bot commands among them, answer
  in a popup window. This client has none, so nothing showed. They now come as chat lines.
- **`#show inventory` and `#emptyinventory` (server fault):** they read the server's own copy of the bags, which goes stale
  as you move things. It is now read again first. A wipe also left the range and ammo items on screen.
- **Bank deletes (server fault):** the client can only delete worn and carried slots (`0x492102`, `0x491dd7`). For a bank
  slot it follows a pointer from an unrelated part of the profile and could crash. Those are no longer sent. A wipe
  uses the client's own bank packet instead (`0x21b4`: every item with a given number; 0 for bags and for whatever was in
  the bank at zone-in).
- **Soulmarks:** praises and warnings a GM keeps about a player. `/praise <name> <PID> <text>`, `/warn <name> <PID> <text>`,
  and `/inquire <name> <PID>` opens them in the guide screen, where a type set to NULL deletes one. The name is enough; the
  PID can be anything. They belong to the account, 12 at most, and are kept in a data bucket. GM status as for petitions.

## Guild wars

Added 2026-12-27, read in the client (*checked*). Written, not yet tried in game.

- **How it goes:** a guild leader types `/guildwar <name> <days>` or targets the other leader. A box opens on the other
  side for ten seconds. On Yes both guilds are at war for that many days, 14 at most, and it ends by itself. `/guildpeace`
  works the same way and ends it early. Both leaders have to be in the same zone.
- **The rule for fighting:** for a weapon swing, `0x4b2561` allows any two players who are both in a guild, and leaves it to
  the server to refuse. For a harmful spell it still wants PvP on both sides, or a duel. So a war is fought with weapons and
  pets only, and the server refuses spells too, or the two sides would disagree about what landed.
- **No war list:** the client keeps none. Typing `/guildwar` with no name and no target lists your guild's wars, which is
  our own addition.
- **Bots** never attack players, war or not.
- **Kept in:** a data bucket per war, `guild_war_<id>_<id>`, that expires by itself. Every zone hears of a change.
- **Guild 512 and up** can't ask: the box looks the guild's name up in a table of 512 without checking.

## Struct sizes that differ (mostly harmless)
ClientZoneEntry: the client sends 36 bytes, the struct is 34. NameApproval: 40 vs 38. ClickObjectAck: 20 vs 22.
ClassTrainEnd: the client sends 8 bytes, the server reads the low word. EnterWorld: strlen+1, not 30. CharacterSelect:
the client copies 1172 of 1248 bytes. Spawn delta bitfield: 11/11/10 bits (server sends zeros). TeleportPC: heading
stored raw if below 513 (not halved); no zero-z special case; an empty zone name is ignored. Consume: right-click sends
999, not 222. Merchant list: the client stores with no bounds check (`0x4937c3`), so the server's cap is what protects it.

## Comments that were wrong, code was already right
Character create is sent on its own (`0x2049`, 8100 bytes, `0x4d1166`). The LFG packet is {spawn id, value}
(`0x49602c`). A login-server fatal error doesn't disconnect the client. Guild MOTD `0x0422` has a client handler. The
"Instill Doubt" opcode `0x9c21` is the client's Intimidation send (`0x41d790`). `0x4121` is the client asking about
a spawn id it doesn't know, not an ack. The login guild poll (`0x4d5d0f`) fires only when the spawn has a guild.

## Also seen
- The client does its own zone lines: `0x41496f` parses zone-line regions from the zone file and asks to zone
  (`0x20a3`) by itself, alongside the server's `trilogy_zone_points` checks. May matter for double zoning.
- The XP table matches the client exactly (`0x4807fc` / `0x480391`), except the server's 3.1 at level 61+.
- The Verant DES key and the packet CRC table match the client byte for byte.

## Left as they were (your call)
- **Data imported from EQClassic** (comments describing where rows came from): zone points and start zones in
  `zone/zone.h`, `zone/zone.cpp`, `zone/zonedb.h`, `common/repositories/base/base_trilogy_zone_points_repository.h`,
  `zone/gm_commands/fixzone*.cpp`, `zone/trilogy_client.cpp/.h`, `utils/sql/trilogy_start_zones_fix.sql` and three
  `utils/sql/git/optional/*trilogy*` files; the NewZone byte table in `zone/trilogy_zone.cpp` ~7389.
- **Not comments, so not changed:** rule descriptions in `common/ruletypes.h` (TrilogyEraRegen, TrilogyZoneSpawnsSplit,
  EraResistModel); the field `m_trilogy_use_eqclassic_dest`; log strings in `zone/zoning.cpp` and
  `zone/trilogy_zone.cpp`; the message in `#fixzoneheading`; two `static_assert` messages in `trilogy_structs.h`; the
  generated-SQL text in `2026_10_25_trilogy_spells_from_spdat.pl` (running it again would put the old wording back
  into the `.sql`).
