#pragma once
#include <vector>
#include <memory>
#include <cstring>
#include <glm/vec3.hpp>
#include <Recast.h>
#include <DetourNavMesh.h>
#include "rc_chunky_tri_mesh.h"
#include "zone_map.h"
class EQPhysics;
struct Scene{std::shared_ptr<ZoneMap> g;glm::vec3 lo,hi;std::shared_ptr<ZoneMap> GetZoneGeometry(){return g;}};
enum NavigationPartitionType
{
	NAVIGATION_PARTITION_WATERSHED = 0,
	NAVIGATION_PARTITION_MONOTONE,
	NAVIGATION_PARTITION_LAYERS,
};

enum NavigationAreaFlags
{
	NavigationAreaFlagNormal,
	NavigationAreaFlagWater,
	NavigationAreaFlagLava,
	NavigationAreaFlagZoneLine,
	NavigationAreaFlagPvP,
	NavigationAreaFlagSlime,
	NavigationAreaFlagIce,
	NavigationAreaFlagVWater,
	NavigationAreaFlagGeneralArea,
	NavigationAreaFlagPortal,
	NavigationAreaFlagPrefer,
	NavigationAreaFlagDisabled,
	NavigationAreaFlagMax
};

enum NavigationPolyFlags
{
	NavigationPolyFlagNormal = 1,
	NavigationPolyFlagWater = 2,
	NavigationPolyFlagLava = 4,
	NavigationPolyFlagZoneLine = 8,
	NavigationPolyFlagPvP = 16,
	NavigationPolyFlagSlime = 32,
	NavigationPolyFlagIce = 64,
	NavigationPolyFlagVWater = 128,
	NavigationPolyFlagGeneralArea = 256,
	NavigationPolyFlagPortal = 512,
	NavigationPolyFlagPrefer = 1024,
	NavigationPolyFlagDisabled = 2048,
	NavigationPolyFlagAll = 0xFFFF,
	NavigationPolyFlagNotDisabled = NavigationPolyFlagAll ^ NavigationPolyFlagDisabled
};

struct RegionVolume {
	float verts[4 * 3];
	float min;
	float max;
	NavigationAreaFlags area_type;
};


struct ModuleNavigation{Scene*m_scene;std::shared_ptr<rcChunkyTriMesh> m_chunky_mesh;
float m_cell_size=0.8f,m_cell_height=0.4f,m_agent_height=6.55f,m_agent_radius=1.31f,m_agent_max_climb=6.55f,m_agent_max_slope=60,m_region_min_size=8,m_region_merge_size=20,m_edge_max_len=12,m_edge_max_error=1.3f,m_verts_per_poly=6,m_detail_sample_dist=18,m_detail_sample_max_error=1;int m_partition_type=0;float m_tile_size=512;
std::vector<glm::vec3> m_connection_verts;std::vector<float> m_connection_rads;std::vector<unsigned char> m_connection_dirs,m_connection_areas;std::vector<unsigned short> m_connection_flags;std::vector<unsigned int> m_connection_ids;unsigned m_connection_count=0;
std::vector<RegionVolume> m_volumes;dtNavMesh*m_nav_mesh=nullptr;int m_work_pending=0;void CreateNavMeshModel(){}void CalcPath(){}};
