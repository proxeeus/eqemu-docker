# Class mechanics assessment

2026-12-15. Server source at `53d46712b`, live database (SELECT only), all 14 class pages of the offline
P99 wiki plus its mechanics pages, and the decompiled client (`eqgame.exe`, 21 Aug 2001).

**How it was checked.** Code and data were read and compared, and the formulas were calculated side by side.
Nothing was fought or cast in game. Addresses such as `0x41d5f4` are in `eqgame.exe`.

**Status.** This describes the server *before* the fixes. A1-A10 and B1-B9 were fixed in
[proxeeus/Server#118](https://github.com/proxeeus/Server/pull/118) (merged and installed 2026-12-15), except B2 (taunt is as
intended) and the Leechcurse hit bonus in B8 (no source gives a number). D1 and D2 follow the client;
D3 and D4 are unchanged, as the client has no code for them.

**Which source wins.** The client is this server's real target, so it wins where it has the formula. The wiki
describes P99, which copies 2001 but is not the same. Where only the wiki has an answer, that is said.

## The four examples the audit started from

| Mechanic | Verdict |
|---|---|
| Monk hand to hand damage | Correct at all 60 levels (client and wiki), epic fists 9/16 included |
| Monk hand to hand delay | Matches the wiki. The client differs, see D1 |
| Rogue double backstab at 55 | Correct |
| Warrior / monk triple attack at 60 | Correct level. The chance is unproven, see D3 |
| Monk AC and weight | Formula and limits are correct (client `0x419d0f`, wiki). The weight it uses goes stale, see A6 |

## A. Wrong: the client or the code settles it

### A1. Kick, Bash, Round Kick and Flying Kick use a later formula
Client `0x41d5f4`: base damage, +1 each at skill 25, 75, 125 and 175. Bases: Kick 3, Bash 2, Round Kick 5,
Flying Kick 25. The server uses skill/10 (Flying Kick skill/9) plus item AC, and ignores its own base rules.

| Attack | Client base | Server base | Server is |
|---|---|---|---|
| Warrior Kick, 60 | 7 | 21 | 3.0x |
| Monk Kick, 60 | 7 | 25 | 3.6x |
| Warrior Bash, 60 | 6 | 24 | 4.0x |
| Paladin / Shadow Knight Bash, 60 | 6 | 20 | 3.3x |
| Round Kick, 60 | 9 | 22 | 2.4x |
| Flying Kick, 30 | 28 | 17 | 0.6x |
| Flying Kick, 60 | 29 | 25 | 0.86x |

Dragon Punch, Eagle Strike, Tiger Claw and Backstab are correct.
Where: `zone/special_attacks.cpp:79-155`, and a copy for bots at `zone/bot.cpp:7492`. The bot copy has no Round
Kick case, so it returns 0. NPCs and mercs call the same function, so a fix changes them too unless it is limited.

### A2. Slam does 1 damage for classes that have Bash
Without a shield or two-hander the Bash formula returns 0, which ends as 1 damage. The wiki says Slam uses the
Bash skill when the class has it, and 1 damage only when it does not. The client uses the same table as Bash.
Affects Ogre, Troll and Barbarian warriors and Ogre / Troll shadow knights.

### A3. Harm Touch is 40% short at 60, and easier to resist than it should be
- Client `0x420505` (spell 88): +20 per level above 40, at most +400. At 60: **1001** (the wiki agrees), server **601**.
- `Spells:UseClassicHarmTouchDamage` does not fix this: it only acts on critical hits.
- Unholy Aura: client x1.5, server +25%.
- `ResistDiff` is +25, which adds to the target's save. The wiki says -200. The client file has no resist
  adjustment, so this one rests on the wiki.

### A4. Lay on Hands can't be used on others, and lacks its scaling
- The Trilogy handler always casts on the paladin (`zone/trilogy_zone.cpp:18516`). The client's spell is
  single-target, range 50, and the wiki says it heals a target.
- Client (spell 87): +44 per level above 40. At 60: client 2801, server 1921. The wiki says 1728.

### A5. Bind Wound stops at 50% for everyone but monks
`Character:UseOldBindWound` is on, and that code gives the 70% limit only to monks (`zone/client.cpp`, `BindWound`).
The wiki gives it to anyone with skill above 200. Warrior, cleric, paladin, druid, rogue and shaman all reach 210.

### A6. Monk weight is stale until you zone
A move between bags and general slots is written to the database but not to the server's inventory in memory. The comment at
`zone/trilogy_zone.cpp:17212` says nothing reads those slots, but `CalcCurrentWeight` does, for the monk AC bonus.
A monk who drops weight keeps the penalty, and one who picks it up keeps the bonus. AC is also only recalculated
when bonuses are, so a fix needs both.

### A7. Stamina (the yellow bar) is switched off
The server sends fatigue 0 every 5 seconds, on purpose. What the client does with it:

| Event | Fatigue (0 rested, 100 exhausted) |
|---|---|
| Swing, fists or weapon under 2.6 lb | +1, one time in 3 |
| Swing, 2.6 to 5.0 lb | +1, one time in 2 |
| Swing, 5.1 to 10.0 lb | +1 |
| Swing, 10.1 lb or more | +2 |
| Jump | +10. Refused at 90 or more |
| 6 s tick, no food or no water | +1 |
| 6 s tick, running (run mode on and moving) | +1 |
| 6 s tick, in water | +1 |
| 6 s tick, unchanged since the last tick | -10 |
| Stamina spells (effect 24: Invigor -35, Extinguish Fatigue -90, Jaxan's Jig -10 and others) | by spell value |

Penalty (`0x41b9e0`): once fatigue reaches your **STA**, you lose (fatigue - STA) from base STR, DEX and AGI,
at most 10. With 100 STA or more there is never a penalty.

Lost today: the jump limit, weapon weight mattering, and Invigor / Extinguish Fatigue / Jaxan's Jig, which do nothing.
Functions: `0x480a94` tick, `0x4b3500` swings, `0x480dfb` clamp.

### A8. The warrior's berserk bonus never reaches the client or the damage
The client gives a berserk warrior +9 + level/10 STR and +level*2/5 to hit, switched by packets 0x21a9 (on) and
0x21aa (off). The server never sends them and doesn't add the STR. It does add the to-hit part.

### A9. Denon's Desperate Dirge does not scale
Client (spell 742): +10 per level above 45, at most +200, and x1.2 under Puretone. At 60: client 495, server 345.

### A10. Rogues can never assassinate
`TryAssassinate` needs a level limit that only AAs give. No AA in the database grants it and the client has no AAs.
The wiki: from 60, humanoids up to level 46, by backstab or throw.

## B. Wrong by the wiki: the client can't settle it

| # | Class | Server | Wiki | Where |
|---|---|---|---|---|
| B1 | Warrior | Berserk starts below 35% health | Below 40% (ends at 45%: correct) | `Combat:BerserkerFrenzyStart` |
| B2 | Paladin, shadow knight, ranger (a warrior's taunt always lands, on purpose) | Taunt is a flat 50% while the current target has 20% health or more. Skill and level don't count | Low chance, worse against higher levels | `Combat:ClassicTauntSystem` is off |
| B3 | All melee below 51 | Damage table subtracts 105 | 80, and it fits the wiki's logged hits (76 with a 25 damage weapon; ours stops at 70) | `GetDamageTable`, `zone/attack.cpp:6042` |
| B4 | Hide, other than rogues | Works on undead and see-invisible mobs | Plain invisibility only. That is for rogues | `Mob::IsInvisible` |
| B5 | Rogue | Minimum backstab is 2x level at 60, and 1x below 51 | 1.5x from 51, none before | `zone/attack.cpp`, `CommonOutgoingHitSuccess` |
| B6 | Cleric | Heals +5% | Greater Healing 300. The client has no class bonus | `Spells:ClericInnateHealFocus` |
| B7 | Warrior | Kick stuns from 56 | From 55 | `Combat:PCKickStunLevel` |

### B8. Disciplines
All levels match the wiki. What doesn't:

| Discipline | Server | Wiki |
|---|---|---|
| Every discipline's reuse time | Fixed | 1 minute less for each level after you get it (Evasive 15 min at 52, 7 at 60) |
| Resistant, length | 1 min | 5 min since Jan 2001 |
| Resistant, monk and rogue | +16 at 30 to +20 | +3 at 30 to +10 at 50 |
| Resistant, paladin, ranger, shadow knight, bard | +20 | +10 |
| Holyforge, length | 2 min | 5 min since Jan 2001 |
| Puretone, length | 2 min | 4 min since Jan 2001 |
| Leechcurse | Heal only | Also hits more often since Feb 2001 |

### B9. Pets (magician, necromancer, enchanter)
Maximum hits are close to the wiki up to 49. Health is not, from 44 up:

| Pet | Server HP | Wiki HP |
|---|---|---|
| Emissary of Thule (59) | 11,960 | 2,700 |
| Greater Vocaration: Earth (57) | 13,654 | 3,000-3,200 |
| Greater Vocaration: Fire (58) | 13,654 | 1,600-1,800 |
| Vocarate: Water (54) | 5,908 | 2,050-2,350 |
| Minion of Shadows (53) | 5,129 | 1,200-1,400 |
| Elementalkin, all four (4) | 142 | 37-95, by element |

- Pet level is fixed; the wiki has a range of 3 to 5 levels, rolled on each cast.
- All four elements have the same health except at 34 and 39. Earth should be highest and fire lowest.
- At 57-60, maximum hits are 8-10 above the wiki (70 against 60 for earth).

If the high-level pets were made strong on purpose, ignore this section.

Shaman and shadow knight pets share this problem and are fixed with the others.

## C. Checked and correct

- **Skill caps**: 55,479 of 55,650 class/skill/level values equal the client's. The other 171 are rogue 2H Blunt, bard
  Taunt and bard Meditate: the client's cap table has a number for them, but its character creation (`0x41cb8b`) never
  gives the class the skill, and the wiki doesn't list rogue 2H Blunt or bard Taunt. The server is right to leave them out.
  Other differences from the wiki are P99's or later patches.
- **Max HP and STA to HP**: the client's formula, all classes. It also gives the wiki's level 50 and 60 tables.
- **HP and mana regeneration**: matches the wiki tables, including Troll, Iksar and feigned monks.
- **Breath**: STA - 30, from 10 to 100, Iksar 127.
- **AC**: soft and hard caps, rogue and Iksar bonuses, AGI term.
- **Melee**: weapon damage caps by level, main-hand bonus (1H and 2H), double attack (skill + level)/500, dual wield
  (skill + level)/375, off-hand double attack from skill 150. The wiki's 400 and 475 for dual wield are its own guesses.
- **Haste**: caps and stacking, worn haste limit of 10% below 26.
- **Others**: warrior +1 magic resist per 2 levels, Ogre frontal stun immunity, ranger double bow damage from 51 on still
  targets, critical hits from 12 (warrior melee, ranger bows, rogue throws), hybrids' 3% per level faster casts above 50,
  archery damage from DEX (the wiki calls P99's STR a bug), one specialization above 50, Mend 25%.

## D. The sources disagree

| # | Question | Server | Alternative |
|---|---|---|---|
| D1 | Monk hand to hand delay | The wiki's table. Human 26, Iksar 27 at 60 | Client `0x4b326a`: human 26, **Iksar 29** at 60. Both start at 35, not 36, and at most levels from 28 to 58 humans are 1 or 2 faster |
| D2 | Mana above 200 WIS / INT | Half value. 2,776 at 60 with 255 | Client: none above 200 (2,475), and item mana capped at half of base mana. The wiki agrees with the server on the first part |
| D3 | Triple attack chance | 23% at 245 skill | Wiki: double attack check with half the skill, about 36%. The client has no triple attack code |
| D4 | Level 60 monk damage table | Own table, top 290 | Wiki: same as warrior and rogue, 285 |

## By class

| Class | Findings |
|---|---|
| Warrior | A1, A2, A5, A7, A8, B1, B3, B7, B8 |
| Cleric | A5, A7 (Invigor), B6, D2 |
| Paladin | A1, A4, A5, B2, B3, B8, D2 |
| Ranger | A1 (Kick), A7 (swings, Invigor), B2, B3, B4, B8, D2 |
| Shadow Knight | A1, A2, A3, B2, B3, B4, B8, D2 |
| Druid | A5, A7 (Invigor), D2 |
| Monk | A1, A6, A7, B3, B8, D1, D3, D4 |
| Bard | A7 (Jaxan's Jig), A9, B3, B4, B8, D2 |
| Rogue | A5, A7, A10, B3, B5, B8 |
| Shaman | A5, A7 (Invigor), D2 |
| Necromancer | B9, D2 |
| Wizard | D2 only |
| Magician | B9, D2 |
| Enchanter | B9, D2 |

Not covered: each spell's numbers (already taken from the client's spell file in October), tradeskills, faction and PvP.
