// navcheck: how well a walk map (.nav) covers the ground of its zone, and what that does to the NPCs there.
//
//   navcheck <zone> <map> <nav> <wtr or -> <npcs.txt> [picture.ppm]      prints one JSON object
//
// Finds ways the way the server does (PathfinderNavmesh::FindPath, NPC::AI_DoMovement, Map::FindBestZ),
// with the server's own copy of Detour. The ground to compare with is a voxel model of the zone's
// geometry, made here from every triangle the server collides with; the .nav plays no part in it.
//
// Inside, points are Detour's: (x, height, y), x and y as in the database. Output is database order.
#include <DetourCommon.h>
#include <DetourNavMesh.h>
#include <DetourNavMeshQuery.h>
#include <Recast.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <map>
#include <numeric>
#include <random>
#include <string>
#include <vector>
#include <zlib.h>
#include <glm/glm.hpp>
#include <glm/gtc/matrix_transform.hpp>
#include "zone_map.h"
using glm::vec3;
typedef std::vector<vec3> Points;

const float NOTHING = -99999.f;
const float SLOPE = getenv("SLOPE") ? atof(getenv("SLOPE")) : 50.f; // steeper ground is no ground
const float HEADROOM = 6.f;
const float REACH = 10.f;      // the server takes the nearest walk map within this many units
const float SAME_HEIGHT = 10.f;
const float BIG_HOLE = 2500.f; // square units, 50 x 50
const int   LEGS = 100;        // walks tried per wandering NPC

// ---------------------------------------------------------------- water (zone/water_map_v1.cpp, _v2.cpp)
struct Water {
#pragma pack(1)
	struct Node { int32_t n; float normal[3], split; int32_t region, special, left, right; };
#pragma pack()
	struct Box { uint32_t type; glm::mat4 inv; vec3 ext; };
	std::vector<Node> nodes;
	std::vector<Box> boxes;
	int version = 0;

	bool Load(const char *p) {
		FILE *f = fopen(p, "rb");
		if (!f) return false;
		char m[10];
		uint32_t n;
		if (fread(m, 10, 1, f) != 1 || strncmp(m, "EQEMUWATER", 10) || fread(&version, 4, 1, f) != 1 || fread(&n, 4, 1, f) != 1) { fclose(f); return version = 0, false; }
		if (version == 1) {
			nodes.resize(n);
			if (fread(nodes.data(), sizeof(Node), n, f) != n) version = 0;
		} else for (uint32_t i = 0; i < n; i++) {
			uint32_t t; float v[12];
			if (fread(&t, 4, 1, f) != 1 || fread(v, 4, 12, f) != 12) break;
			auto M = glm::translate(glm::mat4(1), vec3(v[0], v[1], v[2])) * glm::scale(glm::mat4(1), vec3(v[6], v[7], v[8]));
			const float d = 3.14159f / 180;
			M = M * glm::rotate(glm::mat4(1), v[5] * d, vec3(0, 0, 1)) * glm::rotate(glm::mat4(1), v[4] * d, vec3(0, 1, 0)) * glm::rotate(glm::mat4(1), v[3] * d, vec3(1, 0, 0));
			boxes.push_back({t, glm::inverse(M), glm::abs(vec3(v[9], v[10], v[11]))});
		}
		fclose(f);
		return version != 0;
	}
	int Type(const vec3 &p) const {
		const vec3 l(p.z, p.x, p.y); // the file's x and y are the other way round
		if (version == 2) {
			for (auto &b : boxes) {
				auto q = b.inv * glm::vec4(l, 1);
				if (std::abs(q.x) <= b.ext.x && std::abs(q.y) <= b.ext.y && std::abs(q.z) <= b.ext.z) return b.type;
			}
			return 0;
		}
		if (version != 1) return 0;
		for (int i = 1; i > 0 && i <= (int) nodes.size();) {
			auto &n = nodes[i - 1];
			if (!n.left && !n.right) return n.special;
			float d = l.x * n.normal[0] + l.y * n.normal[1] + l.z * n.normal[2] + n.split;
			if (d == 0) return 0;
			i = d > 0 ? n.left : n.right;
		}
		return 0;
	}
	bool Liquid(const vec3 &p) const { int t = Type(p); return t == 1 || t == 2 || (t == 7 && version == 2); }
};

// ---------------------------------------------------------------- rays through the zone's triangles
struct Rays {
	const std::vector<vec3> *V;
	const std::vector<unsigned> *I;
	float x0, z0, size;
	int w, h;
	std::vector<std::vector<unsigned>> cells;

	void Build(const std::vector<vec3> &v, const std::vector<unsigned> &i, vec3 lo, vec3 hi) {
		V = &v; I = &i; x0 = lo.x; z0 = lo.z;
		size = std::max(16.f, std::max(hi.x - lo.x, hi.z - lo.z) / 1000);
		w = (hi.x - lo.x) / size + 1; h = (hi.z - lo.z) / size + 1;
		cells.resize((size_t) w * h);
		for (unsigned t = 0; t < i.size(); t += 3) {
			vec3 a = glm::min(v[i[t]], glm::min(v[i[t + 1]], v[i[t + 2]])), b = glm::max(v[i[t]], glm::max(v[i[t + 1]], v[i[t + 2]]));
			for (int y = Row(a.z); y <= Row(b.z); y++) for (int x = Col(a.x); x <= Col(b.x); x++) cells[(size_t) y * w + x].push_back(t);
		}
	}
	int Col(float x) const { return std::clamp((int) floorf((x - x0) / size), 0, w - 1); }
	int Row(float z) const { return std::clamp((int) floorf((z - z0) / size), 0, h - 1); }
	void Column(float x, float z, const std::function<void(float, unsigned)> &hit) const {
		if (x < x0 || z < z0 || x > x0 + w * size || z > z0 + h * size) return;
		for (unsigned t : cells[(size_t) Row(z) * w + Col(x)]) {
			auto &a = (*V)[(*I)[t]], &b = (*V)[(*I)[t + 1]], &c = (*V)[(*I)[t + 2]];
			float d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
			if (std::abs(d) < 1e-6f) continue;
			float u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d, v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
			if (u < -1e-5f || v < -1e-5f || u + v > 1 + 1e-5f) continue;
			hit(u * a.y + v * b.y + (1 - u - v) * c.y, t);
		}
	}
	// Map::FindBestZ: the first floor below, else the first above.
	float BestZ(float x, float y, float z) const {
		float under = NOTHING, over = -NOTHING;
		z += 1;
		Column(x, y, [&](float g, unsigned) { if (g <= z) under = std::max(under, g); else over = std::min(over, g); });
		return under > NOTHING ? under : over < -NOTHING ? over : NOTHING;
	}
	bool Hits(vec3 a, vec3 b) const {
		vec3 d = b - a;
		for (int r = Row(std::min(a.z, b.z)); r <= Row(std::max(a.z, b.z)); r++) for (int c = Col(std::min(a.x, b.x)); c <= Col(std::max(a.x, b.x)); c++)
			for (unsigned t : cells[(size_t) r * w + c]) {
				auto &v0 = (*V)[(*I)[t]];
				vec3 e1 = (*V)[(*I)[t + 1]] - v0, e2 = (*V)[(*I)[t + 2]] - v0, p = glm::cross(d, e2);
				float det = glm::dot(e1, p);
				if (std::abs(det) < 1e-5f) continue;
				vec3 s = a - v0, q = glm::cross(s, e1);
				float u = glm::dot(s, p) / det, v = glm::dot(d, q) / det, k = glm::dot(e2, q) / det;
				if (u >= 0 && v >= 0 && u + v <= 1 && k > 0 && k <= 1) return true;
			}
		return false;
	}
	// Whether a straight walk between two points on the ground goes through something or off an edge.
	bool Blocked(vec3 a, vec3 b) const {
		float len = glm::length(glm::vec2(b.x - a.x, b.z - a.z));
		int n = std::max(1, (int) ceilf(len / 4));
		vec3 p = a;
		for (int i = 1; i <= n; i++) {
			vec3 q(a.x + (b.x - a.x) * i / n, 0, a.z + (b.z - a.z) * i / n);
			q.y = BestZ(q.x, q.z, p.y + 5);
			if (q.y == NOTHING || std::abs(q.y - p.y) > 8 || Hits(p + vec3(0, 4, 0), q + vec3(0, 4, 0))) return true;
			p = q;
		}
		return std::abs(p.y - b.y) > 15;
	}
};

// ---------------------------------------------------------------- the walk map
struct Nav {
	dtNavMesh *mesh = nullptr;
	dtNavMeshQuery *query = nullptr;
	dtQueryFilter filter;
	std::vector<int> base;   // first polygon of each tile
	std::vector<int> part;   // connected part each polygon belongs to, -1 when NPCs may not use it
	std::vector<double> area;
	int tiles = 0, refused = 0, polys = 0, offmesh = 0, disabled = 0;

	bool Load(const char *path) {
		FILE *f = fopen(path, "rb");
		if (!f) return false;
		char magic[9];
		uint32_t h[3];
		if (fread(magic, 9, 1, f) != 1 || strncmp(magic, "EQNAVMESH", 9) || fread(h, 12, 1, f) != 1 || h[0] != 2) { fclose(f); return false; }
		std::vector<unsigned char> in(h[1]), out(h[2]);
		bool ok = fread(in.data(), h[1], 1, f) == 1;
		fclose(f);
		uLongf n = h[2];
		if (!ok || uncompress(out.data(), &n, in.data(), h[1]) != Z_OK) return false;
		unsigned char *p = out.data();
		uint32_t count;
		memcpy(&count, p, 4); p += 4;
		dtNavMeshParams params;
		memcpy(&params, p, sizeof params); p += sizeof params;
		mesh = dtAllocNavMesh();
		if (dtStatusFailed(mesh->init(&params))) return false;
		for (uint32_t i = 0; i < count; i++) {
			uint32_t ref, size;
			memcpy(&ref, p, 4); memcpy(&size, p + 4, 4); p += 8;
			if (!ref || !size) return false;
			auto data = (unsigned char *) dtAlloc(size, DT_ALLOC_PERM);
			memcpy(data, p, size); p += size;
			tiles++;
			if (dtStatusFailed(mesh->addTile(data, size, DT_TILE_FREE_DATA, ref, 0))) refused++;
		}
		query = dtAllocNavMeshQuery();
		query->init(mesh, 4092);
		filter.setIncludeFlags(0xFFFF ^ 2048 ^ 8);
		const float cost[] = {1, 3, 5, 0, 1, 2, 2, 4, 1, .1f, .1f};
		for (int i = 0; i < 11; i++) if (i != 3) filter.setAreaCost(i, cost[i]);

		const dtNavMesh *m = mesh;
		base.resize(m->getMaxTiles() + 1);
		for (int i = 0; i < m->getMaxTiles(); i++) base[i + 1] = base[i] + (m->getTile(i)->header ? m->getTile(i)->header->polyCount : 0);
		std::vector<int> up(base.back());
		std::iota(up.begin(), up.end(), 0);
		std::function<int(int)> root = [&](int i) { while (up[i] != i) i = up[i] = up[up[i]]; return i; };
		Each([&](const dtMeshTile *t, const dtPoly *q, int id) {
			polys++;
			if (q->getType() == DT_POLYTYPE_OFFMESH_CONNECTION) offmesh++;
			if (!Usable(q)) { disabled++; return; }
			for (unsigned l = q->firstLink; l != DT_NULL_LINK; l = t->links[l].next) if (t->links[l].ref) {
				const dtMeshTile *t2; const dtPoly *q2;
				m->getTileAndPolyByRefUnsafe(t->links[l].ref, &t2, &q2);
				if (Usable(q2)) up[root(id)] = root(Id(t->links[l].ref));
			}
		});
		std::map<int, int> number;
		part.assign(base.back(), -1);
		Each([&](const dtMeshTile *t, const dtPoly *q, int id) {
			if (!Usable(q)) return;
			int k = part[id] = number.emplace(root(id), (int) number.size()).first->second;
			if (k >= (int) area.size()) area.push_back(0);
			for (int i = 2; i < q->vertCount && q->getType() == DT_POLYTYPE_GROUND; i++) {
				const float *a = &t->verts[q->verts[0] * 3], *b = &t->verts[q->verts[i - 1] * 3], *c = &t->verts[q->verts[i] * 3];
				area[k] += std::abs(dtTriArea2D(a, b, c)) / 2;
			}
		});
		return true;
	}
	void Each(const std::function<void(const dtMeshTile *, const dtPoly *, int)> &f) const {
		const dtNavMesh *m = mesh;
		for (int i = 0; i < m->getMaxTiles(); i++) if (m->getTile(i)->header)
			for (int j = 0; j < m->getTile(i)->header->polyCount; j++) f(m->getTile(i), &m->getTile(i)->polys[j], base[i] + j);
	}
	bool Usable(const dtPoly *q) const { return q->flags & filter.getIncludeFlags(); }
	int Id(dtPolyRef r) const { return base[mesh->decodePolyIdTile(r)] + mesh->decodePolyIdPoly(r); }

	// As the server does it. The height given is the NPC's own.
	dtPolyRef Nearest(vec3 p, vec3 *at = nullptr) const {
		dtPolyRef r = 0;
		const float ext[3] = {10, 200, 10};
		float q[3] = {p.x, p.y, p.z};
		query->findNearestPoly(&p.x, ext, &filter, &r, q);
		if (at) *at = vec3(q[0], q[1], q[2]);
		return r;
	}
	enum Way { Fine, None, Stuck, Partly, TooLong };
	// Stuck: some way, then a straight line. Partly: some way, then it stops. `end` is where the way stops.
	Way Find(vec3 a, vec3 b, vec3 &end) const {
		end = b;
		dtPolyRef s = Nearest(a), e = Nearest(b), path[256];
		if (!s || !e) return None;
		int n = 0;
		query->findPath(s, e, &a.x, &b.x, &filter, path, &n, 256);
		if (!n) return None;
		if (path[n - 1] == e) return Fine;
		query->closestPointOnPoly(path[n - 1], &b.x, &end.x, 0);
		if (part[Id(s)] == part[Id(e)]) return TooLong; // it goes on from there the next time
		return glm::dot(end - a, end - a) < 10000 ? Stuck : Partly;
	}
};

struct Npc { int id, kind, grid; float x, y, z, dist, minx, maxx, miny, maxy; std::string name; };
struct Grid { int id, type, kind, users; Points points; std::string name; };

static std::string Quote(const std::string &s) { std::string o = "\""; for (char c : s) if (c >= 32 && c < 127) { if (c == '"' || c == '\\') o += '\\'; o += c; } return o + "\""; }
static std::string At(vec3 p) { char b[96]; snprintf(b, sizeof b, "[%.0f,%.0f,%.0f]", p.x, p.z, p.y); return b; }

int main(int argc, char **argv) {
	if (argc < 6) return 2;
	const char *zone = argv[1];
	ZoneMap geometry;
	if (!geometry.Load(argv[2])) { printf("{\"zone\":\"%s\",\"error\":\"no geometry\"}\n", zone); return 0; }
	Water water;
	bool hasWater = water.Load(argv[4]);
	std::vector<Npc> npcs;
	std::vector<Grid> grids;
	if (FILE *f = fopen(argv[5], "r")) {
		char line[4096], name[256];
		while (fgets(line, sizeof line, f)) {
			Npc n;
			int g, t, k, u, c;
			float x, y, z;
			if (sscanf(line, "S %d %d %d %f %f %f %f %f %f %f %f %255[^\n]", &n.id, &n.kind, &n.grid, &n.x, &n.y, &n.z, &n.dist, &n.minx, &n.maxx, &n.miny, &n.maxy, name) == 12) { n.name = name; npcs.push_back(n); }
			else if (sscanf(line, "G %d %d %d %d %255[^\n]", &g, &t, &k, &u, name) == 5) grids.push_back({g, t, k, u, {}, name});
			else if (sscanf(line, "W %f %f %f", &x, &y, &z) == 3) grids.back().points.emplace_back(x, z, y);
		}
		fclose(f);
	}
	Nav nav;
	bool hasNav = nav.Load(argv[3]);

	auto &V = geometry.GetCollidableVerts();
	auto &I0 = geometry.GetCollidableInds();
	std::vector<unsigned> I;
	// A few maps have stray triangles tens of thousands of units below.
	for (size_t i = 0; i + 2 < I0.size(); i += 3) { bool ok = true; for (int k = 0; k < 3; k++) ok &= V[I0[i + k]].y > -5000 && V[I0[i + k]].y < 20000; if (ok) for (int k = 0; k < 3; k++) I.push_back(I0[i + k]); }
	if (I.empty()) { printf("{\"zone\":\"%s\",\"error\":\"empty geometry\"}\n", zone); return 0; }
	vec3 lo(1e9f), hi(-1e9f);
	for (unsigned i : I) lo = glm::min(lo, V[i]), hi = glm::max(hi, V[i]);
	Rays rays;
	rays.Build(V, I, lo, hi);

	// Heights the NPCs and the walk map are at, to keep the voxel model within what it can hold.
	float yl = 1e9f, yh = -1e9f;
	for (auto &n : npcs) yl = std::min(yl, n.z), yh = std::max(yh, n.z);
	if (hasNav) nav.Each([&](const dtMeshTile *t, const dtPoly *q, int) { for (int i = 0; i < q->vertCount; i++) yl = std::min(yl, t->verts[q->verts[i] * 3 + 1]), yh = std::max(yh, t->verts[q->verts[i] * 3 + 1]); });

	// ------------------------------------------------------------ the ground
	rcContext ctx(false);
	float cs = 1.5f, ch = 0.5f, bmin[3], bmax[3];
	int w, h;
	rcCompactHeightfield *chf = nullptr;
	for (;; cs *= 1.2f) {
		if ((hi.x - lo.x) / cs * ((hi.z - lo.z) / cs) > 9e6) continue;
		bmin[0] = lo.x; bmin[2] = lo.z; bmax[0] = hi.x; bmax[2] = hi.z;
		bmin[1] = std::max(lo.y, yl - 300) - 1; bmax[1] = std::min(hi.y, yh + 600) + 1;
		ch = std::max(0.5f, (bmax[1] - bmin[1]) / 8000);
		rcCalcGridSize(bmin, bmax, cs, &w, &h);
		auto solid = rcAllocHeightfield();
		rcCreateHeightfield(&ctx, *solid, w, h, bmin, bmax, cs, ch);
		const int climb = std::max(4.f, cs * tanf(SLOPE * RC_PI / 180) * 1.05f) / ch, head = ceilf(HEADROOM / ch);
		const float flat = cosf(SLOPE * RC_PI / 180);
		for (size_t i = 0; i < I.size(); i += 3) {
			auto &a = V[I[i]], &b = V[I[i + 1]], &c = V[I[i + 2]];
			auto n = glm::cross(b - a, c - a);
			float l = glm::length(n);
			// 62: seen from below. The server stands NPCs on it all the same, but a walk map builder skips it.
			rcRasterizeTriangle(&ctx, &a.x, &b.x, &c.x, l <= 0 ? 0 : n.y / l > flat ? 63 : n.y / l < -flat ? 62 : 0, *solid, 1);
		}
		rcFilterLowHangingWalkableObstacles(&ctx, (int) (3 / ch), *solid);
		rcFilterLedgeSpans(&ctx, head, climb, *solid);
		rcFilterWalkableLowHeightSpans(&ctx, head, *solid);
		int spans = rcGetHeightFieldSpanCount(&ctx, *solid);
		if (spans > 15000000) { rcFreeHeightField(solid); continue; }
		chf = rcAllocCompactHeightfield();
		rcBuildCompactHeightfield(&ctx, head, climb, *solid, *chf);
		rcFreeHeightField(solid);
		rcErodeWalkableArea(&ctx, std::max(1, (int) roundf(1.5f / cs)), *chf);
		break;
	}
	const int N = chf->spanCount;
	std::vector<int> cellOf(N);
	for (int c = 0; c < w * h; c++) for (unsigned i = chf->cells[c].index, e = i + chf->cells[c].count; i < e; i++) cellOf[i] = c;
	auto place = [&](int s) { return vec3(bmin[0] + (cellOf[s] % w + .5f) * cs, bmin[1] + chf->spans[s].y * ch, bmin[2] + (cellOf[s] / w + .5f) * cs); };
	auto spanAt = [&](vec3 p, float off) {
		int x = (p.x - bmin[0]) / cs, y = (p.z - bmin[2]) / cs, best = -1;
		if (x < 0 || y < 0 || x >= w || y >= h) return best;
		auto &c = chf->cells[x + y * w];
		for (unsigned i = c.index; i < c.index + c.count; i++) { float d = std::abs(bmin[1] + chf->spans[i].y * ch - p.y); if (chf->areas[i] && d < off) off = d, best = i; }
		return best;
	};
	auto spanNear = [&](vec3 p, float off) { // the closest within a few units, for one that stands at a wall
		int s = spanAt(p, off);
		for (int r = 1; s < 0 && r * cs <= 6; r++) for (int dy = -r; dy <= r && s < 0; dy++) for (int dx = -r; dx <= r && s < 0; dx++) if (std::max(abs(dx), abs(dy)) == r) s = spanAt(p + vec3(dx * cs, 0, dy * cs), off);
		return s;
	};
	auto next = [&](int s, int dir) {
		int con = rcGetCon(chf->spans[s], dir);
		if (con == RC_NOT_CONNECTED) return -1;
		int c = cellOf[s] + rcGetDirOffsetX(dir) + rcGetDirOffsetY(dir) * w, n = chf->cells[c].index + con;
		return chf->areas[n] ? n : -1;
	};
	std::vector<char> wet(N, 0);
	if (hasWater) for (int s = 0; s < N; s++) if (chf->areas[s]) { int t = water.Type(place(s) + vec3(0, .2f, 0)); wet[s] = t == 1 || t == 2 || t == 3 || t == 7; }

	// Connected pieces of ground; those an NPC is on are the ones that count.
	// Water and zone lines end a piece; `whole` goes on through them.
	std::vector<int> piece(N, -1), sizes, whole(N, -1), wholeSizes;
	auto split = [&](std::vector<int> &label, std::vector<int> &size, bool byWater) {
		for (int s = 0; s < N; s++) if (chf->areas[s] && label[s] < 0) {
			std::vector<int> open{s};
			int id = size.size(), n = 0;
			label[s] = id;
			while (!open.empty()) { int q = open.back(); open.pop_back(); n++; for (int d = 0; d < 4; d++) { int o = next(q, d); if (o >= 0 && label[o] < 0 && (!byWater || wet[o] == wet[s])) label[o] = id, open.push_back(o); } }
			size.push_back(n);
		}
	};
	split(piece, sizes, true);
	split(whole, wholeSizes, false);
	// Whether someone could walk from one place to the other, going by the ground alone.
	enum Walk { No, Dry, Wet };
	auto walk = [&](int a, int b) { return a < 0 || b < 0 || whole[a] != whole[b] ? No : piece[a] == piece[b] ? Dry : Wet; };
	std::vector<int> lived(sizes.size(), 0);
	auto groundUnder = [&](vec3 p) { float g = rays.BestZ(p.x, p.z, p.y + 4); return g == NOTHING || std::abs(g - p.y) > 40 ? NOTHING : g; };
	int upsideDown = 0, onGround = 0;
	for (auto &n : npcs) if (n.kind == 0) {
		vec3 p(n.x, n.z, n.y);
		if (water.Liquid(p) || (p.y = groundUnder(p)) == NOTHING) continue;
		int s = spanNear(p, 6);
		if (s >= 0) lived[piece[s]]++, onGround++, upsideDown += chf->areas[s] == 62;
	}
	for (auto &g : grids) if (!g.kind) for (vec3 p : g.points) if (!water.Liquid(p) && (p.y = groundUnder(p)) != NOTHING) { int s = spanNear(p, 6); if (s >= 0) lived[piece[s]]++; }

	// ------------------------------------------------------------ what the walk map covers
	std::vector<int> cover(N, -1); // part of the walk map there, -2 a part NPCs may not use
	if (hasNav) nav.Each([&](const dtMeshTile *t, const dtPoly *q, int id) {
		if (q->getType() == DT_POLYTYPE_OFFMESH_CONNECTION) return;
		const dtPolyDetail *pd = &t->detailMeshes[q - t->polys];
		const int k = nav.part[id] < 0 ? -2 : nav.part[id];
		for (int j = 0; j < pd->triCount; j++) {
			const unsigned char *tri = &t->detailTris[(pd->triBase + j) * 4];
			vec3 v[3];
			for (int c = 0; c < 3; c++) { const float *f = tri[c] < q->vertCount ? &t->verts[q->verts[tri[c]] * 3] : &t->detailVerts[(pd->vertBase + tri[c] - q->vertCount) * 3]; v[c] = vec3(f[0], f[1], f[2]); }
			vec3 a = glm::min(v[0], glm::min(v[1], v[2])), b = glm::max(v[0], glm::max(v[1], v[2]));
			float d = (v[1].z - v[2].z) * (v[0].x - v[2].x) + (v[2].x - v[1].x) * (v[0].z - v[2].z);
			if (std::abs(d) < 1e-6f) continue;
			for (int y = std::max(0, (int) ((a.z - bmin[2]) / cs - 1)); y <= std::min(h - 1, (int) ((b.z - bmin[2]) / cs + 1)); y++) for (int x = std::max(0, (int) ((a.x - bmin[0]) / cs - 1)); x <= std::min(w - 1, (int) ((b.x - bmin[0]) / cs + 1)); x++) {
				float px = bmin[0] + (x + .5f) * cs, pz = bmin[2] + (y + .5f) * cs;
				float A = ((v[1].z - v[2].z) * (px - v[2].x) + (v[2].x - v[1].x) * (pz - v[2].z)) / d, B = ((v[2].z - v[0].z) * (px - v[2].x) + (v[0].x - v[2].x) * (pz - v[2].z)) / d;
				if (A < -.01f || B < -.01f || A + B > 1.01f) continue;
				int s = spanAt(vec3(px, A * v[0].y + B * v[1].y + (1 - A - B) * v[2].y, pz), SAME_HEIGHT);
				if (s >= 0 && (cover[s] < 0 || (k >= 0 && nav.area[k] > nav.area[cover[s]]))) cover[s] = k;
			}
		}
	});
	std::vector<std::map<int, int>> parts(sizes.size());
	for (int s = 0; s < N; s++) if (cover[s] >= 0) parts[piece[s]][cover[s]]++;
	std::vector<int> mainPart(sizes.size(), -1);
	// Of each piece, the part with the most NPCs and waypoints on it is the one that matters; then the largest.
	std::vector<std::map<int, int>> users(sizes.size());
	auto use = [&](vec3 p) { if (water.Liquid(p) || (p.y = groundUnder(p)) == NOTHING) return; int s = spanNear(p, 6); if (s >= 0 && cover[s] >= 0) users[piece[s]][cover[s]]++; };
	for (auto &n : npcs) if (!n.kind) use(vec3(n.x, n.z, n.y));
	for (auto &g : grids) if (!g.kind) for (vec3 p : g.points) use(p);
	for (size_t i = 0; i < parts.size(); i++) {
		std::pair<int, int> best(-1, 0);
		for (auto &p : parts[i]) { auto u = users[i].find(p.first); std::pair<int, int> v(u == users[i].end() ? 0 : u->second, p.second); if (v > best) best = v, mainPart[i] = p.first; }
	}

	// How far each spot is from what is covered; within the server's reach it does no harm.
	std::vector<float> away(N, 1e9f);
	{
		std::vector<int> open, then;
		for (int s = 0; s < N; s++) if (cover[s] >= 0) away[s] = 0, open.push_back(s);
		for (float d = cs; !open.empty() && d <= REACH + cs; d += cs, open.swap(then), then.clear())
			for (int s : open) for (int k = 0; k < 4; k++) { int o = next(s, k); if (o >= 0 && away[o] > d) away[o] = d, then.push_back(o); }
	}
	enum { OUT, GOOD, CUT, HOLE, WET };
	std::vector<char> state(N, OUT);
	double count[5] = {}, holeDisabled = 0, unlived = 0;
	for (int s = 0; s < N; s++) if (chf->areas[s]) {
		if (!lived[piece[s]]) { if (sizes[piece[s]] * cs * cs > BIG_HOLE && !wet[s] && away[s] > REACH) unlived++; continue; }
		state[s] = wet[s] ? WET : away[s] > REACH ? HOLE : cover[s] >= 0 && cover[s] != mainPart[piece[s]] ? CUT : GOOD;
		count[(int) state[s]]++;
		if (state[s] == HOLE) holeDisabled += cover[s] == -2;
	}
	struct Hole { double area; vec3 at, lo, hi, seam; int upside, disabled, noTile, npcs; bool cut; };
	std::vector<Hole> holes;
	std::vector<int> holeOf(N, -1);
	double ceilings = 0, cutEmpty = 0, crumbArea = 0;
	int crumbs = 0;
	std::vector<char> hasNpc(N, 0);
	for (auto &n : npcs) if (!n.kind) { vec3 p(n.x, n.z, n.y); if ((p.y = groundUnder(p)) == NOTHING) continue; int s = spanNear(p, 6); if (s >= 0) hasNpc[s] = 1; }
	for (int want : {HOLE, CUT}) for (int s = 0; s < N; s++) if (state[s] == want && holeOf[s] < 0) {
		std::vector<int> all{s};
		int id = holes.size();
		holeOf[s] = id;
		vec3 mid(0), a(1e9f), b(-1e9f);
		Hole o{};
		for (size_t i = 0; i < all.size(); i++) {
			vec3 p = place(all[i]);
			mid += p; a = glm::min(a, p); b = glm::max(b, p);
			o.upside += chf->areas[all[i]] == 62; o.disabled += cover[all[i]] == -2;
			for (int d = 0; d < 4; d++) { int q = next(all[i], d); if (q >= 0 && state[q] == want && holeOf[q] < 0) holeOf[q] = id, all.push_back(q); }
			o.npcs += hasNpc[all[i]];
			if (hasNav) { int tx, ty; nav.mesh->calcTileLoc(&p.x, &tx, &ty); o.noTile += !nav.mesh->getTileAt(tx, ty, 0); }
		}
		mid /= (float) all.size();
		float near = 1e18f;
		for (int q : all) { vec3 p = place(q); float d = glm::dot(p - mid, p - mid); if (d < near) near = d, o.at = p; }
		if (want == CUT && all.size() * cs * cs >= 600) { // where the ground goes on to the main part
			std::vector<int> open = all;
			std::map<int, int> seen;
			for (int q : all) seen[q] = 1;
			for (size_t i = 0; i < open.size() && o.seam == vec3(0); i++) for (int d = 0; d < 4; d++) {
				int q = next(open[i], d);
				if (q < 0 || wet[q] || seen[q]++) continue;
				if (cover[q] == mainPart[piece[q]]) { o.seam = place(q); break; }
				open.push_back(q);
			}
		}
		o.area = all.size() * cs * cs; o.lo = a; o.hi = b; o.cut = want == CUT;
		const int n = all.size();
		o.upside = o.upside * 100 / n; o.disabled = o.disabled * 100 / n; o.noTile = o.noTile * 100 / n;
		holes.push_back(o);
		// The upper side of a ceiling is no floor, unless someone stands on it.
		if (want == HOLE && o.upside > 50 && !o.npcs) {
			ceilings += n; count[HOLE] -= n;
			for (int q : all) state[q] = OUT, holeOf[q] = -1;
			holes.back().area = 0;
		} else if (want == CUT && o.area < 600) crumbs++, crumbArea += n;
		else if (want == CUT && !o.npcs) cutEmpty += n;
		holes.back().npcs = 0;
	}

	// ------------------------------------------------------------ NPCs
	std::string details, wanderDetails, gridDetails;
	int sOdd = 0;           // no one could walk where it stands
	double fault = 0, faultThrough = 0, faultWet = 0;
	// What a place without a way to it is: 0 the walk map's fault, 1 over water, 2 under the ground (a hidden floor),
	// 3 a separate stretch of ground such as a mountain top, 4 a small top such as a roof, a rock or a tree, 5 too steep
	int why[6] = {}, whyPatrol[6] = {};
	auto reason = [&](vec3 from, vec3 to) {
		int a = spanNear(from, 6), b = spanNear(to, 6);
		auto could = walk(a, b);
		if (could != No) return could == Dry ? 0 : 1;
		if (a >= 0) {
			int x = (to.x - bmin[0]) / cs, y = (to.z - bmin[2]) / cs;
			if (x >= 0 && y >= 0 && x < w && y < h) { auto &c = chf->cells[x + y * w]; for (unsigned i = c.index; i < c.index + c.count; i++) if (whole[i] == whole[a] && place(i).y > to.y + 6) return 2; }
		}
		return b < 0 ? 5 : wholeSizes[whole[b]] * cs * cs > BIG_HOLE ? 3 : 4;
	};
	int ground = 0, floating = 0, inWater = 0, other = 0, sOk = 0, sNone = 0, sFar = 0, sIsland = 0, swapped = 0, straight = 0;
	int wanderers = 0, wBad = 0, wFault = 0, wSkipped = 0;
	double legs = 0, noGround = 0, wetLegs = 0, noWay = 0, through = 0, tooLong = 0;
	std::mt19937 rnd(1);
	auto real = [&](float a, float b) { return a + (b - a) * (rnd() / 4294967296.f); };
	auto liquidNpc = [&](const Npc &n) { return water.Liquid(vec3(n.x, n.z, n.y)); };
	for (auto &n : npcs) {
		if (n.kind) { other++; if (n.dist > 0) wSkipped++; continue; }
		if (liquidNpc(n)) { inWater++; if (n.dist > 0) wSkipped++; continue; }
		vec3 p(n.x, n.z, n.y);
		float g = groundUnder(p), g2 = groundUnder(vec3(n.y, n.z, n.x));
		straight += g != NOTHING && std::abs(g - p.y) < 8;
		swapped += g2 != NOTHING && std::abs(g2 - p.y) < 8;
		if (g == NOTHING) { floating++; if (n.dist > 0) wSkipped++; continue; }
		ground++;
		vec3 feet(p.x, g, p.z), at;
		dtPolyRef r = hasNav ? nav.Nearest(p, &at) : 0;
		const char *what = nullptr;
		int s = spanNear(feet, 6);
		if (hasNav) {
			const bool off = !r || std::hypot(at.x - p.x, at.z - p.z) > 6 || std::abs(at.y - g) > 12;
			if (off && (s < 0 || sizes[piece[s]] * cs * cs < 400)) sOdd++, what = "odd";
			else if (!r) sNone++, what = "none";
			else if (std::hypot(at.x - p.x, at.z - p.z) > 6 || std::abs(at.y - g) > 12) sFar++, what = "far";
			else if (s >= 0 && mainPart[piece[s]] >= 0 && nav.part[nav.Id(r)] != mainPart[piece[s]]) sIsland++, what = "island";
			else sOk++;
			if (s >= 0 && holeOf[s] >= 0) holes[holeOf[s]].npcs++;
		}
		if (what) details += (details.empty() ? "" : ",") + std::string("[") + std::to_string(n.id) + "," + Quote(n.name) + "," + At(feet) + ",\"" + what + "\"," + (n.grid || n.dist > 0 ? "1" : "0") + "]";

		if (n.dist <= 0 || !hasNav) continue;
		if (n.maxx <= n.minx && n.maxy <= n.miny) { wSkipped++; continue; }
		wanderers++;
		vec3 pos = feet;
		int bad = 0, line = 0, none = 0, all = 0, map = 0;
		for (int i = 0; i < LEGS; i++) {
			float x = std::clamp(pos.x + real(-n.dist, n.dist), n.minx, n.maxx), y = std::clamp(pos.z + real(-n.dist, n.dist), n.miny, n.maxy);
			if (x == n.minx || x == n.maxx) x = real(n.minx, n.maxx);
			if (y == n.miny || y == n.maxy) y = real(n.miny, n.maxy);
			vec3 to(x, rays.BestZ(x, y, pos.y + 3), y), end;
			all++;
			if (to.y < -2000) { none++; continue; }
			if (water.Liquid(to)) { wetLegs++; continue; }
			auto way = nav.Find(pos, to, end);
			if (way == Nav::TooLong) { tooLong++; pos = end; continue; }
			if (way == Nav::None || way == Nav::Stuck || way == Nav::Partly) {
				bad++;
				why[reason(pos, to)]++;
				auto could = walk(spanNear(pos, 6), spanNear(to, 6));
				faultWet += could == Wet;
				if (could == Dry) map++;
				if (way == Nav::Partly) { pos = end; continue; }
				if (rays.Blocked(way == Nav::Stuck ? end : pos, to)) line++, faultThrough += could == Dry;
			}
			pos = to;
		}
		legs += all; noGround += none; noWay += bad; through += line; fault += map;
		if (map * 20 > all) wFault++;
		if (bad * 20 > all) {
			wBad++;
			char b[400];
			snprintf(b, sizeof b, "%s[%d,%s,%s,%d,%d,%d,%d]", wanderDetails.empty() ? "" : ",", n.id, Quote(n.name).c_str(), At(feet).c_str(), bad * 100 / all, line * 100 / all, none * 100 / all, map * 100 / all);
			wanderDetails += b;
		}
	}

	// ------------------------------------------------------------ patrols
	int stretches = 0, gNone = 0, gLine = 0, gPartly = 0, gLong = 0, gSkipped = 0, gBadGrids = 0, gBadUsers = 0, gRandom = 0, gFault = 0, gFaultLine = 0, gFaultWet = 0, gFaultGrids = 0, gFaultUsers = 0;
	if (hasNav) for (auto &g : grids) {
		if (g.kind) { gSkipped++; continue; }
		const int n = g.points.size();
		if (n < 2) continue;
		const bool order = g.type == 0 || g.type == 3 || g.type == 4 || g.type == 6;
		gRandom += !order;
		int bad = 0, line = 0, map = 0;
		for (int i = 0; i < (g.type == 0 && n > 2 ? n : n - 1); i++) {
			vec3 a = g.points[i], b = g.points[(i + 1) % n], end;
			if (water.Liquid(a) || water.Liquid(b)) continue;
			if (glm::length(a - b) < 1) continue;
			float ga = groundUnder(a), gb = groundUnder(b);
			if (ga == NOTHING || gb == NOTHING) continue;
			stretches++;
			auto way = nav.Find(a, b, end);
			if (way == Nav::Fine) {
				// The way starts and ends at the nearest walk map, which can be another floor.
				vec3 n1, n2;
				nav.Nearest(a, &n1); nav.Nearest(b, &n2);
				if (std::abs(n1.y - ga) <= 12 && std::abs(n2.y - gb) <= 12) continue;
				way = Nav::None;
			}
			if (way == Nav::TooLong) { gLong++; continue; }
			gNone += way != Nav::Partly; gPartly += way == Nav::Partly;
			bad++;
			vec3 from(a.x, ga, a.z), to(b.x, gb, b.z);
			bool blocked = rays.Blocked(way == Nav::None ? from : end, to);
			auto could = walk(spanNear(from, 6), spanNear(to, 6));
			if (could == Dry) gFault++, gFaultLine += blocked, map += blocked;
			gFaultWet += could == Wet;
			whyPatrol[reason(from, to)]++;
			gLine += blocked; line += blocked;
			gridDetails += (gridDetails.empty() ? "[" : ",[") + std::to_string(g.id) + "," + std::to_string(i) + "," + Quote(g.name) + "," + At(from) + "," + At(to) + "," + (blocked ? "1" : "0") + "," + std::to_string(g.users) + "," + std::to_string((int) could) + "]";
		}
		if (line) gBadGrids++, gBadUsers += g.users;
		if (map) gFaultGrids++, gFaultUsers += g.users;
	}

	// ------------------------------------------------------------ what it was built with
	std::map<std::string, int> built;
	int missing = 0, wanted = 0;
	if (hasNav) {
		const dtNavMesh *m = nav.mesh;
		for (int i = 0; i < m->getMaxTiles(); i++) if (auto t = m->getTile(i)->header) {
			char b[160];
			snprintf(b, sizeof b, "cell %.2f height %.2f radius %.2f climb %.2f", t->bvQuantFactor > 0 ? 1 / t->bvQuantFactor : 0, t->walkableHeight, t->walkableRadius, t->walkableClimb);
			built[b]++;
		}
		std::map<std::pair<int, int>, int> per;
		for (int s = 0; s < N; s++) if (state[s] != OUT && state[s] != WET) { vec3 p = place(s); int x, y; m->calcTileLoc(&p.x, &x, &y); per[{x, y}]++; }
		for (auto &p : per) if (p.second * cs * cs > BIG_HOLE) { wanted++; missing += !m->getTileAt(p.first.first, p.first.second, 0); }
	}

	// ------------------------------------------------------------ out
	const double sq = cs * cs, dry = count[GOOD] + count[CUT] + count[HOLE];
	int big = 0, bigCut = 0;
	std::sort(holes.begin(), holes.end(), [](auto &a, auto &b) { return a.area > b.area; });
	for (auto &o : holes) if (o.area >= BIG_HOLE) (o.cut ? bigCut : big)++;
	printf("{\"zone\":\"%s\",\"nav\":%s,\"water\":%s,\"cell\":%.2f,\"size\":[%.0f,%.0f]", zone, hasNav ? "true" : "false", hasWater ? "true" : "false", cs, hi.x - lo.x, hi.z - lo.z);
	printf(",\"open_ground\":%.0f,\"hole_pct\":%.3f,\"cut_pct\":%.3f,\"big_holes\":%d,\"big_cut\":%d,\"ceilings_ignored\":%.0f,\"cut_empty_pct\":%.3f,\"crumbs\":%d,\"crumb_pct\":%.3f,\"hole_disabled_pct\":%.1f,\"unlived_uncovered\":%.0f", dry * sq, dry ? count[HOLE] * 100 / dry : 0, dry ? count[CUT] * 100 / dry : 0, big, bigCut, ceilings * sq, dry ? cutEmpty * 100 / dry : 0, crumbs, dry ? crumbArea * 100 / dry : 0, count[HOLE] ? holeDisabled * 100 / count[HOLE] : 0, unlived * sq);
	printf(",\"npcs_on_upside_ground\":%d,\"holes\":[", upsideDown);
	int shown = 0;
	for (auto &o : holes) if (shown < 12 && o.area >= BIG_HOLE / 4) printf("%s{\"area\":%.0f,\"at\":%s,\"seam\":%s,\"from\":%s,\"to\":%s,\"cut_off\":%s,\"upside\":%d,\"disabled\":%d,\"no_tile\":%d,\"npcs\":%d}", shown++ ? "," : "", o.area, At(o.at).c_str(), At(o.seam).c_str(), At(o.lo).c_str(), At(o.hi).c_str(), o.cut ? "true" : "false", o.upside, o.disabled, o.noTile, o.npcs);
	printf("],\"spawns\":{\"all\":%zu,\"judged\":%d,\"ok\":%d,\"none\":%d,\"far\":%d,\"island\":%d,\"odd\":%d,\"no_floor\":%d,\"in_water\":%d,\"fly_swim_boat\":%d,\"fit_xy\":%d,\"fit_yx\":%d,\"list\":[%s]}", npcs.size(), ground, sOk, sNone, sFar, sIsland, sOdd, floating, inWater, other, straight, swapped, details.c_str());
	printf(",\"patrols\":{\"grids\":%zu,\"skipped\":%d,\"random_order\":%d,\"stretches\":%d,\"no_way\":%d,\"partly\":%d,\"through_or_off\":%d,\"too_long\":%d,\"bad_grids\":%d,\"bad_users\":%d,\"fault\":%d,\"fault_through\":%d,\"fault_water\":%d,\"fault_grids\":%d,\"fault_users\":%d,\"list\":[%s]}", grids.size(), gSkipped, gRandom, stretches, gNone, gPartly, gLine, gLong, gBadGrids, gBadUsers, gFault, gFaultLine, gFaultWet, gFaultGrids, gFaultUsers, gridDetails.c_str());
	printf(",\"wander\":{\"npcs\":%d,\"skipped\":%d,\"bad_npcs\":%d,\"no_way_pct\":%.2f,\"through_pct\":%.2f,\"no_ground_pct\":%.2f,\"water_pct\":%.2f,\"too_long_pct\":%.2f,\"fault_npcs\":%d,\"fault_pct\":%.2f,\"fault_through_pct\":%.2f,\"fault_water_pct\":%.2f,\"list\":[%s]}", wanderers, wSkipped, wBad, legs ? noWay * 100 / legs : 0, legs ? through * 100 / legs : 0, legs ? noGround * 100 / legs : 0, legs ? wetLegs * 100 / legs : 0, legs ? tooLong * 100 / legs : 0, wFault, legs ? fault * 100 / legs : 0, legs ? faultThrough * 100 / legs : 0, legs ? faultWet * 100 / legs : 0, wanderDetails.c_str());
	if (hasNav) {
		auto p = nav.mesh->getParams();
		double all = std::accumulate(nav.area.begin(), nav.area.end(), 0.0), top = nav.area.empty() ? 0 : *std::max_element(nav.area.begin(), nav.area.end());
		printf(",\"built\":{\"tile\":%.1f,\"tiles\":%d,\"refused\":%d,\"wanted_tiles\":%d,\"missing_tiles\":%d,\"polys\":%d,\"connections\":%d,\"disabled\":%d,\"parts\":%zu,\"main_part_pct\":%.1f,\"max_polys\":%d,\"settings\":{", p->tileWidth, nav.tiles, nav.refused, wanted, missing, nav.polys, nav.offmesh, nav.disabled, nav.area.size(), all ? top * 100 / all : 0, p->maxPolys);
		bool first = true;
		for (auto &b : built) printf("%s\"%s\":%d", first ? "" : ",", b.first.c_str(), b.second), first = false;
		printf("}}");
	}
	auto list = [&](const char *name, int *v) { printf(",\"%s\":{\"walk_map\":%d,\"over_water\":%d,\"under_ground\":%d,\"separate_ground\":%d,\"small_top\":%d,\"steep\":%d}", name, v[0], v[1], v[2], v[3], v[4], v[5]); };
	list("why_wander", why);
	list("why_patrol", whyPatrol);
	printf("}\n");

	// ------------------------------------------------------------ picture: north up, as in the game (y grows north, x grows west)
	if (argc > 6) {
		const int k = std::max(1, (int) ceilf(std::max(w, h) / 1600.f)), iw = w / k + 1, ih = h / k + 1;
		const unsigned char color[5][3] = {{70, 70, 70}, {70, 150, 80}, {240, 160, 30}, {235, 40, 40}, {50, 90, 190}};
		const char order[5] = {1, 2, 4, 5, 3};
		std::vector<unsigned char> img((size_t) iw * ih * 3, 20);
		std::vector<char> rank((size_t) iw * ih, 0);
		for (int s = 0; s < N; s++) if (chf->areas[s]) {
			size_t o = (size_t) (ih - 1 - cellOf[s] / w / k) * iw + iw - 1 - cellOf[s] % w / k;
			if (order[(int) state[s]] > rank[o]) rank[o] = order[(int) state[s]], memcpy(&img[o * 3], color[(int) state[s]], 3);
		}
		for (auto &n : npcs) for (int dx = -1; dx <= 1; dx++) for (int dy = -1; dy <= 1; dy++) {
			int px = iw - 1 - (int) ((n.x - bmin[0]) / cs) / k + dx, py = ih - 1 - (int) ((n.y - bmin[2]) / cs) / k + dy;
			if (px >= 0 && py >= 0 && px < iw && py < ih) memset(&img[((size_t) py * iw + px) * 3], n.kind ? 160 : 255, 3);
		}
		if (FILE *f = fopen(argv[6], "wb")) { fprintf(f, "P6\n%d %d\n255\n", iw, ih); fwrite(img.data(), 1, img.size(), f); fclose(f); }
	}
}
