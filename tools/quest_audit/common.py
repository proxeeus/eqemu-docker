"""Shared helpers: name normalisation and the zone-name map."""
import re

TRILOGY_MAX_EXPANSION = 2  # zone.expansion: 0 Classic, 1 Kunark, 2 Velious
# Zones the 2001 client has no files for (no <zone>.s3d), so no player can enter them, whatever the database's
# zone.expansion says (Jaggedpine's row says 0). They are left out of the manifests.
NOT_IN_CLIENT = {"hateplaneb", "jaggedpine", "nedaria", "shadowrest", "soldungc", "tutoriala", "tutorialb"}


def norm(name):
    """Comparison key for NPC, item and faction names.

    "Sir Lucan D`Lere", "Sir_Lucan_D-Lere" and "#Sir_Lucan_D`Lere" all give "sirlucandlere".
    """
    s = re.sub(r"^\s*(a|an|the)[\s_]+", "", (name or "").lower())
    s = re.sub(r"\bno\.?[\s_]+(?=\d)", "", s.replace("_", " "))  # wiki "Hog Key No 2", game "Hog Key # 2"
    return re.sub(r"[^a-z0-9]", "", s)


# Wiki zone names that don't reduce to the zone table's long_name. Keys are zone_key() output.
ZONE_ALIASES = {
    "qeynos": ["qeynos", "qeynos2"], "freeport": ["freportn", "freportw", "freporte"],
    "neriak": ["neriaka", "neriakb", "neriakc"], "kaladim": ["kaladima", "kaladimb"],
    "felwithe": ["felwithea", "felwitheb"], "cabilis": ["cabwest", "cabeast"],
    "commonlands": ["commons", "ecommons"], "kelethin": ["gfaydark"],
    "surefallglade": ["qrg"], "qeynosaqueducts": ["qcat"], "qeynosaqueduct": ["qcat"],
    "qeynoscatacombs": ["qcat"], "westernkarana": ["qey2hh1"], "westkarana": ["qey2hh1"],
    "northernkarana": ["northkarana"], "northkarana": ["northkarana"],
    "southernkarana": ["southkarana"], "southkarana": ["southkarana"],
    "easternkarana": ["eastkarana"], "eastkarana": ["eastkarana"],
    "highpass": ["highpass"], "neriakforeignquarter": ["neriaka"], "neriakcommons": ["neriakb"],
    "neriakthirdgate": ["neriakc"], "neriak3rdgate": ["neriakc"],
    "northerndesertofro": ["nro"], "northernro": ["nro"], "northro": ["nro"],
    "southerndesertofro": ["sro"], "southernro": ["sro"], "southro": ["sro"],
    "clanrunnyeye": ["runnyeye"], "runnyeye": ["runnyeye"], "runnyeyecitadel": ["runnyeye"],
    "beholdersmaze": ["beholder"], "gorgeofkingxorbb": ["beholder"],
    "splitpawlair": ["paw"], "infectedpaw": ["paw"], "splitpaw": ["paw"],
    "cazicthule": ["cazicthule"], "templeofcazicthule": ["cazicthule"],
    "mistmoore": ["mistmoore"], "mistmoorecastle": ["mistmoore"], "castlemistmoore": ["mistmoore"],
    "unrest": ["unrest"], "estateofunrest": ["unrest"],
    "upperguk": ["guktop"], "lowerguk": ["gukbottom"], "guk": ["guktop", "gukbottom"],
    "permafrost": ["permafrost"], "permafrostkeep": ["permafrost"],
    "kerraisland": ["kerraridge"], "kerraridge": ["kerraridge"],
    "planeofsky": ["airplane"], "planeofair": ["airplane"], "planeoffear": ["fearplane"],
    "planeofhate": ["hateplane"], "planeofgrowth": ["growthplane"], "planeofmischief": ["mischiefplane"],
    "eastcabilis": ["cabeast"], "westcabilis": ["cabwest"],
    "burningwoods": ["burningwood"], "dalnir": ["dalnir"], "cryptofdalnir": ["dalnir"],
    "howlingstones": ["charasis"], "charasis": ["charasis"], "oldsebilis": ["sebilis"],
    "sebilis": ["sebilis"], "karnors": ["karnor"], "kurns": ["kurn"],
    "templeofdroga": ["droga"], "minesofnurga": ["nurga"], "warslikswood": ["warslikswood"],
    "icewellkeep": ["thurgadinb"], "kerafyrmslair": ["sleeper"], "thurgadin": ["thurgadina"],
    "dragonnecropolis": ["necropolis"], "wakeninglands": ["wakening"], "kael": ["kael"],
    "velketorslabyrinth": ["velketor"], "towerofthefrozenshadow": ["frozenshadow"],
    "estateofunrestzone": ["unrest"], "arena": ["arena"], "butcherblock": ["butcher"],
    "everfrost": ["everfrost"], "steamfont": ["steamfont"], "chardokprerevamp": ["chardok"],
    "chardokpostrevamp": ["chardok"], "solusekseyesola": ["soldunga"], "sola": ["soldunga"],
    "solb": ["soldungb"], "newbiearea": [], "erudinatthedocks": ["erudnext"],
    "kaladiminirontoeseats": ["kaladima"],
}
NOT_A_ZONE = {"", "none", "various", "unknown", "all", "any", "na", "nbsp"}


def zone_key(text):
    s = re.sub(r"^\s*the\s+", "", text.strip().lower())
    return re.sub(r"[^a-z0-9]", "", s)


class ZoneMap:
    def __init__(self, zones):
        self.zones = {}
        for z in zones:
            if int(z["version"]) == 0:
                self.zones[z["short_name"].lower()] = z
        self.by_key = {}
        # Highest expansion first, so the original zone wins over a later revamp of the same name.
        for z in sorted(self.zones.values(), key=lambda z: (-int(z["expansion"]), int(z["zoneidnumber"]))):
            self.by_key[zone_key(z["long_name"])] = [z["short_name"].lower()]
            self.by_key.setdefault(z["short_name"].lower(), [z["short_name"].lower()])
        self.by_key.update(ZONE_ALIASES)
        self.id_to_short = {int(z["zoneidnumber"]): s for s, z in self.zones.items()}

    def resolve(self, text):
        """(zone short names, names that could not be mapped) for a wiki zone field."""
        found, unknown = [], []
        text = re.sub(r"\[\d+\]", "", text or "")
        whole = self.by_key.get(zone_key(text))
        if whole is not None:
            return list(whole), []
        for part in re.split(r",|/|;|\band\b|\bor\b|\n|\(|\)|\?", text):
            k = zone_key(part)
            if k in NOT_A_ZONE:
                continue
            hit = self.by_key.get(k)
            if hit is None:
                unknown.append(part.strip())
            else:
                found += [z for z in hit if z not in found]
        return found, unknown

    def is_trilogy(self, short):
        z = self.zones.get(short)
        return bool(z) and int(z["expansion"]) <= TRILOGY_MAX_EXPANSION
