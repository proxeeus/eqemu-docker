"""python3 -m unittest test_quest_audit   (from this folder; no database or wiki needed)"""
import os
import tempfile
import unittest

import report
import script_index as si
from common import ZoneMap, norm
from wiki_source import FACTION, js_value

ENGINE = {"events_perl": {"EVENT_SAY", "EVENT_ITEM"}, "events_lua": {"event_trade"}, "api_perl": set(), "api_lua": set()}


def parse(name, text):
    with tempfile.TemporaryDirectory() as d:
        os.mkdir(os.path.join(d, "zone"))
        p = os.path.join(d, "zone", name)
        with open(p, "wb") as f:
            f.write(text.encode())
        return si.parse(p, d, ENGINE)


class Scripts(unittest.TestCase):
    def test_perl_branches_keep_their_own_rewards(self):
        s = parse("A.pl", r'''
sub EVENT_ITEM() {
  if(plugin::check_handin(\%itemcount, 100 => 2)){#comment with } and "quote
    quest::summonitem(quest::ChooseRandom(201,202)); quest::faction(5,-3);
  } elsif ($faction <= 4) {
    if (plugin::check_handin(\%itemcount, 101 => 1) || # either
        plugin::check_handin(\%itemcount, 102 => 1)) { quest::summonitem("300"); }
  }
  # quest::summonitem(999);
}''')
        need = [[(i["id"], i["qty"]) for i in h["required_items"]] for h in s["handins"]]
        self.assertEqual(need, [[(100, 2)], [(101, 1)], [(102, 1)]])
        self.assertEqual([[i["id"] for i in h["gives"]["items"]] for h in s["handins"]], [[201, 202], [300], [300]])
        self.assertEqual(s["handins"][0]["gives"]["factions"], [{"id": 5, "value": -3}])
        self.assertEqual(s["handins"][1]["faction_gate"], ["<= 4"])
        self.assertNotIn(999, s["refs"]["item_ids"])

    def test_lua_handin(self):
        s = parse("B.lua", '''
function event_trade(e)
  local item_lib = require("items"); -- end
  if(e.other:GetFaction(e.self) < 5) then
    if(item_lib.check_turn_in(e.trade, {item1 = 10, item2 = 10, gold = 5})) then
      for i = 1, 2 do e.self:Say("end"); end
      e.other:QuestReward(e.self,0,3,0,0,77,500);
    elseif(item_lib.check_turn_in(e.trade, {gold == 10})) then
      e.other:SummonItem(88);
    end
  end
end''')
        a, b = s["handins"]
        self.assertEqual(a["required_items"], [{"id": 10, "qty": 2}])
        self.assertEqual(a["required_coin"], {"gold": 5})
        self.assertEqual([a["gives"]["items"][0]["id"], a["gives"]["exp"], a["gives"]["coin"]], [77, 500, {"silver": 3}])
        self.assertEqual(a["faction_gate"], ["< 5"])
        self.assertTrue(b["unresolved_check"])
        self.assertIn("malformed_handin", s["flags"])

    def test_handin_means_what_the_language_says(self):
        p = parse("D.pl", r"sub EVENT_ITEM { if (plugin::check_handin(\%itemcount, 5 => 1, 6 => 1, 5 => 1)) { } }")
        self.assertEqual(p["handins"][0]["required_items"], [{"id": 5, "qty": 1}, {"id": 6, "qty": 1}])
        self.assertIn("repeated_item_in_handin", p["flags"])
        l = parse("E.lua", "function event_trade(e) if(item_lib.check_turn_in(e.trade, {item1 = 5} or {item1 = 6})) then end end")
        self.assertEqual(l["handins"][0]["required_items"], [{"id": 5, "qty": 1}])
        self.assertIn("handin_alternatives_ignored", l["flags"])

    def test_event_the_server_never_calls(self):
        self.assertEqual(parse("C.pl", "sub EVENT_WAYPOINT { }")["flags"], ["event_never_called:EVENT_WAYPOINT"])


class Text(unittest.TestCase):
    def test_names(self):
        self.assertEqual(norm("#Sir_Lucan_D-Lere"), norm("Sir Lucan D`Lere"))
        self.assertEqual(js_value(r'"Toxdil\x27s_Poison"'), "Toxdil's_Poison")

    def test_faction_lines(self):
        for line, want in (("Your faction standing with Steel Warriors got better. (+5)", ("Steel Warriors", "better", "+5")),
                           ("Your faction with Storm Guard has gotten worse.", ("Storm Guard", "worse", None)),
                           ("Your faction standing with Knights of Truth has been adjusted by -2.", ("Knights of Truth", None, "-2"))):
            self.assertEqual(FACTION.match(line).groups(), want)

    def test_zones(self):
        z = ZoneMap([dict(zoneidnumber="9", short_name="freportw", long_name="West Freeport", expansion="0", version="0"),
                     dict(zoneidnumber="383", short_name="freeportwest", long_name="West Freeport", expansion="11", version="0")])
        self.assertEqual(z.resolve("West Freeport, Kelethin or Nowhere"), (["freportw", "gfaydark"], ["Nowhere"]))


class Repairs(unittest.TestCase):
    def quest(self, status, *issues):
        return {"status": status, "issues": [{"severity": s, "fixed": f} for s, f in issues]}

    def test_status_follows_the_fixes(self):
        now = report.status_now
        self.assertEqual(now(self.quest("BROKEN", ("blocks", None), ("degrades", {"date": "x"}))), "BROKEN")
        self.assertEqual(now(self.quest("BROKEN", ("blocks", {"date": "x"}), ("degrades", None))), "PARTIAL")
        self.assertEqual(now(self.quest("BROKEN", ("blocks", {"date": "x"}), ("cosmetic", None))), "COMPLETE")
        self.assertEqual(now(self.quest("REPO_ONLY_EXTRA", ("cosmetic", None))), "REPO_ONLY_EXTRA")

    def test_repaired_files_do_not_invalidate_a_result(self):
        issue = {"category": "Script", "severity": "blocks", "text": "a long enough text", "cites": ["content/quests/gone.lua:1"]}
        self.assertTrue(report.Checker(strict=False).issue("q", issue) == [])


if __name__ == "__main__":
    unittest.main()
