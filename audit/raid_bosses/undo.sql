-- Puts back level, HP, AC, melee and special abilities from the backup raid_bosses.sql made.
--   docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < audit/raid_bosses/undo.sql
UPDATE npc_types n JOIN bak_npc_types_20261223_raidbosses b ON b.id = n.id SET n.level = b.level, n.AC = b.AC, n.hp = b.hp, n.mindmg = b.mindmg, n.maxdmg = b.maxdmg, n.attack_delay = b.attack_delay, n.special_abilities = b.special_abilities;
UPDATE rule_values SET rule_value = 'false' WHERE rule_name = 'Combat:NPCTripleAttackInLiveRounds';  -- block 11
