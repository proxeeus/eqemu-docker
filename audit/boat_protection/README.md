# Boat protection

**Status: applied to the live DB 2026-12-27 (25 of 25 boats), untested in game.** `protect.sql` makes the ferries immune to attacks, `rollback.sql` undoes it.

## Why

Most ferry NPCs can be attacked. A killed or angry boat leaves its path, and its route can stop until all zones restart.
Sabrina, the skiff in Erudin, has 17 hit points.

## What changes

`special_abilities` of 25 boat NPCs, nothing else: no path, script, spawn, speed or look.
They get what the Overthere ferry (Bloated Belly) has already: 19, 20, 24 and 35.
Not in the list because they have 24 and 35 already: Sea King in Erudin (24301), Barrel Barge in Oasis (37070), Bloated Belly in Overthere (93176).
Rowboats you steer yourself are not included.

## Do not make them untargetable with a body type

The 2001 client treats every body type above 64 (66 and 67 included) as "cannot be clicked", but it also hides the model and gives
it no collision (`0x40f731`, `0x410c80`). A ferry would be invisible and you would fall through the deck.
Body type 11 is ignored by the client, so you could still click the ship. The `untargetable` column is not sent to this client.

## After running it

Restart all zones together (`./eqctl mode ships`), not one by one: a single restarted zone can lose or double a ship.
Not tried in game yet.
