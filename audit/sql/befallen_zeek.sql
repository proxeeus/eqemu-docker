-- Zeek (befallen), Bregna's lost potions, findings befallen-27abf5 and befallen-d5d4b5. Run on the live database on 2026-12-20.
--
-- Afterwards: the riddle texts need no restart; every read of a note queries books (server/common/shareddb.cpp:1408).
-- spawn2 is read when the zone boots, so the Neriak Bregna stays up until neriaka restarts.
--
-- befallen-27abf5: notes 18651, 18653 and 18654 point to book texts that are missing from books, so they
-- open blank. Only NNARiddletwo (18652) is there. This adds the other three:
--
--   NNARiddleone   Note to the Troll           (18651, from Bregna)    text from the P2002 database dump
--   NNARiddlethree Second Riddle for the Troll (18653, Lavastorm)      text from the wiki
--   NNARiddlefour  Third Riddle for the Troll  (18654, East Commons)   text from the wiki
--
-- The P2002 dump has NNARiddleone and NNARiddletwo; its NNARiddletwo is word for word ours, so its
-- NNARiddleone is taken as is. The wiki's text for the fourth note ends with "named..." and never
-- names Zeek; kept as the wiki has it.
--
-- books.name is a unique key, so INSERT IGNORE leaves a text that is already there alone.

INSERT IGNORE INTO books (name, txtfile, language) VALUES
  ('NNARiddleone', 'To the troll that was sleeping in the forest: You have fallen victim to the Pranksters of Bristlebane! We have taken your potions and scattered them across the land. We have however created some riddles so you can try to find them. What a fun game this will be! Riddle number 1: Search high, search LOW, where the second clue is, you do not know.', 0),
  ('NNARiddlethree', 'In the land of the common are beings of light. A fourth clue will drop when you learn what to fight.', 0),
  ('NNARiddlefour', 'You have done well, you have done right, the potions are almost within your sight. In a place not to far, where the dead live again, is the place you must seek for a fellow named...', 0);

-- befallen-d5d4b5: the Bregna in Neriak (40012, troll warrior). Bregna is the troll shaman guildmaster in Grobb (52023),
-- whose script has the whole quest. 40012 has no npc_types row in the P2002 database, and her script, unfinished
-- ("Need ending statement", "Need factions"), took a crate id that does not exist. Goes with the removal of
-- content/quests/neriaka/Bregna.pl. Her spawngroup 242415 and its spawnentry row are left in place; the group holds
-- only her.
DELETE FROM spawn2 WHERE id = 224981 AND spawngroupID = 242415;

-- Checks: expect three rows, then none.
SELECT name FROM books WHERE name IN ('NNARiddleone', 'NNARiddlethree', 'NNARiddlefour');
SELECT id, spawngroupID FROM spawn2 WHERE id = 224981;

-- To restore the Neriak Bregna, the row as it was:
-- INSERT INTO `spawn2` VALUES (224981,242415,'neriaka',0,-202.301956,-265.264954,3.751999,326.000000,600,0,0,1,0,1,0,-1,-1,NULL,NULL);
