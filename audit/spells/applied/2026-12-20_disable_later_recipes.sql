-- Spell audit: later-era items that can still be had, switched off where the data allows (2026-12-20).
-- Backups: bak_tradeskill_recipe_20261220_lateritems, bak_starting_items_20261220_lateritems.
-- 66 enabled recipes whose product is a later-era item (later research scrolls, rogue poisons, potions, Lake Rathe casks).
-- Undo: UPDATE tradeskill_recipe SET enabled = 1 WHERE id IN (1,21,22,65,238,239,277,278,279,373,374,375,424,425,426,427,431,432,1156,1157,1158,1159,1160,1161,1162,1415,1416,1417,1418,1419,1420,1421,1468,2796,2907,2908,2909,2913,2914,2915,2918,2919,2920,2921,2922,2923,2943,2944,2945,2961,2962,2963,2972,2973,2974,3030,3031,3032,6764,8561,8669,9132,9218,9223,9256,9259);
UPDATE tradeskill_recipe SET enabled = 0 WHERE id IN (1,21,22,65,238,239,277,278,279,373,374,375,424,425,426,427,431,432,1156,1157,1158,1159,1160,1161,1162,1415,1416,1417,1418,1419,1420,1421,1468,2796,2907,2908,2909,2913,2914,2915,2918,2919,2920,2921,2922,2923,2943,2944,2945,2961,2962,2963,2972,2973,2974,3030,3031,3032,6764,8561,8669,9132,9218,9223,9256,9259);
-- Tome of Corroded Axe (59892), a Berserker tome, as a starting item. Undo: INSERT INTO starting_items SELECT * FROM bak_starting_items_20261220_lateritems;
DELETE FROM starting_items WHERE item_id = 59892;
