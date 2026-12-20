-- The Penance, finding cabeast-231a0c: Rites of Exoneration (item 18272) opens blank. Run on the live database on 2026-12-20.
--
-- The item asks for book 'riteexo', but the books row (id 681) is named 'riteexon', and
-- SharedDatabase::GetBook looks the name up exactly (server/common/shareddb.cpp:1408). No books row is
-- named 'riteexo'. That text is the only in-game source telling the player to ask the Toilmaster
-- for the hammer and the bag and to get the mortician's mortar.
--
-- Items live in shared memory: after running this, rebuild it (shared_memory) and restart the zones.

UPDATE items SET filename = 'riteexon' WHERE id = 18272 AND filename = 'riteexo';
