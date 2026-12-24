-- Applied 2026-12-24: era items whose click or proc used a later copy of a spell the client has.
-- Old rows: bak_items_20261224_spellaudit. Each UPDATE only touches a row that still has the old spell.
-- Undo: UPDATE items i JOIN bak_items_20261224_spellaudit b ON b.id = i.id
--       SET i.clickeffect = b.clickeffect, i.proceffect = b.proceffect;

CREATE TABLE bak_items_20261224_spellaudit AS SELECT * FROM items WHERE id IN (10379, 10405, 3551, 3554, 6623, 6683, 7237);

START TRANSACTION;
UPDATE items SET clickeffect = 658 WHERE id = 10379 AND clickeffect = 6863;  -- item Wand of Ice: Ice Shock 6863 -> 658
UPDATE items SET clickeffect = 970 WHERE id = 10405 AND clickeffect = 2894;  -- item Summoned: Ring of Levitation: Levitation 2894 -> 970
UPDATE items SET proceffect = 657 WHERE id = 3551 AND proceffect = 6862;  -- item Flameweaver: Flame Shock 6862 -> 657
UPDATE items SET proceffect = 113 WHERE id = 3554 AND proceffect = 6844;  -- item Runebladed Sword of Night: Shock of Spikes 6844 -> 113
UPDATE items SET proceffect = 445 WHERE id = 6623 AND proceffect = 6853;  -- item Deadwood Stave: Lifedraw 6853 -> 445
UPDATE items SET clickeffect = 69 WHERE id = 6683 AND clickeffect = 6842;  -- item Burnt Wood Staff: Cinder Bolt 6842 -> 69
UPDATE items SET proceffect = 656 WHERE id = 7237 AND proceffect = 6861;  -- item Icy Blade: Shock of Ice 6861 -> 656
COMMIT;
