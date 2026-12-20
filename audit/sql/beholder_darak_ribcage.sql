-- The Bones of Darak Lightforge, finding beholder-192bbe: the Dusty Ribcage (6705) is not lore. Run on the live database on 2026-12-20.
--
-- The other seven pieces (6700-6704, 6706, 6707) and the casket have loregroup -1; only the ribcage has 0. The wiki
-- lists it as a lore item, and in the P2002 dump all eight pieces carry the legacy '*' lore marker, the ribcage
-- too ('*Ribcage Of Darak Lightforge').
--
-- loregroup -1 is a plain Lore item: LoreFlag = loregroup != 0 (common/shareddb.cpp:1116), a second copy of the
-- same id is refused (zone/trilogy_client.cpp:300), and the client shows the Lore tag from the '*' the server puts
-- in front of the lore text (zone/trilogy_zone.cpp:5075).
--
-- Afterwards: ./eqctl shared-memory (reloads the items and restarts the zones). Ribcages that players already
-- have become lore too.

UPDATE items SET loregroup = -1 WHERE id = 6705 AND loregroup = 0;
