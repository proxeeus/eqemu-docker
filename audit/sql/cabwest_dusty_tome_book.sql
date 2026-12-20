-- Necromancer Skullcap Quests (cabwest), rank 5, finding cabwest-61031b. Run on the live database on 2026-12-20.
--
-- Afterwards: no restart needed; every read of a note queries books (server/common/shareddb.cpp:1408).
--
-- cabwest-61031b: the Dusty Tome 55978, which the Tin Banker Assistant (overthere) gives for the Metal Key,
-- has filename MST2DustyTome, and books has no row of that name, so it opens blank.
--
-- Source: the era quest guide (content/quests/docs/EverQuest.chm, Quests/Cabilis/Necromancer_Fifth_Skullcap.htm)
-- says the tome "reads the same as the note Iksar monks get to give their Guildmaster when they begin the
-- game". That note is the Guild Summons 18204, filename CABMonkIntro, which has a books row. This copies
-- its text and language. Neither the P2002 database dump nor the wiki has a text of its own for the tome.
--
-- books.name is a unique key, so INSERT IGNORE leaves a text that is already there alone.

INSERT IGNORE INTO books (name, txtfile, language)
SELECT 'MST2DustyTome', txtfile, language FROM books WHERE name = 'CABMonkIntro';

-- Check: expect one row, with the Swifttail Caste summons text.
SELECT name, txtfile, language FROM books WHERE name = 'MST2DustyTome';

-- To undo:
-- DELETE FROM books WHERE name = 'MST2DustyTome';
