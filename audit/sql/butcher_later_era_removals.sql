-- Later-era NPCs in Butcherblock Mountains (butcher). Run on the live database on 2026-12-19.
--
-- Goes with the removal of these scripts from content/quests/butcher: Alun_Bilgum.pl, Atwin_Keladryn.pl,
-- Gibi_Bilgum.pl (task selectors only; those three NPCs are classic and keep their spawns), Dapper_Blackhammer.pl,
-- Jilsuia_Lluarea.pl, a_Tunarian_scout.pl and Rokaon_Sternheart.pl; and of the Encrypted Scout Note 54019 ->
-- Scout's Mask 54022 branch in gfaydark/Tylfon.pl.
--
-- Afterwards: spawn2 is read when the zone boots, so the four NPCs stay up until butcher restarts.
-- The spawngroups and spawnentry rows are left in place; each group holds only the removed NPC.
-- The rest of the Satchel of Abu-Kar chain (everfrost Kizpi, ecommons Kayci, nro Shelie, sro Dahdd) is not touched:
-- that is the open everfrost decision in audit/DECISIONS.md.

-- butcher-b2820d, butcher-cf21ed: Dapper Blackhammer (68089). Rozzut's Whistler needs Frontier Ore 12880, which has no
-- source here or in the P2002 database; the wiki marks NPC and reward 'not classic' (P99 removed his spawn in 2013).
DELETE FROM spawn2 WHERE id = 9475 AND spawngroupID = 67251;

-- butcher-8b60bb, butcher-a128db: a Tunarian scout (68122), Legacy of Ykesha luggald quest. Gave the Encrypted Scout
-- Note for any item handed in; not in the P2002 database.
DELETE FROM spawn2 WHERE id = 9509 AND spawngroupID = 67304;

-- butcher-7c78ca: Jilsuia Lluarea (68124), third step of the LDoN Satchel of Abu-Kar chain; can't be reached
-- and is not in the P2002 database.
DELETE FROM spawn2 WHERE id = 223404 AND spawngroupID = 241730;

-- butcher-8196a1: Rokaon Sternheart (68123), level 65 gatekeeper to Shadowrest, a zone the 2001 client has no
-- files for; not in the P2002 database.
DELETE FROM spawn2 WHERE id = 9510 AND spawngroupID = 67305;

-- Checks: expect no rows.
SELECT id, spawngroupID FROM spawn2 WHERE id IN (9475, 9509, 223404, 9510);

-- To restore, the rows as they were:
-- INSERT INTO `spawn2` VALUES (9475,67251,'butcher',0,-814.500000,2052.629883,-0.880000,495.750000,600,0,0,1,0,1,0,-1,-1,NULL,NULL);
-- INSERT INTO `spawn2` VALUES (9509,67304,'butcher',0,2971.000000,1275.000000,-2.500000,146.000000,600,0,0,1,0,1,0,-1,-1,NULL,NULL);
-- INSERT INTO `spawn2` VALUES (9510,67305,'butcher',0,2553.000000,1250.000000,0.130000,0.000000,600,0,0,1,0,1,0,-1,-1,NULL,NULL);
-- INSERT INTO `spawn2` VALUES (223404,241730,'butcher',0,-2448.000000,-1072.000000,0.250000,290.000000,640,0,0,1,0,1,0,-1,-1,NULL,NULL);
