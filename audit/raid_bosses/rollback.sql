-- The original values of every NPC raid_bosses.sql changes, read from the database on 2026-12-23, before it was applied.
-- Same result as undo.sql, but it does not need the backup table: use it if that table is gone. Restart the zones after.
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/raid_bosses/rollback.sql
START TRANSACTION;
UPDATE npc_types SET level = 50, AC = '200', hp = '8801', mindmg = '68', maxdmg = '160', attack_delay = '18', special_abilities = '6,1^10,1^13,1^14,1^17,1' WHERE id = 12032;  -- Renux Herkanor
UPDATE npc_types SET level = 50, AC = '200', hp = '31050', mindmg = '260', maxdmg = '366', attack_delay = '30', special_abilities = '6,1^13,1^14,1^15,1^17,1^10,1' WHERE id = 29085;  -- Priest of Discord
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 30, special_abilities = '1,1^2,1^6,1^10,1^14,1' WHERE id = 32038;  -- Zordak Ragefire
UPDATE npc_types SET level = 55, AC = 300, hp = 32000, mindmg = 150, maxdmg = 383, attack_delay = 18, special_abilities = '1,1^7,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^32,1,100' WHERE id = 32040;  -- Lord Nagafen
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 30, special_abilities = '1,1^2,1^6,1^10,1^14,1' WHERE id = 32084;  -- Zordak Ragefire
UPDATE npc_types SET level = 60, AC = 200, hp = 32000, mindmg = 108, maxdmg = 184, attack_delay = 16, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^23,1^26,1^37,15^42,1^43,1' WHERE id = 32085;  -- Zordakalicus Ragefire
UPDATE npc_types SET level = 56, AC = 200, hp = 32000, mindmg = 104, maxdmg = 218, attack_delay = 30, special_abilities = '1,1^10,1^21,1' WHERE id = 39138;  -- Master Yael
UPDATE npc_types SET level = 55, AC = 200, hp = 13750, mindmg = 103, maxdmg = 215, attack_delay = 30, special_abilities = '21,1^10,1^42,1' WHERE id = 39159;  -- Dartain the Lost
UPDATE npc_types SET level = 53, AC = 300, hp = 19400, mindmg = 101, maxdmg = 450, attack_delay = 18, special_abilities = '1,1^6,1^10,1^13,1^14,1^17,1^21,1' WHERE id = 64001;  -- Phinigel Autropos
UPDATE npc_types SET level = 53, AC = 200, hp = 25800, mindmg = 101, maxdmg = 209, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 71000;  -- an undine spirit
UPDATE npc_types SET level = 54, AC = 200, hp = 25000, mindmg = 78, maxdmg = 330, attack_delay = 18, special_abilities = '1,1^10,1^14,1^21,1^23,1' WHERE id = 71001;  -- a greater sphinx
UPDATE npc_types SET level = 58, AC = 200, hp = 17000, mindmg = 81, maxdmg = 249, attack_delay = 18, special_abilities = '1,1^10,1^13,1^21,1^23,1^26,1' WHERE id = 71003;  -- a fatestealer drake
UPDATE npc_types SET level = 56, AC = 200, hp = 15075, mindmg = 79, maxdmg = 387, attack_delay = 18, special_abilities = '1,1^10,1^13,1^21,1^23,1^26,1' WHERE id = 71004;  -- a heartsbane drake
UPDATE npc_types SET level = 50, AC = 300, hp = 19000, mindmg = 68, maxdmg = 390, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1' WHERE id = 71005;  -- Bzzazzt
UPDATE npc_types SET level = 50, AC = 300, hp = 19000, mindmg = 68, maxdmg = 390, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71006;  -- Bzzazzt
UPDATE npc_types SET level = 58, AC = 200, hp = 36258, mindmg = 107, maxdmg = 224, attack_delay = 18, special_abilities = '1,1^2,1^10,1^15,1^21,1^23,1^10,1' WHERE id = 71009;  -- a spiroc vanquisher
UPDATE npc_types SET level = 63, AC = 300, hp = 32000, mindmg = 175, maxdmg = 400, attack_delay = 18, special_abilities = '1,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1' WHERE id = 71012;  -- The Spiroc Lord
UPDATE npc_types SET level = 60, AC = 300, hp = 36258, mindmg = 125, maxdmg = 350, attack_delay = 18, special_abilities = '1,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1' WHERE id = 71013;  -- The Spiroc Guardian
UPDATE npc_types SET level = 52, AC = 200, hp = 21418, mindmg = 100, maxdmg = 206, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71017;  -- a soul carrier
UPDATE npc_types SET level = 52, AC = 200, hp = 21418, mindmg = 100, maxdmg = 206, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71018;  -- an essence harvester
UPDATE npc_types SET level = 58, AC = 200, hp = 36258, mindmg = 120, maxdmg = 425, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1' WHERE id = 71019;  -- heart harpie
UPDATE npc_types SET level = 56, AC = 200, hp = 36258, mindmg = 92, maxdmg = 350, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71020;  -- a watchful guard
UPDATE npc_types SET level = 60, AC = 300, hp = 26980, mindmg = 212, maxdmg = 425, attack_delay = 18, special_abilities = '1,1^2,1^10,1^21,1^23,1' WHERE id = 71021;  -- Gorgalosk
UPDATE npc_types SET level = 55, AC = 200, hp = 36258, mindmg = 92, maxdmg = 350, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71022;  -- a watchful guard
UPDATE npc_types SET level = 56, AC = 200, hp = 36258, mindmg = 91, maxdmg = 320, attack_delay = 18, special_abilities = '1,1^2,1^10,1^21,1^23,1^10,1' WHERE id = 71023;  -- a gorgalask
UPDATE npc_types SET level = 55, AC = 200, hp = 36258, mindmg = 103, maxdmg = 215, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71024;  -- a sprited harpie
UPDATE npc_types SET level = 54, AC = 200, hp = 33000, mindmg = 103, maxdmg = 215, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71025;  -- a sprited harpie
UPDATE npc_types SET level = 55, AC = 200, hp = 36258, mindmg = 91, maxdmg = 320, attack_delay = 18, special_abilities = '1,1^2,1^10,1^21,1^23,1^10,1' WHERE id = 71026;  -- a gorgalask
UPDATE npc_types SET level = 59, AC = 200, hp = 36258, mindmg = 119, maxdmg = 411, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^31,1^10,1' WHERE id = 71027;  -- an avenging gazer
UPDATE npc_types SET level = 53, AC = 200, hp = 25800, mindmg = 101, maxdmg = 209, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71028;  -- a gust of wind
UPDATE npc_types SET level = 56, AC = 200, hp = 36258, mindmg = 103, maxdmg = 215, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71029;  -- a sprited harpie
UPDATE npc_types SET level = 54, AC = 200, hp = 33000, mindmg = 91, maxdmg = 320, attack_delay = 18, special_abilities = '1,1^2,1^10,1^21,1^23,1^10,1' WHERE id = 71030;  -- a gorgalask
UPDATE npc_types SET level = 53, AC = 200, hp = 25800, mindmg = 91, maxdmg = 225, attack_delay = 18, special_abilities = '1,1^10,1' WHERE id = 71031;  -- an azarack
UPDATE npc_types SET level = 53, AC = 200, hp = 25800, mindmg = 125, maxdmg = 300, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71032;  -- a thunder spirit princess
UPDATE npc_types SET level = 50, AC = 200, hp = 19801, mindmg = 75, maxdmg = 161, attack_delay = 18, special_abilities = '10,1^21,1^23,1^10,1' WHERE id = 71033;  -- a thunder spirit
UPDATE npc_types SET level = 63, AC = 300, hp = 36258, mindmg = 525, maxdmg = 850, attack_delay = 18, special_abilities = '1,1^2,1^6,1^7,1^8,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1' WHERE id = 71034;  -- Overseer of Air
UPDATE npc_types SET level = 54, AC = 200, hp = 33000, mindmg = 92, maxdmg = 350, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^10,1' WHERE id = 71035;  -- a watchful guard
UPDATE npc_types SET level = 59, AC = 200, hp = 36258, mindmg = 107, maxdmg = 227, attack_delay = 18, special_abilities = '1,1^2,1^10,1^13,1^14,1^21,1^23,1^10,1' WHERE id = 71038;  -- a blade storm
UPDATE npc_types SET level = 60, AC = 200, hp = 36258, mindmg = 108, maxdmg = 230, attack_delay = 18, special_abilities = '10,1' WHERE id = 71040;  -- Master of Elements
UPDATE npc_types SET level = 55, AC = 200, hp = 36258, mindmg = 103, maxdmg = 215, attack_delay = 18, special_abilities = '10,1' WHERE id = 71045;  -- Torgon Blademaster
UPDATE npc_types SET level = 55, AC = 200, hp = 36258, mindmg = 103, maxdmg = 215, attack_delay = 18, special_abilities = '10,1' WHERE id = 71050;  -- Magus Frinon
UPDATE npc_types SET level = 55, AC = 200, hp = 36258, mindmg = 103, maxdmg = 215, attack_delay = 18, special_abilities = '10,1' WHERE id = 71052;  -- Josin Faithbringer
UPDATE npc_types SET level = 61, AC = 200, hp = 36258, mindmg = 109, maxdmg = 233, attack_delay = 18, special_abilities = '10,1' WHERE id = 71055;  -- Kihun Solstin
UPDATE npc_types SET level = 55, AC = 200, hp = 36258, mindmg = 900, maxdmg = 1850, attack_delay = 18, special_abilities = '1,1^2,1^3,1^5,1^7,1^10,1' WHERE id = 71056;  -- Key Master
UPDATE npc_types SET level = 60, AC = 300, hp = 32000, mindmg = 151, maxdmg = 352, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1' WHERE id = 71057;  -- Noble Dojorn
UPDATE npc_types SET level = 63, AC = 300, hp = 32000, mindmg = 111, maxdmg = 868, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^21,1^23,1^31,1' WHERE id = 71060;  -- the Hand of Veeshan
UPDATE npc_types SET level = 70, AC = 300, hp = 32000, mindmg = 200, maxdmg = 200, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^21,1^23,1^31,1' WHERE id = 71065;  -- Eye of Veeshan
UPDATE npc_types SET level = 50, AC = 200, hp = 19801, mindmg = 68, maxdmg = 160, attack_delay = 18, special_abilities = '10,1' WHERE id = 71066;  -- a presence
UPDATE npc_types SET level = 63, AC = 200, hp = 20750, mindmg = 200, maxdmg = 200, attack_delay = 18, special_abilities = '1,1^2,1^10,1^13,1^14,1^21,1^23,1' WHERE id = 71076;  -- Sister of the Spire
UPDATE npc_types SET level = 50, AC = 300, hp = 19000, mindmg = 68, maxdmg = 390, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1' WHERE id = 71109;  -- Bzzazzt
UPDATE npc_types SET level = 55, AC = 300, hp = 39758, mindmg = 370, maxdmg = 600, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^23,1' WHERE id = 72000;  -- Dread
UPDATE npc_types SET level = 55, AC = 200, hp = 39758, mindmg = 190, maxdmg = 380, attack_delay = 18, special_abilities = '1,1^10,1^14,1^23,1' WHERE id = 72001;  -- Wraith of a Shissar
UPDATE npc_types SET level = 55, AC = 300, hp = 39758, mindmg = 195, maxdmg = 550, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^23,1' WHERE id = 72002;  -- Terror
UPDATE npc_types SET level = 63, AC = 300, hp = 271000, mindmg = 245, maxdmg = 600, attack_delay = 18, special_abilities = '1,1^2,1^3,1,10^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1' WHERE id = 72003;  -- Cazic Thule
UPDATE npc_types SET level = 55, AC = 300, hp = 39758, mindmg = 220, maxdmg = 600, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^23,1' WHERE id = 72004;  -- Fright
UPDATE npc_types SET level = 50, AC = 200, hp = 23300, mindmg = 88, maxdmg = 211, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72005;  -- a scareling
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72006;  -- a shiverback
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 211, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72007;  -- a shiverback
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72008;  -- a fetid fiend
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72009;  -- a spinechiller spider
UPDATE npc_types SET level = 50, AC = 200, hp = 23300, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72010;  -- a spinechiller spider
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72011;  -- a spinechiller spider
UPDATE npc_types SET level = 50, AC = 200, hp = 23300, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72013;  -- a worry wraith
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72014;  -- a turmoil toad
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 205, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72015;  -- Amygdalan warrior
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72017;  -- a fetid fiend
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72018;  -- a turmoil toad
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 211, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72019;  -- Amygdalan knight
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72020;  -- a glare lord
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72021;  -- a samhain
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72022;  -- a worry wraith
UPDATE npc_types SET level = 49, AC = 185, hp = 22537, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72023;  -- Amygdalan knight
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72024;  -- a glare lord
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72026;  -- a glare lord
UPDATE npc_types SET level = 50, AC = 200, hp = 23300, mindmg = 88, maxdmg = 211, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72027;  -- a glare lord
UPDATE npc_types SET level = 49, AC = 185, hp = 22537, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72028;  -- a samhain
UPDATE npc_types SET level = 48, AC = 181, hp = 20367, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72029;  -- Amygdalan knight
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72030;  -- a frightfinger
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72032;  -- a samhain
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72034;  -- Amygdalan knight
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72035;  -- a worry wraith
UPDATE npc_types SET level = 49, AC = 185, hp = 22537, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '1,1^10,1^21,1^10,1^42,1' WHERE id = 72036;  -- a boogeyman
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '1,1^10,1^21,1^10,1^42,1' WHERE id = 72037;  -- a boogeyman
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72038;  -- a turmoil toad
UPDATE npc_types SET level = 50, AC = 200, hp = 23300, mindmg = 88, maxdmg = 211, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72039;  -- Amygdalan warrior
UPDATE npc_types SET level = 50, AC = 200, hp = 23300, mindmg = 88, maxdmg = 211, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72040;  -- a frightfinger
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '1,1^10,1^21,1^10,1^42,1' WHERE id = 72042;  -- a boogeyman
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72044;  -- a turmoil toad
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72045;  -- Amygdalan warrior
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72046;  -- a worry wraith
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72047;  -- a scareling
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 208, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72048;  -- a scareling
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72049;  -- Amygdalan knight
UPDATE npc_types SET level = 48, AC = 181, hp = 20367, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72050;  -- a shiverback
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72051;  -- a scareling
UPDATE npc_types SET level = 48, AC = 181, hp = 20367, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72052;  -- a samhain
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72053;  -- a samhain
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '1,1^10,1^21,1^10,1^42,1' WHERE id = 72054;  -- a boogeyman
UPDATE npc_types SET level = 48, AC = 181, hp = 20367, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72055;  -- a turmoil toad
UPDATE npc_types SET level = 50, AC = 200, hp = 23300, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72056;  -- a tentacle tormentor
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 205, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72057;  -- a tentacle tormentor
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72058;  -- a spinechiller spider
UPDATE npc_types SET level = 48, AC = 181, hp = 20367, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72059;  -- a fetid fiend
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72060;  -- a tentacle tormentor
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72061;  -- a tentacle tormentor
UPDATE npc_types SET level = 48, AC = 181, hp = 20367, mindmg = 68, maxdmg = 205, attack_delay = 18, special_abilities = '1,1^10,1^21,1^10,1^42,1' WHERE id = 72062;  -- a boogeyman
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72063;  -- a shiverback
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72064;  -- a fetid fiend
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 205, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72065;  -- a fetid fiend
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 208, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72066;  -- a fetid fiend
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72067;  -- a shiverback
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72070;  -- Amygdalan warrior
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72071;  -- phoboplasm
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72072;  -- a fetid fiend
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72073;  -- a fetid fiend
UPDATE npc_types SET level = 20, AC = '67', hp = '4515', mindmg = '21', maxdmg = '90', attack_delay = '18', special_abilities = '6,1^10,1' WHERE id = 72074;  -- a broken golem
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72075;  -- Amygdalan warrior
UPDATE npc_types SET level = 48, AC = 181, hp = 20367, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72076;  -- a glare lord
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72077;  -- phoboplasm
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '21,1^23,1^10,1^42,1' WHERE id = 72078;  -- Irak Altil
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72079;  -- phoboplasm
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72080;  -- a tentacle tormentor
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 205, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72081;  -- a frightfinger
UPDATE npc_types SET level = 49, AC = 185, hp = 22537, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72082;  -- phoboplasm
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72084;  -- a fetid fiend
UPDATE npc_types SET level = 49, AC = 185, hp = 22537, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72085;  -- Amygdalan knight
UPDATE npc_types SET level = 52, AC = 200, hp = 24918, mindmg = 120, maxdmg = 256, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72088;  -- a frightfinger
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72089;  -- phoboplasm
UPDATE npc_types SET level = 50, AC = 200, hp = 23301, mindmg = 88, maxdmg = 210, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72091;  -- Amygdalan knight
UPDATE npc_types SET level = 51, AC = 200, hp = 22961, mindmg = 119, maxdmg = 253, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 72092;  -- Amygdalan knight
UPDATE npc_types SET level = 49, AC = 185, hp = 22537, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^10,1' WHERE id = 72093;  -- a worry wraith
UPDATE npc_types SET level = 48, AC = 181, hp = 20366, mindmg = 68, maxdmg = 204, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72094;  -- a scareling
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72095;  -- a spinechiller spider
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 208, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 72096;  -- a frightfinger
UPDATE npc_types SET level = 49, AC = 185, hp = 22536, mindmg = 69, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^23,1^10,1^42,1' WHERE id = 72102;  -- a phantasm
UPDATE npc_types SET level = 65, AC = 200, hp = 175000, mindmg = 103, maxdmg = 500, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^14,1^15,1^16,1^21,1^23,1^31,1' WHERE id = 72106;  -- an enraged golem
UPDATE npc_types SET level = 55, AC = 300, hp = 32000, mindmg = 150, maxdmg = 205, attack_delay = 18, special_abilities = '1,1^7,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^32,1,100^37,10' WHERE id = 73057;  -- Lady Vox
UPDATE npc_types SET level = 49, AC = 185, hp = 23036, mindmg = 69, maxdmg = 158, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 76001;  -- an abhorrent
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 118, maxdmg = 203, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^26,1^42,1' WHERE id = 76002;  -- an ashenbone drake
UPDATE npc_types SET level = 49, AC = 185, hp = 23037, mindmg = 118, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^42,1' WHERE id = 76003;  -- Cleric of Innoruuk
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 124, maxdmg = 213, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 76004;  -- a forsaken revenant
UPDATE npc_types SET level = 49, AC = 185, hp = 23036, mindmg = 69, maxdmg = 157, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 76005;  -- a forsaken revenant
UPDATE npc_types SET level = 50, AC = 200, hp = 23800, mindmg = 88, maxdmg = 161, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76006;  -- a haunted chest
UPDATE npc_types SET level = 50, AC = 200, hp = 23801, mindmg = 70, maxdmg = 161, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76008;  -- an ire ghast
UPDATE npc_types SET level = 50, AC = 200, hp = 23801, mindmg = 70, maxdmg = 160, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76009;  -- a kiraikuei
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 118, maxdmg = 203, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76010;  -- a loathling lich
UPDATE npc_types SET level = 49, AC = 185, hp = 23037, mindmg = 69, maxdmg = 157, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 76012;  -- a revultant rat
UPDATE npc_types SET level = 50, AC = 200, hp = 23801, mindmg = 70, maxdmg = 160, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^42,1' WHERE id = 76013;  -- a scorn banshee
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 118, maxdmg = 203, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76014;  -- a spite golem
UPDATE npc_types SET level = 55, AC = 300, hp = 40258, mindmg = 103, maxdmg = 216, attack_delay = 18, special_abilities = '1,1^3,1,15^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1^42,1^44,1' WHERE id = 76016;  -- Lord of Loathing
UPDATE npc_types SET level = 58, AC = 300, hp = 40258, mindmg = 161, maxdmg = 332, attack_delay = 18, special_abilities = '1,1^3,1,10^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1^42,1' WHERE id = 76017;  -- Grandmaster R`Tal
UPDATE npc_types SET level = 60, AC = 300, hp = 40258, mindmg = 370, maxdmg = 450, attack_delay = 18, special_abilities = '1,1^5,1,25^10,1^13,1^14,1^15,1^16,1^17,1^23,1^42,1' WHERE id = 76018;  -- Corrupter of Life
UPDATE npc_types SET level = 56, AC = 300, hp = 40258, mindmg = 104, maxdmg = 219, attack_delay = 18, special_abilities = '1,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1^42,1' WHERE id = 76019;  -- Magi P`Tasa
UPDATE npc_types SET level = 56, AC = 200, hp = 40258, mindmg = 125, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^2,1^10,1^23,1^42,1' WHERE id = 76020;  -- a Champion of Innoruuk
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 118, maxdmg = 203, attack_delay = 18, special_abilities = '1,1^10,1^42,1' WHERE id = 76021;  -- a Knight of Innoruuk
UPDATE npc_types SET level = 56, AC = 200, hp = 40258, mindmg = 125, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76022;  -- a Disciple of Innoruuk
UPDATE npc_types SET level = 56, AC = 200, hp = 40258, mindmg = 125, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76023;  -- a Sage of Innoruuk
UPDATE npc_types SET level = 55, AC = 200, hp = 40258, mindmg = 123, maxdmg = 215, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76025;  -- an Elite Dragoon
UPDATE npc_types SET level = 55, AC = 200, hp = 40258, mindmg = 158, maxdmg = 327, attack_delay = 18, special_abilities = '1,1^2,1^10,1^23,1' WHERE id = 76027;  -- Innoruuk`s Chosen
UPDATE npc_types SET level = 50, AC = 200, hp = 23801, mindmg = 118, maxdmg = 207, attack_delay = 18, special_abilities = '10,1^42,1' WHERE id = 76038;  -- Cleric of Innoruuk
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 118, maxdmg = 247, attack_delay = 18, special_abilities = '10,1^42,1' WHERE id = 76039;  -- Cleric of Innoruuk
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 121, maxdmg = 203, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76040;  -- a loathling lich
UPDATE npc_types SET level = 50, AC = 200, hp = 23800, mindmg = 98, maxdmg = 170, attack_delay = 18, special_abilities = '1,1^10,1^21,1^23,1^42,1' WHERE id = 76041;  -- a scorn banshee
UPDATE npc_types SET level = 56, AC = 300, hp = 40258, mindmg = 124, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^42,1' WHERE id = 76047;  -- Coercer T`vala
UPDATE npc_types SET level = 56, AC = 300, hp = 40258, mindmg = 124, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^3,1,10^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1^31,1^42,1' WHERE id = 76051;  -- Ashenbone Broodmaster
UPDATE npc_types SET level = 48, AC = 181, hp = 20866, mindmg = 68, maxdmg = 155, attack_delay = 18, special_abilities = '' WHERE id = 76059;  -- an evil little imp
UPDATE npc_types SET level = 49, AC = 185, hp = 23037, mindmg = 70, maxdmg = 161, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76063;  -- an ire ghast
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 119, maxdmg = 205, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76064;  -- an ire ghast
UPDATE npc_types SET level = 50, AC = 200, hp = 23801, mindmg = 88, maxdmg = 161, attack_delay = 18, special_abilities = '10,1^23,1^42,1' WHERE id = 76065;  -- a forsaken revenant
UPDATE npc_types SET level = 56, AC = 200, hp = 40258, mindmg = 125, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^2,1^10,1^23,1^42,1' WHERE id = 76071;  -- a Champion of Innoruuk
UPDATE npc_types SET level = 56, AC = 200, hp = 40258, mindmg = 125, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76072;  -- a Disciple of Innoruuk
UPDATE npc_types SET level = 56, AC = 200, hp = 40258, mindmg = 125, maxdmg = 218, attack_delay = 18, special_abilities = '1,1^10,1^23,1^42,1' WHERE id = 76074;  -- a Sage of Innoruuk
UPDATE npc_types SET level = 51, AC = 200, hp = 23461, mindmg = 118, maxdmg = 203, attack_delay = 18, special_abilities = '1,1^10,1^42,1' WHERE id = 76075;  -- a Knight of Innoruuk
UPDATE npc_types SET level = 56, AC = 450, hp = 15000, mindmg = 150, maxdmg = 350, attack_delay = 16, special_abilities = '1,1^10,1^23,1' WHERE id = 76077;  -- a Craknek Emissary
UPDATE npc_types SET level = 54, AC = 480, hp = 14000, mindmg = 150, maxdmg = 350, attack_delay = 16, special_abilities = '1,1^10,1^23,1' WHERE id = 76079;  -- a Greenblood Emissary
UPDATE npc_types SET level = 65, AC = '200', hp = '26000', mindmg = '113', maxdmg = '245', attack_delay = '18', special_abilities = '1,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^23,1' WHERE id = 85208;  -- Xenevorash
UPDATE npc_types SET level = 62, AC = 200, hp = 32000, mindmg = 254, maxdmg = 675, attack_delay = 18, special_abilities = '1,1^2,1^6,1^7,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 87151;  -- Ixiblat Fer
UPDATE npc_types SET level = 60, AC = '200', hp = '19000', mindmg = '225', maxdmg = '505', attack_delay = '16', special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^17,1^23,1^43,1' WHERE id = 89001;  -- sebilite protector
UPDATE npc_types SET level = 60, AC = 200, hp = 32000, mindmg = 142, maxdmg = 500, attack_delay = 16, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^23,1^26,1^37,15^42,1^43,1' WHERE id = 91093;  -- Talendor
UPDATE npc_types SET level = 60, AC = '560', hp = '32000', mindmg = '146', maxdmg = '292', attack_delay = '18', special_abilities = '1,1^2,1^6,1^10,1^13,1^15,1^17,1' WHERE id = 91096;  -- an ancient wyvern
UPDATE npc_types SET level = 60, AC = '200', hp = '30075', mindmg = '112', maxdmg = '530', attack_delay = '18', special_abilities = '1,1^2,1^6,1^10,1^17,1' WHERE id = 91097;  -- a guardian wurm
UPDATE npc_types SET level = 60, AC = 200, hp = 32000, mindmg = 288, maxdmg = 620, attack_delay = 16, special_abilities = '1,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^31,1^37,15^44,1' WHERE id = 94009;  -- Severilous
UPDATE npc_types SET level = 61, AC = '200', hp = '32000', mindmg = '109', maxdmg = '233', attack_delay = '16', special_abilities = '1,1^6,1^10,1' WHERE id = 96002;  -- an Iksar master
UPDATE npc_types SET level = 54, AC = 200, hp = 3200, mindmg = 175, maxdmg = 320, attack_delay = 20, special_abilities = '1,1^10,1^13,1^14,1^15,1^16,1^17,1^23,1^26,1^31,1' WHERE id = 96073;  -- Faydedar
UPDATE npc_types SET level = 54, AC = 200, hp = 3200, mindmg = 175, maxdmg = 320, attack_delay = 20, special_abilities = '1,1^10,1^13,1^14,1^15,1^16,1^17,1^23,1^26,1^31,1' WHERE id = 96363;  -- Faydedar
UPDATE npc_types SET level = 55, AC = 300, hp = 32000, mindmg = 200, maxdmg = 400, attack_delay = 18, special_abilities = '1,1^2,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^42,1^43,1' WHERE id = 102112;  -- Venril Sathir
UPDATE npc_types SET level = 62, AC = 200, hp = 22000, mindmg = 300, maxdmg = 450, attack_delay = 16, special_abilities = '1,1^2,1^6,1^8,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^43,1' WHERE id = 103055;  -- Queen Velazul Di`zok
UPDATE npc_types SET level = 65, AC = 200, hp = 32000, mindmg = 320, maxdmg = 635, attack_delay = 16, special_abilities = '1,1^7,1^8,1^10,1^13,1^14,1^43,1' WHERE id = 103056;  -- Overking Bathezid
UPDATE npc_types SET level = 61, AC = 200, hp = 25000, mindmg = 175, maxdmg = 375, attack_delay = 16, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^17,1' WHERE id = 103080;  -- Prince Selrach Di`zok
UPDATE npc_types SET level = 50, AC = '200', hp = '30000', mindmg = '68', maxdmg = '160', attack_delay = '20', special_abilities = '6,1^10,1^13,1^14,1^17,1^10,1' WHERE id = 106024;  -- Crusader Zixo
UPDATE npc_types SET level = 50, AC = '200', hp = '30000', mindmg = '68', maxdmg = '160', attack_delay = '20', special_abilities = '6,1^10,1^10,1' WHERE id = 106028;  -- Crusader Cotat
UPDATE npc_types SET level = 50, AC = '200', hp = '32000', mindmg = '68', maxdmg = '161', attack_delay = '20', special_abilities = '6,1^10,1^20,1^23,1^10,1' WHERE id = 106065;  -- Trooper Zishrin
UPDATE npc_types SET level = 61, AC = '200', hp = '32000', mindmg = '109', maxdmg = '233', attack_delay = '16', special_abilities = '6,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^23,1^31,1^10,1^1,1' WHERE id = 106109;  -- Arch Duke Xog
UPDATE npc_types SET level = 60, AC = 200, hp = 21000, mindmg = 240, maxdmg = 500, attack_delay = 17, special_abilities = '1,1^2,1^10,1^15,1^17,1^28,1^42,1^43,1' WHERE id = 108500;  -- a racnar
UPDATE npc_types SET level = 65, AC = 200, hp = 32000, mindmg = 186, maxdmg = 765, attack_delay = 18, special_abilities = '1,1^2,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^28,1^31,1^42,1^43,1^44,1' WHERE id = 108509;  -- Silverwing
UPDATE npc_types SET level = 65, AC = 200, hp = 32000, mindmg = 360, maxdmg = 800, attack_delay = 18, special_abilities = '1,1^2,1^6,1^7,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^28,1^31,1^42,1^43,1^44,1' WHERE id = 108510;  -- Phara Dar
UPDATE npc_types SET level = 65, AC = 200, hp = 32000, mindmg = 360, maxdmg = 900, attack_delay = 18, special_abilities = '1,1^2,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^28,1^31,1^42,1^43,1^44,1' WHERE id = 108511;  -- Xygoz
UPDATE npc_types SET level = 65, AC = 200, hp = 32000, mindmg = 440, maxdmg = 765, attack_delay = 18, special_abilities = '1,1^2,1^6,1^7,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^28,1^31,1^42,1^43,1^44,1' WHERE id = 108512;  -- Druushk
UPDATE npc_types SET level = 65, AC = 200, hp = 32000, mindmg = 485, maxdmg = 790, attack_delay = 18, special_abilities = '1,1^2,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^28,1^31,1^43,1^44,1' WHERE id = 108513;  -- Nexona
UPDATE npc_types SET level = 65, AC = 200, hp = 32000, mindmg = 475, maxdmg = 765, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^17,1^23,1^26,1^28,1^31,1^42,1^43,1^44,1' WHERE id = 108517;  -- Hoshkar
UPDATE npc_types SET level = 60, AC = 200, hp = 30000, mindmg = 112, maxdmg = 530, attack_delay = 18, special_abilities = '1,1^2,1^6,1^10,1^13,1^15,1^17,1^23,1^28,1^42,1^43,1' WHERE id = 108521;  -- guardian wurm
UPDATE npc_types SET level = 60, AC = 200, hp = 30000, mindmg = 315, maxdmg = 1500, attack_delay = 28, special_abilities = '1,1^2,1^7,1^10,1^13,1^15,1^17,1^23,1^28,1^42,1^43,1' WHERE id = 108524;  -- guardian wurm
UPDATE npc_types SET level = 60, AC = 200, hp = 32000, mindmg = 110, maxdmg = 350, attack_delay = 18, special_abilities = '1,1^2,1^10,1^13,1^14,1^17,1' WHERE id = 110099;  -- Lodizal
UPDATE npc_types SET level = 66, AC = 200, hp = 201500, mindmg = 425, maxdmg = 850, attack_delay = 27, special_abilities = '1,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 112025;  -- Velketor the Sorcerer
UPDATE npc_types SET level = 65, AC = 200, hp = 102500, mindmg = 240, maxdmg = 530, attack_delay = 16, special_abilities = '3,1^5,1^12,1^17,1^10,1' WHERE id = 112049;  -- Lord Doljonijiarnimorinar
UPDATE npc_types SET level = 46, AC = 173, hp = 7457, mindmg = 46, maxdmg = 148, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113025;  -- Icecrafter Leyreon
UPDATE npc_types SET level = 50, AC = 200, hp = 18500, mindmg = 68, maxdmg = 161, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113032;  -- Trooper Mykeor
UPDATE npc_types SET level = 46, AC = 173, hp = 7458, mindmg = 46, maxdmg = 148, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113039;  -- Oracle Bloodstorm
UPDATE npc_types SET level = 50, AC = 200, hp = 18500, mindmg = 68, maxdmg = 160, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113040;  -- Trooper Uthmytel
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 235, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 113041;  -- a Drakkel Dire Wolf
UPDATE npc_types SET level = 53, AC = 200, hp = 28000, mindmg = 101, maxdmg = 269, attack_delay = 20, special_abilities = '1,1^10,1^13,1^15,1^43,1' WHERE id = 113044;  -- Captain Bvellos
UPDATE npc_types SET level = 59, AC = 200, hp = 400750, mindmg = 650, maxdmg = 1194, attack_delay = 27, special_abilities = '1,1^2,1^5,1,5^7,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 113071;  -- The Statue of Rallos Zek
UPDATE npc_types SET level = 53, AC = 200, hp = 18500, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113090;  -- Trooper Khyren
UPDATE npc_types SET level = 51, AC = 200, hp = 18500, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113094;  -- Trooper Coldstone
UPDATE npc_types SET level = 57, AC = 200, hp = 32200, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '1,1^2,1^3,1,8^10,1^13,1^15,1' WHERE id = 113097;  -- Veteran Surlren
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^10,1^13,1^15,1^21,1' WHERE id = 113108;  -- Noble Helssen
UPDATE npc_types SET level = 45, AC = 169, hp = 6709, mindmg = 45, maxdmg = 146, attack_delay = 22, special_abilities = '10,1' WHERE id = 113110;  -- a lesser storm giant noble
UPDATE npc_types SET level = 50, AC = 200, hp = 18500, mindmg = 68, maxdmg = 160, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113112;  -- Trooper Derheim
UPDATE npc_types SET level = 70, AC = 200, hp = 302000, mindmg = 225, maxdmg = 700, attack_delay = 16, special_abilities = '1,1^2,1^3,1^4,1,5^8,1^12,1^13,1^14,1^15,1^17,1^21,1' WHERE id = 113118;  -- Derakor the Vindicator
UPDATE npc_types SET level = 60, AC = 200, hp = 45000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,8^6,1^10,1^13,1^14,1^15,1^17,1^21,1' WHERE id = 113120;  -- a temple guardian
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '15,1^10,1' WHERE id = 113123;  -- Korakaz
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 235, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 113124;  -- a Drakkel Dire Wolf
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '15,1^10,1' WHERE id = 113127;  -- Gleed Dragonhunter
UPDATE npc_types SET level = 66, AC = 200, hp = 45000, mindmg = 240, maxdmg = 550, attack_delay = 16, special_abilities = '1,1^2,1^3,1,5^6,1^7,1^10,1^13,1^14,1^15,1^17,1' WHERE id = 113128;  -- a guardian of Zek
UPDATE npc_types SET level = 66, AC = 200, hp = 30000, mindmg = 141, maxdmg = 540, attack_delay = 16, special_abilities = '1,1^2,1^5,1,2^6,1^7,1^10,1^13,1^15,1' WHERE id = 113129;  -- Vkjen Thunderslayer
UPDATE npc_types SET level = 66, AC = 200, hp = 30000, mindmg = 161, maxdmg = 540, attack_delay = 16, special_abilities = '1,1^2,1^5,1,2^6,1^7,1^10,1^13,1^15,1^46,1' WHERE id = 113130;  -- Drendar Blackblade
UPDATE npc_types SET level = 55, AC = 200, hp = 33000, mindmg = 103, maxdmg = 240, attack_delay = 20, special_abilities = '1,1^5,1,5^6,1^10,1^13,1^14,1^15,1^17,1^21,1' WHERE id = 113131;  -- Armor of Zek
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^10,1^13,1^15,1' WHERE id = 113132;  -- Vealok the Angry
UPDATE npc_types SET level = 65, AC = 200, hp = 28500, mindmg = 113, maxdmg = 487, attack_delay = 16, special_abilities = '1,1^10,1^15,1' WHERE id = 113135;  -- Keldor Dek`Torek
UPDATE npc_types SET level = 57, AC = 200, hp = 25000, mindmg = 135, maxdmg = 363, attack_delay = 20, special_abilities = '1,1^2,1^5,1,1^7,1^10,1^13,1^15,1^43,1^46,1' WHERE id = 113136;  -- Sentinel Drakeslayer
UPDATE npc_types SET level = 57, AC = 200, hp = 25000, mindmg = 135, maxdmg = 363, attack_delay = 20, special_abilities = '1,1^2,1^5,1,1^7,1^10,1^13,1^15,1^43,1^46,1' WHERE id = 113137;  -- Sentinel Weldren
UPDATE npc_types SET level = 56, AC = 200, hp = 26440, mindmg = 176, maxdmg = 440, attack_delay = 20, special_abilities = '1,1^2,1^3,1^10,1^13,1^14,1^15,1^17,1^21,1^43,1^46,1' WHERE id = 113138;  -- protector of Zek
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113139;  -- Sentinel Sunderdrake
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113141;  -- Sentinel Othkel
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113142;  -- Sentinel Styiern
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113143;  -- Sentinel Brajnor
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 235, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 113144;  -- a Drakkel Dire Wolf
UPDATE npc_types SET level = 57, AC = 200, hp = 25000, mindmg = 135, maxdmg = 363, attack_delay = 20, special_abilities = '1,1^2,1^5,1,3^10,1^13,1^15,1^43,1^46,1' WHERE id = 113145;  -- Sentinel Harzok
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '15,1^10,1' WHERE id = 113147;  -- a frost giant wolf tamer
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113149;  -- Sentinel Demek
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 276, attack_delay = 20, special_abilities = '1,1^10,1^13,1^15,1' WHERE id = 113151;  -- Bjrakor the Cold
UPDATE npc_types SET level = 60, AC = 200, hp = 19000, mindmg = 228, maxdmg = 589, attack_delay = 16, special_abilities = '1,1^5,1,5^15,1' WHERE id = 113153;  -- Fjokar Frozenshard
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113154;  -- Sentinel Sellov
UPDATE npc_types SET level = 58, AC = 200, hp = 24000, mindmg = 138, maxdmg = 404, attack_delay = 20, special_abilities = '1,1^10,1^13,1^15,1^43,1' WHERE id = 113155;  -- Gkrean Prophet of Tallon
UPDATE npc_types SET level = 70, AC = 200, hp = 46000, mindmg = 105, maxdmg = 280, attack_delay = 16, special_abilities = '15,1^10,1' WHERE id = 113171;  -- Weyen Stonetrader
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '15,1^10,1' WHERE id = 113175;  -- Sentinel Thurdiel
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^13,1^15,1' WHERE id = 113176;  -- a cleric of Tallon Zek
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1^15,1^43,1^46,1' WHERE id = 113177;  -- a priest of Tallon Zek
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 249, attack_delay = 20, special_abilities = '10,1^15,1^43,1^46,1' WHERE id = 113178;  -- a priest of Vallon Zek
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1^15,1^43,1^46,1' WHERE id = 113179;  -- a priest of Vallon Zek
UPDATE npc_types SET level = 62, AC = 200, hp = 100000, mindmg = 306, maxdmg = 500, attack_delay = 16, special_abilities = '1,1^2,1^3,1,15^6,1^10,1^13,1^15,1' WHERE id = 113191;  -- Dlammaz Stormslayer
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '13,1^15,1' WHERE id = 113194;  -- Nojas Blackfist
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '13,1^15,1' WHERE id = 113195;  -- Bjoskhua Blackfist
UPDATE npc_types SET level = 54, AC = 200, hp = 20000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^3,1,5^10,1^13,1^15,1' WHERE id = 113199;  -- Legionnaire Evbarjor
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113203;  -- a frost giant gladiator
UPDATE npc_types SET level = 48, AC = 181, hp = 14455, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113204;  -- a frost giant gladiator
UPDATE npc_types SET level = 70, AC = 200, hp = 452000, mindmg = 195, maxdmg = 575, attack_delay = 25, special_abilities = '1,1^2,1^3,1^4,1,5^8,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1' WHERE id = 113215;  -- King Tormax
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '15,1^10,1' WHERE id = 113220;  -- Korakaz
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '15,1^10,1' WHERE id = 113234;  -- Gleed Dragonhunter
UPDATE npc_types SET level = 52, AC = 200, hp = 18500, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113243;  -- Trooper Khyren
UPDATE npc_types SET level = 50, AC = 200, hp = 16950, mindmg = 68, maxdmg = 161, attack_delay = 20, special_abilities = '10,1^13,1^15,1' WHERE id = 113248;  -- Reivaj the Battlerager
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113259;  -- Adjutant Cryyrn
UPDATE npc_types SET level = 46, AC = 173, hp = 7458, mindmg = 46, maxdmg = 148, attack_delay = 22, special_abilities = '10,1' WHERE id = 113261;  -- a lesser storm giant noble
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113263;  -- Sentinel Dragonbane
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113264;  -- Sentinel Thunderfist
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113265;  -- Sentinel Vellharn
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113266;  -- Sentinel Rethdeyn
UPDATE npc_types SET level = 53, AC = 200, hp = 18500, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113268;  -- Trooper Coldstone
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^13,1^15,1' WHERE id = 113274;  -- a cleric of Vallon Zek
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '10,1^15,1^43,1^46,1' WHERE id = 113275;  -- a priest of Tallon Zek
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1^13,1^15,1' WHERE id = 113276;  -- Vkjor
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '13,1^15,1' WHERE id = 113282;  -- Nojas Blackfist
UPDATE npc_types SET level = 47, AC = 177, hp = 19500, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '13,1^15,1' WHERE id = 113283;  -- Vorken Iceshard
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '13,1^15,1' WHERE id = 113290;  -- Bjoskhua Blackfist
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 235, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 113303;  -- a Drakkel Dire Wolf
UPDATE npc_types SET level = 57, AC = 200, hp = 32200, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '1,1^2,1^3,1,8^10,1^13,1^15,1' WHERE id = 113313;  -- Veteran Eiyloren
UPDATE npc_types SET level = 57, AC = 200, hp = 32200, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '1,1^2,1^3,1,8^10,1^13,1^15,1' WHERE id = 113318;  -- Veteran Kltrem
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113327;  -- Adjutant Thyek
UPDATE npc_types SET level = 51, AC = 200, hp = 18500, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113328;  -- Trooper Mykeor
UPDATE npc_types SET level = 45, AC = 169, hp = 6708, mindmg = 45, maxdmg = 146, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113335;  -- Sergeant Blestrom
UPDATE npc_types SET level = 66, AC = 200, hp = 650000, mindmg = 245, maxdmg = 1100, attack_delay = 27, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 113341;  -- The Idol of Rallos Zek
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '10,1^13,1^15,1' WHERE id = 113365;  -- Vkjor
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^13,1^15,1' WHERE id = 113374;  -- a cleric of Vallon Zek
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^13,1^15,1' WHERE id = 113375;  -- a cleric of Vallon Zek
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^13,1^15,1' WHERE id = 113376;  -- a cleric of Tallon Zek
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '10,1^15,1^43,1^46,1' WHERE id = 113377;  -- a priest of Tallon Zek
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113379;  -- Sentinel Stonetrader
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113380;  -- Sentinel Bvellor
UPDATE npc_types SET level = 66, AC = 200, hp = 37000, mindmg = 133, maxdmg = 323, attack_delay = 16, special_abilities = '1,1^2,1^3,1,9^6,1^7,1^10,1^13,1^15,1' WHERE id = 113381;  -- Sentinel Fleshflayer
UPDATE npc_types SET level = 66, AC = 200, hp = 30000, mindmg = 141, maxdmg = 540, attack_delay = 16, special_abilities = '1,1^2,1^5,1,2^6,1^7,1^10,1^13,1^15,1' WHERE id = 113383;  -- Klraggek the Slayer
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '15,1^10,1' WHERE id = 113385;  -- a frost giant wolf tamer
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '15,1^10,1^1,1^13,1' WHERE id = 113396;  -- a storm giant warlord
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113403;  -- Stormcaller Bludlaen
UPDATE npc_types SET level = 57, AC = 200, hp = 32200, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '1,1^2,1^3,1,8^10,1^13,1^15,1' WHERE id = 113419;  -- Veteran Yllhaydm
UPDATE npc_types SET level = 45, AC = 169, hp = 10000, mindmg = 45, maxdmg = 145, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113428;  -- Sergeant Tellsren
UPDATE npc_types SET level = 47, AC = 177, hp = 12761, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113438;  -- Lieutenant Stormeye
UPDATE npc_types SET level = 47, AC = 177, hp = 7800, mindmg = 52, maxdmg = 162, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113439;  -- Guard Stonebender
UPDATE npc_types SET level = 70, AC = 200, hp = 900000, mindmg = 299, maxdmg = 1358, attack_delay = 13, special_abilities = '1,1^2,1^5,1,6^6,1^8,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1' WHERE id = 113457;  -- The Avatar of War
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113467;  -- Adjutant Brunkin
UPDATE npc_types SET level = 52, AC = 200, hp = 18500, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113505;  -- Trooper Jhonev
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113514;  -- Adjutant Droggren
UPDATE npc_types SET level = 47, AC = 177, hp = 12761, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '15,1^10,1' WHERE id = 113517;  -- a storm giant berserker
UPDATE npc_types SET level = 52, AC = 200, hp = 18500, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^3,1,3^10,1^13,1^15,1' WHERE id = 113524;  -- Trooper Mjflean
UPDATE npc_types SET level = 60, AC = '200', hp = '35000', mindmg = '119', maxdmg = '252', attack_delay = '30', special_abilities = '1,1^2,1^6,1^10,1^13,1^15,1' WHERE id = 113528;  -- Valorankt Zekkin
UPDATE npc_types SET level = 57, AC = 200, hp = 32200, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '1,1^2,1^3,1,8^10,1^13,1^15,1' WHERE id = 113544;  -- Veteran Mjrlind
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '1,1^2,1^10,1^13,1^14,1^15,1' WHERE id = 114001;  -- Oglard
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '10,1' WHERE id = 114004;  -- Jualicn
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '10,1' WHERE id = 114006;  -- Lawyla
UPDATE npc_types SET level = 70, AC = 200, hp = 300000, mindmg = 105, maxdmg = 600, attack_delay = 14, special_abilities = '1,1^2,1^5,1^7,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 114106;  -- Lord Yelinak
UPDATE npc_types SET level = 55, AC = '200', hp = '32128', mindmg = '103', maxdmg = '215', attack_delay = '20', special_abilities = '5,1^6,1^10,1^13,1^14,1^15,1^17,1' WHERE id = 114141;  -- a kromzek spy
UPDATE npc_types SET level = 59, AC = 200, hp = 17000, mindmg = 107, maxdmg = 227, attack_delay = 20, special_abilities = '10,1' WHERE id = 114249;  -- Supreme Laochsmith Psorin
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '10,1' WHERE id = 114427;  -- Talgixn Fe`Dhar
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '10,1' WHERE id = 114432;  -- a shambling cube
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1' WHERE id = 114434;  -- Riran Fe`Dhar
UPDATE npc_types SET level = 45, AC = 169, hp = 6709, mindmg = 45, maxdmg = 146, attack_delay = 22, special_abilities = '10,1' WHERE id = 114435;  -- Pyrox
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114436;  -- Elder Hajnix
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '10,1' WHERE id = 114438;  -- Placlis
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114439;  -- Laoch Yailin
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 114441;  -- Quadrix Velic
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '10,1' WHERE id = 114443;  -- Tyddyn Fe`Dhar
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '' WHERE id = 114445;  -- Deoryn Fe`Dhar
UPDATE npc_types SET level = 62, AC = 200, hp = 20000, mindmg = 110, maxdmg = 236, attack_delay = 16, special_abilities = '10,1' WHERE id = 114446;  -- Laoch Drixnal
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '10,1' WHERE id = 114447;  -- Tonvan Fe`Dhar
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 114452;  -- Laoch Nablibx
UPDATE npc_types SET level = 47, AC = 177, hp = 12761, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '10,1' WHERE id = 114458;  -- Vobryn Fe`Dhar
UPDATE npc_types SET level = 59, AC = 200, hp = 17000, mindmg = 107, maxdmg = 227, attack_delay = 20, special_abilities = '10,1' WHERE id = 114459;  -- Laoch Maljix
UPDATE npc_types SET level = 47, AC = 177, hp = 12761, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '10,1' WHERE id = 114461;  -- Taegria Fe`Dhar
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '10,1' WHERE id = 114474;  -- Talon Velic
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114476;  -- Laoch Jaklor
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '10,1' WHERE id = 114478;  -- Dyr Fe`Dhar
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '10,1' WHERE id = 114479;  -- Vellyn Fe`Dhar
UPDATE npc_types SET level = 61, AC = 200, hp = 19000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '10,1' WHERE id = 114485;  -- Laoch Laeor
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '10,1' WHERE id = 114488;  -- Morachii Fe`Dhar
UPDATE npc_types SET level = 61, AC = 200, hp = 19000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '10,1' WHERE id = 114489;  -- Laoch Drazifs
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '5,1^6,1^10,1^13,1^14,1^15,1^17,1' WHERE id = 114492;  -- a kromzek spy
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '10,1' WHERE id = 114494;  -- Jaelk
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 114501;  -- Laoch Juklax
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '10,1' WHERE id = 114502;  -- a Dalgortha
UPDATE npc_types SET level = 61, AC = 200, hp = 19000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '10,1' WHERE id = 114507;  -- Laoch Aewern
UPDATE npc_types SET level = 58, AC = 200, hp = 16000, mindmg = 106, maxdmg = 224, attack_delay = 20, special_abilities = '10,1' WHERE id = 114512;  -- Laoch Yralix
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '10,1' WHERE id = 114514;  -- Glydoc Fe`Dhar
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '10,1' WHERE id = 114516;  -- Talnifs
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114525;  -- a Dalgortha
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114526;  -- Elder Kajind
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114530;  -- Elder Kalur
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114538;  -- Laoch Zelnair
UPDATE npc_types SET level = 64, AC = 200, hp = 24000, mindmg = 112, maxdmg = 242, attack_delay = 16, special_abilities = '12,1^10,1' WHERE id = 114543;  -- Laoch Chief Seti
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 16, special_abilities = '1,1^10,1' WHERE id = 114545;  -- a large velium statue
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '10,1' WHERE id = 114547;  -- Laoch Yubtin
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 114548;  -- Laoch Yilnor
UPDATE npc_types SET level = 61, AC = 200, hp = 19000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '10,1' WHERE id = 114560;  -- Laoch Ealkiq
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 114562;  -- Laoch Salthz
UPDATE npc_types SET level = 59, AC = 200, hp = 17000, mindmg = 107, maxdmg = 227, attack_delay = 20, special_abilities = '10,1' WHERE id = 114563;  -- Laoch Zialben
UPDATE npc_types SET level = 63, AC = 200, hp = 22000, mindmg = 111, maxdmg = 239, attack_delay = 16, special_abilities = '12,1^10,1' WHERE id = 114564;  -- The Seer
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 114568;  -- Laoch Uljux
UPDATE npc_types SET level = 62, AC = 200, hp = 20000, mindmg = 110, maxdmg = 236, attack_delay = 16, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1' WHERE id = 114570;  -- Lignark
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '10,1' WHERE id = 114573;  -- Elyshum Fe`Dhar
UPDATE npc_types SET level = 58, AC = 200, hp = 16000, mindmg = 106, maxdmg = 224, attack_delay = 20, special_abilities = '10,1' WHERE id = 114577;  -- Laoch Sabtooth
UPDATE npc_types SET level = 52, AC = '200', hp = '16480', mindmg = '100', maxdmg = '206', attack_delay = '20', special_abilities = '6,1^14,1^16,1^21,1^10,1' WHERE id = 117014;  -- Yvolcarn
UPDATE npc_types SET level = 65, AC = 200, hp = 100000, mindmg = 240, maxdmg = 450, attack_delay = 16, special_abilities = '1,1^13,1^14,1^15,1^16,1^17,1^31,1' WHERE id = 117073;  -- Kelorek`Dar
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 30, special_abilities = '' WHERE id = 118138;  -- Kromrif Spearman
UPDATE npc_types SET level = 65, AC = 200, hp = 285000, mindmg = 226, maxdmg = 445, attack_delay = 16, special_abilities = '1,1^2,1^5,1,25,2,50^6,1^10,1^13,1^14,1^15,1^17,1^21,1' WHERE id = 118145;  -- Narandi the Wretched
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 30, special_abilities = '' WHERE id = 118158;  -- Kromrif Warlord
UPDATE npc_types SET level = 64, AC = 200, hp = 101000, mindmg = 312, maxdmg = 540, attack_delay = 16, special_abilities = '1,1^2,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 119112;  -- Wuoshi
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 120000;  -- Scout Charisa
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '10,1' WHERE id = 120001;  -- a velium hound
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '10,1' WHERE id = 120002;  -- a velium hound
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '10,1' WHERE id = 120003;  -- a velium hound
UPDATE npc_types SET level = 53, AC = 200, hp = 31750, mindmg = 101, maxdmg = 302, attack_delay = 20, special_abilities = '1,1^6,1^10,1^13,1^14,1^17,1^36,1' WHERE id = 120004;  -- Bratavar
UPDATE npc_types SET level = 70, AC = 200, hp = 122000, mindmg = 350, maxdmg = 425, attack_delay = 16, special_abilities = '1,1^2,1^5,1,25,2,50^7,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 120005;  -- Sontalak
UPDATE npc_types SET level = 53, AC = 200, hp = 22750, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^6,1^10,1^13,1^14,1^17,1' WHERE id = 120008;  -- Vraptin
UPDATE npc_types SET level = 61, AC = 200, hp = 19000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '1,1^10,1' WHERE id = 120010;  -- an ice burrower
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '10,1' WHERE id = 120011;  -- a glacier mastodon
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '10,1' WHERE id = 120013;  -- a cragwyrm
UPDATE npc_types SET level = 47, AC = 177, hp = 12761, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '10,1' WHERE id = 120021;  -- a Velious Drake
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '10,1' WHERE id = 120023;  -- a cragwyrm
UPDATE npc_types SET level = 52, AC = 200, hp = 22750, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^6,1^10,1^13,1^14,1' WHERE id = 120024;  -- Gafala
UPDATE npc_types SET level = 50, AC = 200, hp = 8801, mindmg = 68, maxdmg = 160, attack_delay = 20, special_abilities = '10,1' WHERE id = 120032;  -- a cragwyrm
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '10,1' WHERE id = 120033;  -- a cragwyrm
UPDATE npc_types SET level = 55, AC = 200, hp = 33750, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^7,1^10,1^14,1^17,1^10,1' WHERE id = 120035;  -- Guardian Kozzalym
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1' WHERE id = 120039;  -- a wyvern
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '10,1' WHERE id = 120040;  -- a wyvern
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1' WHERE id = 120045;  -- a wyvern huntress
UPDATE npc_types SET level = 66, AC = 200, hp = 31500, mindmg = 161, maxdmg = 414, attack_delay = 16, special_abilities = '5,1^6,1^10,1^13,1^14,1^17,1' WHERE id = 120048;  -- Tantor
UPDATE npc_types SET level = 52, AC = 200, hp = 22750, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^6,1^10,1^13,1^14,1^17,1' WHERE id = 120053;  -- Honvar
UPDATE npc_types SET level = 62, AC = 200, hp = 20000, mindmg = 110, maxdmg = 236, attack_delay = 16, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^17,1' WHERE id = 120056;  -- Jen Sapara
UPDATE npc_types SET level = 50, AC = 200, hp = 8800, mindmg = 68, maxdmg = 161, attack_delay = 20, special_abilities = '10,1' WHERE id = 120058;  -- a wyvern hunter
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1' WHERE id = 120059;  -- a wyvern hunter
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '10,1' WHERE id = 120060;  -- a wyvern hunter
UPDATE npc_types SET level = 53, AC = 400, hp = 35750, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^17,1' WHERE id = 120061;  -- Amcilla
UPDATE npc_types SET level = 61, AC = 200, hp = 19000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '10,1' WHERE id = 120069;  -- Breezeboot Swordrattler
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '10,1' WHERE id = 120070;  -- a cragwyrm
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 154, attack_delay = 22, special_abilities = '10,1' WHERE id = 120071;  -- a Velious Drake
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '10,1' WHERE id = 120072;  -- a Velious Drake
UPDATE npc_types SET level = 47, AC = 177, hp = 12761, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '10,1' WHERE id = 120075;  -- a drake
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '10,1' WHERE id = 120082;  -- a rogue dire wolf
UPDATE npc_types SET level = 70, AC = 200, hp = 160000, mindmg = 336, maxdmg = 540, attack_delay = 16, special_abilities = '1,1^2,1^3,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 120084;  -- Klandicar
UPDATE npc_types SET level = 52, AC = 200, hp = 30750, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^6,1^13,1^14,1' WHERE id = 120085;  -- Yal
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 30, special_abilities = '1,1^13,1^14,1' WHERE id = 120087;  -- Myga
UPDATE npc_types SET level = 66, AC = 200, hp = 31500, mindmg = 101, maxdmg = 264, attack_delay = 16, special_abilities = '1,1^6,1^10,1^13,1^14,1^17,1' WHERE id = 120089;  -- Tsiraka
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '10,1' WHERE id = 120095;  -- a drake
UPDATE npc_types SET level = 65, AC = 200, hp = 28500, mindmg = 226, maxdmg = 449, attack_delay = 16, special_abilities = '3,1^14,1^17,1' WHERE id = 120099;  -- Strong Horn
UPDATE npc_types SET level = 54, AC = 200, hp = 32750, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^6,1^13,1^14,1^17,1^10,1' WHERE id = 120100;  -- Crial
UPDATE npc_types SET level = 61, AC = 200, hp = 19000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '' WHERE id = 120102;  -- Icehackle
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 30, special_abilities = '1,1^10,1^13,1^14,1^17,1' WHERE id = 120107;  -- Onava
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '10,1' WHERE id = 120109;  -- a drake
UPDATE npc_types SET level = 57, AC = 200, hp = 25750, mindmg = 105, maxdmg = 250, attack_delay = 18, special_abilities = '1,1^10,1^13,1^14,1^17,1' WHERE id = 120114;  -- Neordla
UPDATE npc_types SET level = 51, AC = 200, hp = 30000, mindmg = 99, maxdmg = 219, attack_delay = 18, special_abilities = '1,1^13,1^14,1' WHERE id = 120120;  -- Gangel
UPDATE npc_types SET level = 65, AC = 200, hp = 70000, mindmg = 225, maxdmg = 559, attack_delay = 18, special_abilities = '1,1^3,1^5,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 120126;  -- Melalafen
UPDATE npc_types SET level = 48, AC = 181, hp = 14455, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '' WHERE id = 123002;  -- a voracious hatchling
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '' WHERE id = 123003;  -- a voracious hatchling
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '' WHERE id = 123004;  -- a phase spider
UPDATE npc_types SET level = 48, AC = 181, hp = 14455, mindmg = 48, maxdmg = 154, attack_delay = 22, special_abilities = '' WHERE id = 123006;  -- a phase spider
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123007;  -- a Paebala Rebel
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '' WHERE id = 123008;  -- a phase spider
UPDATE npc_types SET level = 58, AC = 200, hp = 16000, mindmg = 106, maxdmg = 224, attack_delay = 20, special_abilities = '' WHERE id = 123009;  -- a Chetari Warrior
UPDATE npc_types SET level = 70, AC = 200, hp = 1002000, mindmg = 960, maxdmg = 7200, attack_delay = 16, special_abilities = '1,1^7,1^10,1^20,1^21,1' WHERE id = 123011;  -- Jaled Dar`s shade
UPDATE npc_types SET level = 47, AC = 177, hp = 12761, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '' WHERE id = 123014;  -- a phase spider
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 104, maxdmg = 218, attack_delay = 20, special_abilities = '' WHERE id = 123015;  -- a dragon construct
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123017;  -- an entropy serpent
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '' WHERE id = 123023;  -- a Chetari guard
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '' WHERE id = 123024;  -- a Chetari Scavenger
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '' WHERE id = 123025;  -- a Chetari worker
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123026;  -- a Chetari Dominator
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '' WHERE id = 123028;  -- a Chetari worker
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '' WHERE id = 123029;  -- a Chetari worker
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '' WHERE id = 123031;  -- a Chetari Warrior
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '' WHERE id = 123036;  -- Vilefang
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '' WHERE id = 123037;  -- a Chetari servant
UPDATE npc_types SET level = 48, AC = 181, hp = 14455, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '' WHERE id = 123038;  -- a Chetari guard
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123042;  -- a carrion bat
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '' WHERE id = 123043;  -- a Chetari neophyte
UPDATE npc_types SET level = 66, AC = 200, hp = 30000, mindmg = 101, maxdmg = 264, attack_delay = 16, special_abilities = '' WHERE id = 123045;  -- Neb
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '' WHERE id = 123046;  -- an entropy serpent
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '' WHERE id = 123048;  -- a Chelaki
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123049;  -- a lava keeper
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '' WHERE id = 123052;  -- a Paebala warrior
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '' WHERE id = 123056;  -- an escaped worker
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '' WHERE id = 123059;  -- an escaped worker
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 154, attack_delay = 22, special_abilities = '' WHERE id = 123061;  -- a Paebala warrior
UPDATE npc_types SET level = 46, AC = 173, hp = 7458, mindmg = 46, maxdmg = 148, attack_delay = 22, special_abilities = '' WHERE id = 123063;  -- a Chetari adolescent
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '' WHERE id = 123064;  -- a Chetari guard
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '' WHERE id = 123065;  -- a Chelaki
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '' WHERE id = 123066;  -- a Chetari warrior
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '' WHERE id = 123068;  -- a Chetari hunter
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123069;  -- a Chetari master
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '' WHERE id = 123070;  -- a Chetari Deathbinder
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '' WHERE id = 123071;  -- a Chelaki
UPDATE npc_types SET level = 50, AC = 200, hp = 8800, mindmg = 68, maxdmg = 160, attack_delay = 20, special_abilities = '' WHERE id = 123072;  -- a Chetari guard
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '' WHERE id = 123073;  -- a Chelaki
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123077;  -- a Chelaki
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 151, attack_delay = 22, special_abilities = '' WHERE id = 123079;  -- a Chetari adolescent
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 104, maxdmg = 218, attack_delay = 20, special_abilities = '' WHERE id = 123080;  -- a Chetari guard
UPDATE npc_types SET level = 58, AC = 200, hp = 16000, mindmg = 106, maxdmg = 224, attack_delay = 20, special_abilities = '' WHERE id = 123081;  -- a Chetari guard
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '' WHERE id = 123083;  -- a carrion bat
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '' WHERE id = 123084;  -- a Chelaki
UPDATE npc_types SET level = 48, AC = 181, hp = 14455, mindmg = 48, maxdmg = 154, attack_delay = 22, special_abilities = '' WHERE id = 123086;  -- a Chetari hunter
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '' WHERE id = 123087;  -- a Chetari Deathbinder
UPDATE npc_types SET level = 47, AC = 177, hp = 12760, mindmg = 47, maxdmg = 152, attack_delay = 22, special_abilities = '' WHERE id = 123089;  -- a voracious hatchling
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '' WHERE id = 123091;  -- Seeker Bulava
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 104, maxdmg = 218, attack_delay = 20, special_abilities = '' WHERE id = 123094;  -- a Chetari Warrior
UPDATE npc_types SET level = 58, AC = 200, hp = 16000, mindmg = 106, maxdmg = 224, attack_delay = 20, special_abilities = '' WHERE id = 123095;  -- a Chetari warrior
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '' WHERE id = 123096;  -- a Chetari neophyte
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123097;  -- a dragon construct
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '' WHERE id = 123100;  -- a dragon construct
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 104, maxdmg = 218, attack_delay = 20, special_abilities = '' WHERE id = 123101;  -- a Chetari warrior
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '' WHERE id = 123106;  -- a Paebala rebel
UPDATE npc_types SET level = 70, AC = 200, hp = 100000, mindmg = 155, maxdmg = 315, attack_delay = 16, special_abilities = '' WHERE id = 123115;  -- Zlandicar
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '' WHERE id = 123132;  -- a swarming beetle
UPDATE npc_types SET level = 66, AC = 200, hp = 45000, mindmg = 198, maxdmg = 315, attack_delay = 19, special_abilities = '1,1^7,1^14,1' WHERE id = 123149;  -- Vaniki
UPDATE npc_types SET level = 60, AC = 500, hp = 150000, mindmg = 250, maxdmg = 650, attack_delay = 17, special_abilities = '1,1^2,1^3,1^10,1^21,1^26,1' WHERE id = 123247;  -- Garzicor`s Wraith
UPDATE npc_types SET level = 66, AC = 200, hp = 180000, mindmg = 450, maxdmg = 750, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124001;  -- Ikatiar the Venom
UPDATE npc_types SET level = 66, AC = 200, hp = 150000, mindmg = 450, maxdmg = 750, attack_delay = 16, special_abilities = '1,1^2,1^7,1^8,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124004;  -- Eashen of the Sky
UPDATE npc_types SET level = 65, AC = 200, hp = 120000, mindmg = 332, maxdmg = 807, attack_delay = 16, special_abilities = '1,1^2,1^5,1^7,1' WHERE id = 124006;  -- Quellod Earthspirit
UPDATE npc_types SET level = 66, AC = 200, hp = 270000, mindmg = 402, maxdmg = 960, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124008;  -- Lord Feshlak
UPDATE npc_types SET level = 65, AC = 200, hp = 110000, mindmg = 225, maxdmg = 700, attack_delay = 16, special_abilities = '1,1^2,1^3,1^5,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1' WHERE id = 124009;  -- Malteor Flamecaller
UPDATE npc_types SET level = 66, AC = 200, hp = 420000, mindmg = 450, maxdmg = 900, attack_delay = 16, special_abilities = '1,1^2,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124010;  -- Aaryonar
UPDATE npc_types SET level = 70, AC = 200, hp = 285000, mindmg = 450, maxdmg = 716, attack_delay = 16, special_abilities = '1,1^2,1^3,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124011;  -- Dagarn the Destroyer
UPDATE npc_types SET level = 66, AC = 200, hp = 500000, mindmg = 350, maxdmg = 1200, attack_delay = 16, special_abilities = '1,1^2,1^7,1^8,1^13,1^14,1^15,1^16,1^17,1^21,1^42,1' WHERE id = 124017;  -- Lord Vyemm
UPDATE npc_types SET level = 65, AC = 200, hp = 120000, mindmg = 225, maxdmg = 700, attack_delay = 16, special_abilities = '1,1^2,1^5,1^6,1^10,1^15,1^16,1^17,1' WHERE id = 124018;  -- Cyndor Lightningfang
UPDATE npc_types SET level = 66, AC = 200, hp = 201500, mindmg = 440, maxdmg = 600, attack_delay = 16, special_abilities = '1,1^2,1^8,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^42,1' WHERE id = 124020;  -- Lendiniara the Keeper
UPDATE npc_types SET level = 63, AC = 200, hp = 53000, mindmg = 111, maxdmg = 239, attack_delay = 16, special_abilities = '1,1^2,1^7,1^8,1^10,1' WHERE id = 124026;  -- an ancient tigerclaw racnar
UPDATE npc_types SET level = 45, AC = 169, hp = 6709, mindmg = 45, maxdmg = 146, attack_delay = 22, special_abilities = '10,1' WHERE id = 124033;  -- a shard wyvern hatchling
UPDATE npc_types SET level = 66, AC = 200, hp = 350000, mindmg = 450, maxdmg = 900, attack_delay = 16, special_abilities = '1,1^2,1^7,1^8,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124037;  -- Dozekar the Cursed
UPDATE npc_types SET level = 60, AC = 200, hp = 19000, mindmg = 240, maxdmg = 500, attack_delay = 16, special_abilities = '1,1^2,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 124040;  -- Casalen
UPDATE npc_types SET level = 62, AC = 200, hp = 25000, mindmg = 110, maxdmg = 296, attack_delay = 16, special_abilities = '1,1^2,1^10,1' WHERE id = 124048;  -- a glimmer drake
UPDATE npc_types SET level = 65, AC = 200, hp = 120000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '1,1^2,1^5,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1' WHERE id = 124051;  -- A Sky Defender
UPDATE npc_types SET level = 66, AC = 200, hp = 310000, mindmg = 250, maxdmg = 562, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^17,1^21,1' WHERE id = 124071;  -- Cekenar
UPDATE npc_types SET level = 66, AC = 200, hp = 150000, mindmg = 450, maxdmg = 750, attack_delay = 16, special_abilities = '1,1^2,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124072;  -- Jorlleag
UPDATE npc_types SET level = 66, AC = 200, hp = 120000, mindmg = 440, maxdmg = 675, attack_delay = 16, special_abilities = '1,1^2,1^3,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124073;  -- Zlexak
UPDATE npc_types SET level = 66, AC = 200, hp = 465000, mindmg = 209, maxdmg = 950, attack_delay = 16, special_abilities = '1,1^2,1^6,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124074;  -- Lord Kreizenn
UPDATE npc_types SET level = 66, AC = 200, hp = 350000, mindmg = 273, maxdmg = 950, attack_delay = 16, special_abilities = '1,1^2,1^7,1^8,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124075;  -- Sevalak
UPDATE npc_types SET level = 66, AC = 200, hp = 400000, mindmg = 440, maxdmg = 600, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124076;  -- Lady Nevederia
UPDATE npc_types SET level = 66, AC = 200, hp = 200000, mindmg = 308, maxdmg = 950, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124077;  -- Lady Mirenilla
UPDATE npc_types SET level = 65, AC = 200, hp = 120000, mindmg = 113, maxdmg = 245, attack_delay = 16, special_abilities = '1,1^2,1^5,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1' WHERE id = 124079;  -- A Lava Defender
UPDATE npc_types SET level = 59, AC = 200, hp = 17750, mindmg = 107, maxdmg = 227, attack_delay = 20, special_abilities = '1,1^2,1^3,1^10,1' WHERE id = 124087;  -- Theldek the Stinger
UPDATE npc_types SET level = 61, AC = 200, hp = 45000, mindmg = 109, maxdmg = 233, attack_delay = 16, special_abilities = '1,1^2,1^3,1^10,1^12,1' WHERE id = 124095;  -- a raging wyvern
UPDATE npc_types SET level = 60, AC = 200, hp = 19000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 124097;  -- a cerulean guardian
UPDATE npc_types SET level = 60, AC = 200, hp = 45000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '1,1^2,1^10,1^12,1' WHERE id = 124098;  -- a shimmer drake
UPDATE npc_types SET level = 62, AC = 200, hp = 45000, mindmg = 110, maxdmg = 236, attack_delay = 16, special_abilities = '1,1^2,1^10,1^12,1' WHERE id = 124100;  -- a shimmer drake
UPDATE npc_types SET level = 66, AC = 200, hp = 175000, mindmg = 450, maxdmg = 650, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124103;  -- Lord Koi`Doken
UPDATE npc_types SET level = 66, AC = 200, hp = 181000, mindmg = 250, maxdmg = 463, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124104;  -- Telkorenar
UPDATE npc_types SET level = 66, AC = 200, hp = 140000, mindmg = 272, maxdmg = 630, attack_delay = 16, special_abilities = '1,1^2,1^3,1^6,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 124105;  -- Gozzrem
UPDATE npc_types SET level = 65, AC = 200, hp = 120000, mindmg = 225, maxdmg = 700, attack_delay = 16, special_abilities = '1,1^2,1^5,1^13,1^14,1^16,1^17,1' WHERE id = 124106;  -- Kalkar of the Maelstrom
UPDATE npc_types SET level = 62, AC = 200, hp = 25000, mindmg = 110, maxdmg = 296, attack_delay = 16, special_abilities = '1,1^2,1^10,1' WHERE id = 124127;  -- a glimmer drake
UPDATE npc_types SET level = 70, AC = 200, hp = 800000, mindmg = 680, maxdmg = 954, attack_delay = 16, special_abilities = '1,1^2,1^5,1^7,1^8,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1^42,1' WHERE id = 124155;  -- Vulak`Aerr
UPDATE npc_types SET level = 48, AC = 209, hp = 10750, mindmg = 68, maxdmg = 120, attack_delay = 20, special_abilities = '10,1' WHERE id = 126154;  -- Guard McSprayel
UPDATE npc_types SET level = 64, AC = 425, hp = 1000000, mindmg = 89, maxdmg = 129, attack_delay = 14, special_abilities = '1,1^2,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1' WHERE id = 126160;  -- Bristlebane
UPDATE npc_types SET level = 63, AC = 325, hp = 24750, mindmg = 95, maxdmg = 179, attack_delay = 14, special_abilities = '1,1^10,1' WHERE id = 126210;  -- My Right Hand
UPDATE npc_types SET level = 55, AC = 238, hp = 13750, mindmg = 65, maxdmg = 127, attack_delay = 17, special_abilities = '1,1^10,1' WHERE id = 126214;  -- Raisin
UPDATE npc_types SET level = 55, AC = 238, hp = 13750, mindmg = 65, maxdmg = 127, attack_delay = 17, special_abilities = '1,1^10,1' WHERE id = 126218;  -- Walnut
UPDATE npc_types SET level = 55, AC = 238, hp = 13750, mindmg = 55, maxdmg = 110, attack_delay = 17, special_abilities = '1,1^10,1^11,1' WHERE id = 126225;  -- Doobis
UPDATE npc_types SET level = 55, AC = 238, hp = 16750, mindmg = 55, maxdmg = 120, attack_delay = 17, special_abilities = '1,1^10,1' WHERE id = 126247;  -- Donk
UPDATE npc_types SET level = 55, AC = 238, hp = 13500, mindmg = 55, maxdmg = 110, attack_delay = 17, special_abilities = '1,1^10,1^11,1' WHERE id = 126278;  -- Dabbis
UPDATE npc_types SET level = 65, AC = 279, hp = 28500, mindmg = 226, maxdmg = 449, attack_delay = 27, special_abilities = '10,1' WHERE id = 126296;  -- Ferjeneror
UPDATE npc_types SET level = 55, AC = 238, hp = 13750, mindmg = 55, maxdmg = 110, attack_delay = 17, special_abilities = '1,1^10,1^11,1' WHERE id = 126297;  -- Abbis
UPDATE npc_types SET level = 55, AC = 375, hp = 18000, mindmg = 78, maxdmg = 157, attack_delay = 17, special_abilities = '1,1^10,1' WHERE id = 126312;  -- a white stallion
UPDATE npc_types SET level = 55, AC = 238, hp = 13750, mindmg = 68, maxdmg = 193, attack_delay = 17, special_abilities = '1,1^10,1' WHERE id = 126365;  -- Life
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1^10,1' WHERE id = 127007;  -- Guardian of Tunare
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 159, maxdmg = 315, attack_delay = 20, special_abilities = '10,1' WHERE id = 127008;  -- a spirit flux wolf
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 153, maxdmg = 305, attack_delay = 20, special_abilities = '10,1' WHERE id = 127009;  -- a spirit flux wolf
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 156, maxdmg = 310, attack_delay = 20, special_abilities = '10,1' WHERE id = 127010;  -- a spirit flux wolf
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 162, maxdmg = 320, attack_delay = 20, special_abilities = '10,1' WHERE id = 127011;  -- a spirit flux wolf
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 168, maxdmg = 330, attack_delay = 20, special_abilities = '1,1^2,1^6,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127014;  -- a mosscovered treant
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 650, maxdmg = 800, attack_delay = 16, special_abilities = '1,1^2,1^3,1^5,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127015;  -- Undogo Digolo
UPDATE npc_types SET level = 60, AC = 200, hp = 19000, mindmg = 650, maxdmg = 800, attack_delay = 16, special_abilities = '1,1^2,1^3,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127018;  -- Fayl Everstrong
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 650, maxdmg = 800, attack_delay = 16, special_abilities = '1,1^2,1^3,1^5,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127019;  -- Rumbleroot
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 650, maxdmg = 800, attack_delay = 16, special_abilities = '1,1^2,1^3,1^5,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127021;  -- Treah Greenroot
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 171, maxdmg = 335, attack_delay = 20, special_abilities = '1,1^2,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127022;  -- Grahl Strongback
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 168, maxdmg = 330, attack_delay = 20, special_abilities = '10,1' WHERE id = 127027;  -- an entoling culler
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 127028;  -- an entoling essence channeler
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 550, maxdmg = 700, attack_delay = 16, special_abilities = '10,1' WHERE id = 127029;  -- a phase puma
UPDATE npc_types SET level = 65, AC = 200, hp = 26000, mindmg = 650, maxdmg = 800, attack_delay = 16, special_abilities = '23,1^10,1' WHERE id = 127034;  -- a gleaming sphere of light
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 127036;  -- entrancing water nymph
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 156, maxdmg = 310, attack_delay = 20, special_abilities = '10,1' WHERE id = 127039;  -- Ordros assistant
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 168, maxdmg = 330, attack_delay = 20, special_abilities = '1,1^2,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127040;  -- Ordro
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 168, maxdmg = 330, attack_delay = 20, special_abilities = '10,1' WHERE id = 127041;  -- a thifling orator
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 127042;  -- Tunarean Earthmelder
UPDATE npc_types SET level = 59, AC = 200, hp = 17000, mindmg = 177, maxdmg = 345, attack_delay = 20, special_abilities = '1,1^2,1^6,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127043;  -- a thifling lord
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 165, maxdmg = 325, attack_delay = 20, special_abilities = '10,1' WHERE id = 127045;  -- a vigilant convoker
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 159, maxdmg = 315, attack_delay = 20, special_abilities = '1,1^2,1^6,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127046;  -- a mumbling totem man
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 162, maxdmg = 320, attack_delay = 20, special_abilities = '10,1' WHERE id = 127048;  -- a feral amalgam
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 159, maxdmg = 315, attack_delay = 20, special_abilities = '10,1' WHERE id = 127049;  -- a feral amalgam
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 165, maxdmg = 325, attack_delay = 20, special_abilities = '10,1' WHERE id = 127051;  -- a feral amalgam
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 165, maxdmg = 325, attack_delay = 20, special_abilities = '10,1' WHERE id = 127052;  -- a feral amalgam
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 159, maxdmg = 315, attack_delay = 20, special_abilities = '10,1' WHERE id = 127053;  -- a sylvan protector
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 162, maxdmg = 320, attack_delay = 20, special_abilities = '10,1' WHERE id = 127055;  -- a sylvan protector
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '10,1' WHERE id = 127057;  -- an entoling essence conduit
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 159, maxdmg = 315, attack_delay = 20, special_abilities = '10,1' WHERE id = 127059;  -- a feral amalgam
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 165, maxdmg = 325, attack_delay = 20, special_abilities = '10,1' WHERE id = 127061;  -- a sylvan protector
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 171, maxdmg = 335, attack_delay = 20, special_abilities = '1,1^2,1^6,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127063;  -- a bloodthorned spectre
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 153, maxdmg = 305, attack_delay = 20, special_abilities = '10,1' WHERE id = 127064;  -- a sanguine kodiak
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 159, maxdmg = 315, attack_delay = 20, special_abilities = '10,1' WHERE id = 127065;  -- a sanguine kodiak
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 156, maxdmg = 310, attack_delay = 20, special_abilities = '10,1' WHERE id = 127066;  -- a sanguine kodiak
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 165, maxdmg = 325, attack_delay = 20, special_abilities = '1,1^2,1^6,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127071;  -- a spirit stalker
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 153, maxdmg = 305, attack_delay = 20, special_abilities = '10,1' WHERE id = 127078;  -- a rolling plains steed
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 147, maxdmg = 256, attack_delay = 22, special_abilities = '10,1' WHERE id = 127079;  -- a rolling plains steed
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 153, maxdmg = 305, attack_delay = 20, special_abilities = '10,1' WHERE id = 127080;  -- a rolling plains steed
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 156, maxdmg = 310, attack_delay = 20, special_abilities = '10,1' WHERE id = 127083;  -- a rolling plains steed
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 144, maxdmg = 251, attack_delay = 22, special_abilities = '10,1' WHERE id = 127084;  -- a rolling plains steed
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 156, maxdmg = 310, attack_delay = 20, special_abilities = '10,1' WHERE id = 127085;  -- a rolling plains steed
UPDATE npc_types SET level = 48, AC = 181, hp = 14455, mindmg = 144, maxdmg = 251, attack_delay = 22, special_abilities = '10,1' WHERE id = 127090;  -- a rolling plains steed
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 156, maxdmg = 310, attack_delay = 20, special_abilities = '10,1' WHERE id = 127091;  -- a rolling plains steed
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 153, maxdmg = 305, attack_delay = 20, special_abilities = '10,1' WHERE id = 127092;  -- a rolling plains steed
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 165, maxdmg = 325, attack_delay = 20, special_abilities = '1,1^2,1^12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127093;  -- Farstride Unicorn
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 147, maxdmg = 255, attack_delay = 22, special_abilities = '10,1' WHERE id = 127095;  -- a rolling plains steed
UPDATE npc_types SET level = 66, AC = 200, hp = 795000, mindmg = 900, maxdmg = 925, attack_delay = 18, special_abilities = '1,1^2,1^5,1^7,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1^42,1' WHERE id = 127098;  -- Tunare
UPDATE npc_types SET level = 50, AC = 200, hp = 8801, mindmg = 150, maxdmg = 261, attack_delay = 20, special_abilities = '12,1^13,1^14,1^15,1^16,1^17,1^10,1' WHERE id = 127104;  -- a whorl of natural energy
UPDATE npc_types SET level = 70, AC = 400, hp = 352000, mindmg = 285, maxdmg = 785, attack_delay = 17, special_abilities = '1,1^2,1^3,1^6,1^10,1^13,1^14,1^15,1^16,1^17,1^21,1^26,1' WHERE id = 128091;  -- Ventani the Warder
UPDATE npc_types SET level = 66, AC = 283, hp = 31098, mindmg = 182, maxdmg = 428, attack_delay = 30, special_abilities = '2,1^3,1^5,1^10,1' WHERE id = 128101;  -- an ancient sentry
UPDATE npc_types SET level = 69, AC = 350, hp = 250000, mindmg = 240, maxdmg = 565, attack_delay = 16, special_abilities = '1,1^2,1^5,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^26,1^31,1' WHERE id = 128120;  -- Master of the Guard
UPDATE npc_types SET level = 70, AC = 350, hp = 350000, mindmg = 204, maxdmg = 615, attack_delay = 20, special_abilities = '1,1^2,1^7,1^10,1^12,1^13,1^14,1^15,1^16,1^17,1^26,1^31,1' WHERE id = 128125;  -- The Progenitor
UPDATE npc_types SET level = 70, AC = 350, hp = 350000, mindmg = 292, maxdmg = 625, attack_delay = 20, special_abilities = '1,1^2,1^3,1^7,1^10,1^13,1^14,1^15,1^16,1^17,1^26,1^31,1' WHERE id = 128132;  -- The Final Arbiter
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 154, attack_delay = 22, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129001;  -- Sentry Ellison
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129002;  -- an avalanche golem
UPDATE npc_types SET level = 70, AC = 200, hp = 352000, mindmg = 215, maxdmg = 490, attack_delay = 25, special_abilities = '1,1^2,1^3,1^7,1^12,1^13,1^14,1^15,1^17,1^21,1^10,1' WHERE id = 129003;  -- Dain Frostreaver IV
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 158, attack_delay = 22, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129004;  -- Royal Armorer Slade
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129007;  -- Frosticube
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129008;  -- Frosticube
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129009;  -- an avalanche golem
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '21,1^10,1^42,1' WHERE id = 129010;  -- a Coldain skeleton
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129011;  -- a frost spike
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129012;  -- an avalanche golem
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129013;  -- a frost spike
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129014;  -- Frosticube
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129015;  -- Frosticube
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129016;  -- a frost spike
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129017;  -- Frosticube
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '21,1^10,1^42,1' WHERE id = 129018;  -- a Coldain skeleton
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '21,1^10,1^42,1' WHERE id = 129019;  -- a coldain skeleton
UPDATE npc_types SET level = 49, AC = 185, hp = 15105, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '10,1' WHERE id = 129021;  -- Royal Scribe Kaavin
UPDATE npc_types SET level = 49, AC = 185, hp = 15106, mindmg = 49, maxdmg = 157, attack_delay = 22, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129022;  -- Grand Huntsman Darral
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '10,1' WHERE id = 129046;  -- Staff Sergeant Bayard
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129047;  -- Sentinel Saedis
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129048;  -- Sentinel Fridmar
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129049;  -- Watcher Sprin
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129050;  -- Sentinel Sheila
UPDATE npc_types SET level = 53, AC = 200, hp = 19400, mindmg = 101, maxdmg = 209, attack_delay = 20, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129051;  -- Sentinel Anderin
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129055;  -- Watcher Scots
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^2,1^6,1^10,1^20,1' WHERE id = 129056;  -- Watcher Devin
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129057;  -- Sentinel Paxin
UPDATE npc_types SET level = 48, AC = 181, hp = 14454, mindmg = 48, maxdmg = 155, attack_delay = 22, special_abilities = '21,1^10,1^42,1' WHERE id = 129065;  -- a Coldain skeleton
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129066;  -- a frost spike
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129067;  -- a frost spike
UPDATE npc_types SET level = 48, AC = 181, hp = 14455, mindmg = 48, maxdmg = 154, attack_delay = 22, special_abilities = '21,1^10,1^42,1' WHERE id = 129069;  -- a coldain skeleton
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '21,1^10,1^42,1' WHERE id = 129070;  -- a coldain skeleton
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^10,1' WHERE id = 129071;  -- an avalanche golem
UPDATE npc_types SET level = 46, AC = 173, hp = 7457, mindmg = 46, maxdmg = 149, attack_delay = 22, special_abilities = '10,1' WHERE id = 129072;  -- Councilor Icepike
UPDATE npc_types SET level = 45, AC = 169, hp = 6709, mindmg = 45, maxdmg = 146, attack_delay = 22, special_abilities = '10,1' WHERE id = 129076;  -- Councilor Glacierbane
UPDATE npc_types SET level = 55, AC = 200, hp = 32128, mindmg = 103, maxdmg = 215, attack_delay = 20, special_abilities = '10,1' WHERE id = 129081;  -- Staff Sergeant Bayard
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129082;  -- Sentinel Saedis
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129083;  -- Sentinel Fridmar
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 104, maxdmg = 218, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129084;  -- Watcher Sprin
UPDATE npc_types SET level = 52, AC = 200, hp = 16480, mindmg = 100, maxdmg = 206, attack_delay = 20, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129085;  -- Sentinel Sheila
UPDATE npc_types SET level = 51, AC = 200, hp = 16239, mindmg = 99, maxdmg = 203, attack_delay = 20, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129086;  -- Sentinel Anderin
UPDATE npc_types SET level = 56, AC = 200, hp = 14000, mindmg = 104, maxdmg = 218, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129087;  -- Watcher Scots
UPDATE npc_types SET level = 57, AC = 200, hp = 15000, mindmg = 105, maxdmg = 221, attack_delay = 20, special_abilities = '1,1^6,1^10,1^20,1' WHERE id = 129088;  -- Watcher Devin
UPDATE npc_types SET level = 54, AC = 200, hp = 27000, mindmg = 102, maxdmg = 212, attack_delay = 20, special_abilities = '1,1^6,1^20,1^10,1' WHERE id = 129089;  -- Sentinel Paxin
UPDATE npc_types SET level = 60, AC = 200, hp = 18000, mindmg = 108, maxdmg = 230, attack_delay = 16, special_abilities = '1,1^10,1' WHERE id = 129092;  -- Grizznot
UPDATE rule_values SET rule_value = 'false' WHERE rule_name = 'Combat:NPCTripleAttackInLiveRounds';
COMMIT;
