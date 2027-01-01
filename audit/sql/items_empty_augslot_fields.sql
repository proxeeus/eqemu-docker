-- RUN on the live database 2027-01-01.
-- The server didn't start on 2027-01-01: shared_memory stopped with "basic_string: construction from null is not valid".
-- Cause: five quest items added on 2026-12-31 (7114, 13362, 13363, 14101, 18888) have NULL in augslot1visible to augslot5visible. These columns
-- have no default, and the item loader can't read NULL. All other items have 0 or 1; new items get 1 here, like 79650 of them.
-- New item rows must always fill these five columns, or be copied from a whole row.
--
-- Safe to run twice. Afterwards: ./eqctl shared-memory, or start the server.

UPDATE items SET
	augslot1visible = COALESCE(augslot1visible, 1),
	augslot2visible = COALESCE(augslot2visible, 1),
	augslot3visible = COALESCE(augslot3visible, 1),
	augslot4visible = COALESCE(augslot4visible, 1),
	augslot5visible = COALESCE(augslot5visible, 1)
WHERE augslot1visible IS NULL OR augslot2visible IS NULL OR augslot3visible IS NULL OR augslot4visible IS NULL OR augslot5visible IS NULL;
SELECT ROW_COUNT() AS repaired_items; -- 5

SELECT COUNT(*) AS still_empty FROM items
WHERE augslot1visible IS NULL OR augslot2visible IS NULL OR augslot3visible IS NULL OR augslot4visible IS NULL OR augslot5visible IS NULL; -- 0
