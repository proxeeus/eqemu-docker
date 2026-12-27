# Plan: boats, and what the client has to do with them

Written 2026-12-27. **Status: read only. Nothing is changed and nothing was tried in game.** It assumes the ferry zones
run all the time (`EQ_MODE` = `ships`, `kunark`, `velious` or `full`).

## The short answer

**The server moves the boats. The client only decides where you stand on one.** Our server already takes you from zone
to zone without the client's help. So boats are not missing, as the client support list said. What is missing is a nicer
version of the crossing that the 2001 client knows and we don't use.

## Who does what

| | Server | Client |
|---|---|---|
| Sail the route, stop at docks | **all of it** (scripts and path grids) | draws the boat where the server says |
| Keep you on the moving deck | nothing | **all of it**: it moves you along with the boat |
| Tell the server you stepped on or off | only writes it in the log | sends the boat's name (`0x21bb`, `0x21bc`) |
| Make the boat appear in the next zone | **all of it** | nothing |
| Take you to the next zone | **does it its own way today** | has its own way, never used |

## How a crossing works today

1. The boat nears the end of its route and signals the next zone. A second boat appears there and waits.
2. The first boat passes an invisible NPC. Everybody within about 100 units is teleported to one fixed spot in the next zone.
3. That spot is where the second boat is waiting, so you should land on its deck.
4. The first boat disappears.

I compared each landing spot with the place where the new boat waits:

| Crossing | Landing spot to boat | Boat waits |
|---|---|---|
| Freeport, Ocean of Tears, Butcherblock (4 crossings) | on it, 42 units along the hull at Butcherblock | 100 to 200 s |
| Erudin, Erud's Crossing, Qeynos (4) | on it | 100 s; at Erudin until its script starts it |
| Butcherblock, Timorous Deep (2) | on one of the four skiffs | 100 to 120 s; not checked at Butcherblock |
| **Timorous Deep, Firiona Vie (2)** | **about 95 units away, both ways** | 100 to 120 s |
| Timorous Deep, Overthere (2) | on it | 80 s; not checked at Overthere |
| Timorous Deep, Oasis (2) | on it | 60 s |
| North Ro, Iceclad (2) | on it | 60 to 75 s |

This is only the horizontal distance. Whether 95 units is still on the deck of the Maiden's Voyage needs a look in game.

## What the client's own way would add

When you zone while standing on a boat, the client can remember the boat's name and your exact spot on the deck. In the
next zone it looks for a boat with that name and puts you back on that spot.

| | Today | With the client's way |
|---|---|---|
| Where you land | one fixed spot for everybody | the spot where you stood |
| The boat isn't there yet | you fall in the water | the client asks for it and waits up to 60 s |
| The boat has already left | you fall in the water | you are put on it, if it is still in the zone |
| You camp on a moving boat | you should come back in the open sea (not tried) | you come back on the boat |

## The plan

### Stage 1: ride them (you, no code)

Take each ferry once in each direction, starting with **Timorous Deep to Firiona Vie**. Note where you land: deck or water.
Do one trip with bots. The bot code has nothing about boats, so I don't know whether they stay on deck, or where they
land. This is the most likely problem.

### Stage 2: fix what the rides show (small)

- Move a bad landing spot. That is one line in one script.
- If bots fall off: keep them with you while you are on a boat, and put them beside you after the crossing.

**Stop here if the rides are fine.** You then have working ferries.

### Stage 3: the client's own way (medium, optional)

1. **Remember** the boat and your spot on it. The client keeps both in the character data. First check that it sends them
   to us before it zones.
2. **Send** `0x20a2` (boat name, next zone) to players on the boat, instead of the teleport. Swimmers near the boat keep
   the teleport.
3. **Give back** the boat's name and your spot in the character data when you arrive. We send that name empty today.
4. **Answer** `0x400e`, the client's question "where is my boat?".
5. **Fall back** to today's landing spot whenever the boat isn't found, so it can never be worse than now.

Known traps:

- The boat must have the same name on both sides. The client ignores digits and `#`, so `#Villa_del_Ojo1` and
  `#Villa_del_Ojo3` match. But the ship is `Sea_King` in Erud's Crossing and `Golden_Maiden` in Qeynos, and the skiffs in
  Butcherblock and Timorous Deep have different names too.
- With a name in the character data and no boat in the zone, loading hangs for up to 60 seconds. So the server must check
  for the boat before it sends the name.
- The server must work out your real position from your spot on the deck, or it thinks you are somewhere else.

### Stage 4: camping on a boat (small, after stage 3)

The same data, used at login. If the boat isn't in the zone, you get a safe landing spot instead of the open sea.

## What stays as it is

- **No boat path grid is changed, in any zone.** All of this is scripts and server code.
- Routes, timetables and stops stay the same.
- Rowboats you steer yourself already work through their own code and are not part of this.

## Needed: the ferry zones must be running

A signal to a zone that isn't running is lost, and then no boat appears there. `light` starts zones only when somebody
enters, so ferries can't work in it. `.env` says `EQ_MODE=light` today. `ships` is the smallest mode that runs all 12
ferry zones.

## Recommendation

Do stage 1 before any code. Stage 3 is worth it only if you want to keep your place on deck or camp at sea.

## Where this comes from

- Client: deck movement `0x4e0fc7` / `0x4e1109`, saving the spot `0x4c71a3`, finding the boat again `0x4d5d0f`, asking
  and waiting `0x4d5968`, name matching `0x4d024e` and `0x4b146a`, the server's order to zone `0x496743` case `0x20a2`.
- Server: `ZN_OP_BoardBoat` and `ZN_OP_LeaveBoat` in `zone/trilogy_zone.cpp`; the boat name field is kept empty, see
  `PlayerProfile_Struct` in `common/patches/trilogy_structs.h`.
- Scripts: the boats, `Boat_Watcher` and `Zoner` NPCs in the 12 ferry zones of `content/quests`.
- Stops and spots: database copy of 2026-12-26.
