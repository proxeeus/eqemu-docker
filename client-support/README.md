# Trilogy client support: where the server stands

2026-12-19. Server: [proxeeus/Server](https://github.com/proxeeus/Server) `master` (`936cefe58`); the comment re-sourcing
is [proxeeus/Server#121](https://github.com/proxeeus/Server/pull/121). Client: the
decompiled Trilogy client (`eqgame.exe` and `eqmain.dll`, built 21 Aug 2001). This is the only source used for the
client; no other emulator was consulted.

**What this measures.** The protocol: every packet the client can send or receive, and whether the server handles or
sends it. It does not measure game mechanics (see [class-mechanics-assessment.md](../class-mechanics-assessment.md))
or quest content (see [audit/](../audit/README.md)). Everything here comes from reading code on both sides. Nothing
was tried in game.

**Files.**
- [opcodes.tsv](opcodes.tsv): one row per client opcode (325). Columns: client constant, server notation
  (byte-swapped), feature, what the client does with it (with addresses), server inbound status, server outbound
  status, mismatches, evidence (file:line on both sides).
- [opcode_index.txt](opcode_index.txt): every opcode the client handles or sends, with how the dispatcher reaches it
  (explicit compare, or `jt[N]` through the byte table at `0x49dca9 + opcode`) and the functions that send it. The
  client binary doesn't change, so this stays valid.
- [tools/comments_only_check.py](tools/comments_only_check.py): confirms an edit touched comments only.
- [findings.md](findings.md): 47 places where the server's code and the client disagree, found while checking the
  server's comments against the client. Several overlap with the gaps below.

## Summary

| | Count |
|---|---|
| Opcodes in the client (handled by its dispatcher `0x496743`, or sent through `0x4e1c45`) | 325 |
| Opcodes the client **sends** | 197 |
| ... handled by the server | 160 (81%; was 150 on 2026-12-19) |
| ... deliberately ignored (acked or logged) | 9 |
| ... not handled (fall to the UNHANDLED logger) | 28, each with its reason in the list |
| Opcodes the client **can receive** | 225 |
| ... sent by the server | 154 (68%; was 124 on 2026-12-19) |
| ... never sent | 71 |

The raw percentages undersell it. Of the 138 gaps on 2026-12-19 (37 unhandled + 101 never sent):

- **~50 are GM and staff tools**: the GM console, soulmarks, freeze/mute, inventory view and wipe, set level, stats.
- **~25 are covered another way**: the server reaches the same result with a different packet. Examples: text
  instead of the client's own result message, one door per packet instead of the bulk door list, guild chat
  instead of the guild MOTD packet.
- **~15 are harmless to ignore**: anti-tamper samples, profile uploads (the server owns the profile), debug-log-only
  messages, a dead 8-slot exchange window, and a built-in login that eqmain replaces.
- **~45 are real gaps or mismatches a player can run into.** They are listed below.

**Verdict.** The everyday game is complete at the packet level, along with most of the extras: login, character
select, zoning, movement, chat and socials, combat, skills, spells and buffs, inventory, loot, merchants, bank,
tradeskills, groups, petitions, duels and corpses all have handlers on both sides. What's missing is mostly:

- **A handful of skill and trade replies.**
- **Keeping your place on deck when a boat crosses zones.** The crossing itself works by script.

Fidelity issues, where both sides handle a packet but disagree on it, are tracked in [findings.md](findings.md).

## Status by feature

Legend: **Complete**: everything the client does has a server side. **Works**: playable, with the gaps listed.
**Partial**: core missing pieces. **Missing**: no server side.

| Feature | Status | Gaps (client opcode) |
|---|---|---|
| Login, server select | Works | The session id packet is read correctly for any account number: *written 2026-12-27, not yet tried in game* (finding 18). Server list fields `showusercount`, `kunark` and `velious` are never read by the client (finding 19). The long-name world login variant `0x20fd` is not handled. |
| Character select | Works | Eight buttons, the client's own limit (finding 6). A refused delete leaving the screen locked: *fix written 2026-12-27, not yet tried in game* (finding 7). |
| Zone-in, session | Works | Ferries cross zones through scripts that teleport the passengers; the client's own way (`0x20a2`, `0x400e`), which keeps your place on deck, is not used (see [boats-plan.md](../boats-plan.md)). The client's own despawn notice `0x202b` is unhandled. |
| Movement | Works | A player who falls under the world is put back on the zone's safe point by the client itself; the server only logs the report (`0x2024`). That safe point had X and Y swapped: *fix written 2026-12-27, not yet tried in game* (finding 4). |
| Spawns, appearance | Works | Hair colour in the deity on other players' spawns: *fixed in [Server#161](https://github.com/proxeeus/Server/pull/161)* (finding 5). |
| Chat, socials, /who, LFG | Complete | The party-tell form `0x2017` and multi-line text `0x2014` are unused; the server sends ordinary channel messages instead. |
| Combat | Works | Others see the server's own arrow for each shot; the client never sends one online, so there is nothing to relay. Thrown weapons flew like arrows with a bow shot: *written 2026-12-27, not yet tried in game*. Bolt spells flew as an item or an arrow instead of the client's own fire or ice bolt: *fixed in [Server#171](https://github.com/proxeeus/Server/pull/171), the fire bolt seen in game 2026-12-27, the ice one not yet tried*. Others now see a player burn, drown, fall or step in a trap, and what killed them; it went out on an opcode no client reads: *written 2026-12-27, not yet tried in game* (see "Small leftovers" in findings.md). |
| Skills | Works | Apply Poison result: *fixed in [Server#122](https://github.com/proxeeus/Server/pull/122)*. Sense Traps uses the client's own packet (`0x21f4`) instead of a teleport on the spot: *written 2026-12-27, not yet tried in game*. Disarm-trap and pick-lock success are sent as text, so `0x214b` isn't needed. Disarm and Feign Death results come as substitute text; the client's own disarm packet (`0x20aa`) stays unsent on purpose, because it can make the client drop the weapon (`0x21b2`) while the server keeps it. The active discipline (`0x21f2`) is sent, so the client shows Resistant's resists and lets a bard sing without the instrument during Puretone: *written 2026-12-27, not yet tried in game* (see "Disciplines" in findings.md). |
| Spells, buffs | Works | Missing-reagent names (`0x212f`) are answered: *written 2026-12-27, not yet tried in game*. The corpse effect `0x2106` isn't needed: no spell has it. The client's own interrupt text (`0x21d3` inbound) isn't needed: the server sends those lines itself. The one it missed, "X's song ends." when a bard stops a song: *written 2026-12-27, not yet tried in game*. |
| Inventory, items | Works | Cursor, stacks and swaps now follow the client's own rules ([Server#141](https://github.com/proxeeus/Server/pull/141); stack splits and login recovery seen working in game, merges and swaps not tried; see "Cursor, stacks and trade window" in findings.md). Bags and books have their own packets on the cursor (`0x2179`, `0x217a`) and in corpse loot (`0x2053`, `0x2056`), and a full bag keeps its contents on the cursor: *written 2026-12-27, not yet tried in game* (see "A full bag on the cursor" in findings.md). Into an inventory slot they still go as `0x3120`, which copies the same bytes. "Destroy one charge" deleting the whole item: *fixed in [Server#126](https://github.com/proxeeus/Server/pull/126)* (finding 11). Item-action acks `0x205e`, `0x207e`, `0x207f` aren't needed: every request that waits has its own reply. |
| Loot, corpses | Works | The 30th corpse item filed as bag contents: *fix written 2026-12-27, not yet tried in game* (finding 10). Bags and books: see the row above. A full bag is always looted straight into the inventory, even when the player asked for the cursor; that workaround can go once the cursor is confirmed in game. |
| Trade | Works | The client's item gift (`0x203c`-`0x203f`) isn't needed: no player action starts it, only a spell effect no spell has (finding 2). In [Server#141](https://github.com/proxeeus/Server/pull/141), not yet tried in game: the partner-accepted flag `0x20da` carries its byte, bags and books in the window have their own kind, items and coin taken back are shown to the partner, and any change to an offer cancels an earlier Give. |
| Merchant | Complete | The client has no bounds check on the list (`0x4937c3`), so the server's 30-item cap is what keeps it safe. |
| Bank | Complete | `#emptyinventory` clears the bank on screen too (`0x21b4`): *written 2026-12-27, not yet tried in game*. The coin version `0x21b5` isn't needed. |
| Tradeskills | Works | The station window not closing when you walk away: *fix written 2026-12-27, not yet tried in game* (finding 9). A book in a world container has its own packet (`0x20fc`) since 2026-12-27, not yet tried in game. |
| Money | Works | Coin taken by the server now shows at once, with the purchase sound: signed `0x213d` amounts plus `0x2048` ([Server#141](https://github.com/proxeeus/Server/pull/141)). The "set purse" packet `0x21f9` stays unused: it doesn't redraw the purse. Coin looted from a corpse is no longer added to the display twice (same pull request). The split share `0x219a` and the coin gift `0x203f` are unused. |
| Groups | Works | Leader change no longer drops the new leader from the window: *fixed in [Server#122](https://github.com/proxeeus/Server/pull/122)* (text line instead; the client's own leader name can't be moved, so the new leader's client still treats itself as a member for `/invite` and `/disband`). |
| Guilds | Works | Guild wars and peace (`0x216f`, `0x2191`, `0x2193`, `0x2194`): *written 2026-12-27, not yet tried in game* (see "Guild wars" in findings.md). The guild MOTD goes out as guild chat; its own packet `0x2204` only prints the same text in another colour, so it isn't needed. The guild creation result `0x212b` and the member lookup `0x211e` aren't needed: `#guild create` and the client's own `/guildstatus` say the same. |
| PvP | Works | The client's own "ARE YOU SURE" (`0x21cf`) opens when a quest offers PvP: *written 2026-12-27, not yet tried in game*. |
| Doors, world objects | Works | Placed world objects (`0x20f6`) aren't needed: the client's zone files hold their own ladders and grass, and nothing of the era needs more (see "World objects" in findings.md). Ambient effects work, but most of their numbers are blank in the database: [audit/ambient_effects](../audit/ambient_effects/README.md). "The door says" text `0x2116` isn't needed: nothing on the server speaks as a door. The numbered-key click (`0x210f`) isn't needed: no such lock or key exists. |
| Weather, sky | Works | `#set zone sky` changes the sky at once (`0x21e2`): *written 2026-12-27, not yet tried in game*. The client has no `/rain` or `/snow` command, so `0x218a` is never sent; a GM uses `#set weather`. Its snow showed as rain, and clearing it left the snow on: *written 2026-12-27, not yet tried in game*. |
| Petitions | Complete | Soulmarks (`0x21d0`-`0x21d2`), a GM's praises and warnings about a player: *written 2026-12-27, not yet tried in game*. |
| GM tools | Works | Handled: /goto, /summon, /zone, /find, /kill, /kick, /becomenpc, /name, /emotezone, /delcorpse, /toggletell, /hideme, corpse search. The victim's own message for kill and kick, and /kill on a player in another zone: *written 2026-12-27, not yet tried in game*. `#set mute`, `#set no_attack`, `#snoop`, and `#show skills` through the client's own list: *written 2026-12-27, not yet tried in game*. Freeze, set level, inventory view and the result lines are covered by `#` commands; the client's own level dialog can never open. Name approval isn't needed. See "GM tools" in findings.md. |
| Network layer | Works | Packets are cut at the same size as the client's, and its second ack form (`0x08`) is skipped properly: *written 2026-12-27, not yet tried in game* (findings 16-17). |

## What would matter most to a player

| # | Gap | Where to look |
|---|---|---|
| 1 | ~~Group leader change removes the new leader from the group window~~ | fixed in Server#122 |
| 2 | ~~Apply Poison never confirmed~~ | fixed in Server#122 |
| 3 | ~~Bags and books delivered as plain items, full bags empty on the cursor~~ | trade window fixed in Server#141; cursor and loot written 2026-12-27, not yet tried in game |
| 4 | ~~Trade accept flag sent in a 0-byte packet~~ | fixed in Server#141 |
| 5 | ~~Give-by-hand item gift missing~~ | not a gap: nothing a player does starts it (finding 2) |
| 6 | ~~Bind point written into the slot the client ignores; zone safe point X/Y~~ | written 2026-12-27, not yet tried in game (findings 3-4) |
| 7 | ~~Hair colour corrupting deity on spawns~~ | fixed in Server#161 |
| 8 | ~~Coin taken by the server not shown until relog~~ | fixed in Server#141 |
| 9 | ~~Falling through the world lands in the wrong place~~ | same fix as the safe point, written 2026-12-27, not yet tried in game |
| 10 | ~~Projectiles not shown to others~~ | not a gap, the server draws them; the look of thrown weapons written 2026-12-27, not yet tried in game |
| 11 | ~~Character select locks after a refused delete~~ | written 2026-12-27, not yet tried in game (finding 7); the 8 buttons are the client's |
| 12 | ~~Guild war/peace~~ | written 2026-12-27, not yet tried in game |
| 13 | Keeping your place on deck when a boat crosses zones | `0x20a2`, `0x400e`; set aside by choice 2026-12-27 (too risky for the gain). The crossing itself works by script. See [boats-plan.md](../boats-plan.md) |
| 14 | ~~Sense Traps direction, missing-reagent names, station window on walk-away~~ | written 2026-12-27, not yet tried in game |

## Confidence
Rows marked *checked* were read in the client and the server by me. Everything else is one careful reading of both
sides (the evidence column in `opcodes.tsv` gives the addresses and lines), and the gaps that two readers found
independently are noted in findings.md. The client's opcode list was built from its dispatcher and its send routine.
A few sends whose arguments Ghidra lost were recovered from the disassembly (door click, /assist). An opcode sent
only through a path neither of those shows could still be missing from the list.
