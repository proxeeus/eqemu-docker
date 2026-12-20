-- Spell audit: remove the bard bot songs the 2001 client lacks (later spells; a bot without them doesn't cast them).
-- Approved 2026-12-20. Backup: bak_bot_spells_entries_20261220_bardsongs.
DELETE FROM bot_spells_entries WHERE id = 2081;  -- Bard Bot: 4210 Fufil`s Diminishing Dirge (type 256, levels 60-127)
DELETE FROM bot_spells_entries WHERE id = 2089;  -- Bard Bot: 3682 Aria of Asceticism (type 32768, levels 45-85)
DELETE FROM bot_spells_entries WHERE id = 2213;  -- Bard Bot: 4210 Fufil`s Diminishing Dirge (type 256, levels 60-127)
DELETE FROM bot_spells_entries WHERE id = 2221;  -- Bard Bot: 3682 Aria of Asceticism (type 32768, levels 45-85)
DELETE FROM bot_spells_entries WHERE id = 2345;  -- Bard Bot: 4210 Fufil`s Diminishing Dirge (type 256, levels 60-127)
DELETE FROM bot_spells_entries WHERE id = 2353;  -- Bard Bot: 3682 Aria of Asceticism (type 32768, levels 45-85)
DELETE FROM bot_spells_entries WHERE id = 2477;  -- Bard Bot: 4210 Fufil`s Diminishing Dirge (type 256, levels 60-127)
DELETE FROM bot_spells_entries WHERE id = 2485;  -- Bard Bot: 3682 Aria of Asceticism (type 32768, levels 45-85)
DELETE FROM bot_spells_entries WHERE id = 2609;  -- bot list 711: 4210 Fufil`s Diminishing Dirge (type 256, levels 60-127)
DELETE FROM bot_spells_entries WHERE id = 2617;  -- bot list 711: 3682 Aria of Asceticism (type 32768, levels 45-85)
