// navbuild map.map old.nav out.nav [key=value ...]
#include "module_navigation_build_tile.h"
#include <cstdio>
#include <cstdlib>
#include <string>
#include <thread>
#include <mutex>
#include <atomic>
#include <zlib.h>
#include <DetourCommon.h>
#include <cmath>
int main(int c,char**v){ModuleNavigation m;Scene s;m.m_scene=&s;s.g=std::make_shared<ZoneMap>();if(!s.g->Load(v[1]))return puts("no map"),1;
 dtNavMeshParams p;{FILE*f=fopen(v[2],"rb");char mg[9];uint32_t h[3];fread(mg,9,1,f);fread(h,12,1,f);std::vector<unsigned char>a(h[1]),b(h[2]);fread(a.data(),h[1],1,f);fclose(f);uLongf n=h[2];uncompress(b.data(),&n,a.data(),h[1]);memcpy(&p,b.data()+4,sizeof p);
  // keep the hand-made links of the old file
  uint32_t nt;memcpy(&nt,b.data(),4);size_t o=4+sizeof p;for(uint32_t i=0;i<nt;i++){uint32_t z;memcpy(&z,b.data()+o+4,4);unsigned char*d=b.data()+o+8;o+=8+z;auto*H=(dtMeshHeader*)d;d+=dtAlign4(sizeof(dtMeshHeader))+dtAlign4(12*H->vertCount);auto*P=(dtPoly*)d;d+=dtAlign4(sizeof(dtPoly)*H->polyCount)+dtAlign4(sizeof(dtLink)*H->maxLinkCount)+dtAlign4(sizeof(dtPolyDetail)*H->detailMeshCount)+dtAlign4(12*H->detailVertCount)+dtAlign4(4*H->detailTriCount)+dtAlign4(sizeof(dtBVNode)*H->bvNodeCount);auto*C=(dtOffMeshConnection*)d;
   for(int j=0;j<H->offMeshConCount;j++){auto&q=C[j];m.m_connection_verts.push_back({q.pos[0],q.pos[1],q.pos[2]});m.m_connection_verts.push_back({q.pos[3],q.pos[4],q.pos[5]});m.m_connection_rads.push_back(q.rad);m.m_connection_dirs.push_back(q.flags&DT_OFFMESH_CON_BIDIR);m.m_connection_areas.push_back(P[q.poly].getArea());m.m_connection_flags.push_back(P[q.poly].flags);m.m_connection_ids.push_back(q.userId);m.m_connection_count++;}}
  printf("links: %u\n",m.m_connection_count);}
 auto set=[&](std::string k,float x){if(k=="cs")m.m_cell_size=x;else if(k=="ch")m.m_cell_height=x;else if(k=="height")m.m_agent_height=x;else if(k=="radius")m.m_agent_radius=x;else if(k=="climb")m.m_agent_max_climb=x;else if(k=="slope")m.m_agent_max_slope=x;else if(k=="part")m.m_partition_type=x;else if(k=="edge")m.m_edge_max_len=x;else if(k=="tile")m.m_tile_size=x;else if(k=="err")m.m_edge_max_error=x;else puts("bad key");};
 for(int i=4;i<c;i++){std::string a=v[i];auto e=a.find('=');set(a.substr(0,e),atof(a.c_str()+e+1));}
 auto&V=s.g->GetCollidableVerts();auto&I=s.g->GetCollidableInds();glm::vec3 lo=s.g->GetCollidableMin(),hi=s.g->GetCollidableMax();
 // same origin as the map in use, so the tiles line up
 lo.x=p.orig[0];lo.y=std::max(lo.y,-3000.f);lo.z=p.orig[2];
 std::vector<int> in;for(size_t i=0;i<I.size();i+=3){bool ok=true;for(int k=0;k<3;k++){auto&q=V[I[i+k]];if(q.y<lo.y-1)ok=false;}if(ok)for(int k=0;k<3;k++)in.push_back(I[i+k]);}
 m.m_chunky_mesh=std::make_shared<rcChunkyTriMesh>();rcCreateChunkyTriMesh((float*)V.data(),in.data(),in.size()/3,512,m.m_chunky_mesh.get());
 float t=m.m_tile_size*m.m_cell_size;int tw=ceil((hi.x-lo.x)/t),th=ceil((hi.z-lo.z)/t);p.tileWidth=p.tileHeight=t;p.orig[1]=lo.y;int need=dtNextPow2(tw*th);p.maxTiles=std::max(p.maxTiles,need);p.maxPolys=1<<std::min(22-(int)dtIlog2(p.maxTiles),16);
 m.m_nav_mesh=dtAllocNavMesh();if(dtStatusFailed(m.m_nav_mesh->init(&p)))return puts("init failed"),1;
 std::vector<std::unique_ptr<ModuleNavigationBuildTile>> w;for(int y=0;y<th;y++)for(int x=0;x<tw;x++)w.emplace_back(new ModuleNavigationBuildTile(&m,x,y,{lo.x+x*t,lo.y,lo.z+y*t},{lo.x+(x+1)*t,hi.y,lo.z+(y+1)*t},nullptr));
 std::atomic<size_t> nx{0};std::vector<std::thread> T;for(int i=0;i<4;i++)T.emplace_back([&]{for(size_t k;(k=nx++)<w.size();)w[k]->Run();});for(auto&q:T)q.join();for(auto&q:w)q->Finished();
 std::string o;auto put=[&](const void*d,size_t n){o.append((const char*)d,n);};uint32_t n=0;const dtNavMesh*M=m.m_nav_mesh;for(int i=0;i<M->getMaxTiles();i++)if(auto q=M->getTile(i);q&&q->header)n++;put(&n,4);put(M->getParams(),sizeof(dtNavMeshParams));for(int i=0;i<M->getMaxTiles();i++)if(auto q=M->getTile(i);q&&q->header){uint32_t r=M->getTileRef(q),z=q->dataSize;put(&r,4);put(&z,4);put(q->data,z);}
 uLongf z=compressBound(o.size());std::vector<unsigned char> b(z);compress2(b.data(),&z,(unsigned char*)o.data(),o.size(),9);uint32_t h[3]={2,(uint32_t)z,(uint32_t)o.size()};FILE*f=fopen(v[3],"wb");fwrite("EQNAVMESH",9,1,f);fwrite(h,12,1,f);fwrite(b.data(),z,1,f);fclose(f);printf("%s: %d of %d tiles, %.1f MB\n",v[3]+0,n,tw*th,z/1e6);}
