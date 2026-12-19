-- Telescope Lenses (akanon), finding akanon-1f710a. Run on the live database on 2026-12-19 (new loottable 88451,
-- new lootdrop 89467).
--
-- Afterwards: zones load loot when they boot (server/zone/zone_loot.cpp:8). freporte was not booted when this ran.
-- A Zenita already up keeps the loot she spawned with (none) until she respawns.
--
-- akanon-1f710a: Zenita D`Rin offers to [fight] for Phiz's lens and attacks (content/quests/freporte/Zenita_D-Rin.lua:12-14),
-- but neither version of her (npc_types 10113, 10153; loottable_id 0 in both, one at a time on spawn2 6967 in freporte)
-- has a loot table, so killing her gives nothing. The wiki (Telescope_Lenses) says killing her gives the lens; P2002
-- has her always drop it (lootdrop '87846_Zenita_DRin_', 13279 at chance 100).
--
--   new loottable 'Zenita_DRin'      : no coin
--   new lootdrop  'Zenita_DRin_Lens' : Telescope Lens 13279 alone, chance 100, probability 100, mindrop 1
--
-- 13279 is LORE and NODROP, so a player can't hold two. Run it once: a second run makes a second table and
-- points both Zenitas at it.

INSERT INTO loottable (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion)
VALUES ('Zenita_DRin', 0, 0, 0, 0, -1, -1);
SET @lt = LAST_INSERT_ID();

INSERT INTO lootdrop (name, min_expansion, max_expansion) VALUES ('Zenita_DRin_Lens', -1, -1);
SET @ld = LAST_INSERT_ID();

INSERT INTO lootdrop_entries
  (lootdrop_id, item_id, item_charges, equip_item, chance, disabled_chance, trivial_min_level, trivial_max_level,
   multiplier, npc_min_level, npc_max_level, min_expansion, max_expansion)
VALUES (@ld, 13279, 1, 0, 100, 0, 0, 0, 1, 0, 0, -1, -1);

INSERT INTO loottable_entries (loottable_id, lootdrop_id, multiplier, droplimit, mindrop, probability)
VALUES (@lt, @ld, 1, 1, 1, 100);

UPDATE npc_types SET loottable_id = @lt WHERE id IN (10113, 10153) AND loottable_id = 0;

-- Check: both Zenitas on the new table, which holds only 13279.
SELECT n.id, n.name, n.loottable_id, lde.item_id, lde.chance, lte.probability, lte.mindrop
FROM npc_types n
JOIN loottable_entries lte ON lte.loottable_id = n.loottable_id
JOIN lootdrop_entries lde ON lde.lootdrop_id = lte.lootdrop_id
WHERE n.id IN (10113, 10153);
