// compose base.nav other.nav out.nav x1 y1 x2 y2 ... : base, with the tiles touching the boxes taken from `other` (same tile grid)
#include <DetourNavMesh.h>
#include <DetourAlloc.h>
#include <DetourCommon.h>
#include <zlib.h>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <map>
#include <string>
#include <vector>
struct T{std::vector<unsigned char>d;};typedef std::map<std::pair<int,int>,T> M;
dtNavMeshParams Read(const char*p,M&m){FILE*f=fopen(p,"rb");char g[9];uint32_t h[3];fread(g,9,1,f);fread(h,12,1,f);std::vector<unsigned char>a(h[1]),b(h[2]);fread(a.data(),h[1],1,f);fclose(f);uLongf n=h[2];uncompress(b.data(),&n,a.data(),h[1]);uint32_t c;memcpy(&c,b.data(),4);dtNavMeshParams q;memcpy(&q,b.data()+4,sizeof q);size_t o=4+sizeof q;while(c--){uint32_t z;memcpy(&z,b.data()+o+4,4);auto*H=(dtMeshHeader*)(b.data()+o+8);m[{H->x,H->y}].d.assign(b.data()+o+8,b.data()+o+8+z);o+=8+z;}return q;}
int main(int c,char**v){M a,b;auto p=Read(v[1],a),q=Read(v[2],b);if(memcmp(&p,&q,sizeof p))return puts("different tile grids"),1;int took=0;
 for(int i=4;i+3<c;i+=4){float x1=atof(v[i]),y1=atof(v[i+1]),x2=atof(v[i+2]),y2=atof(v[i+3]);auto in=[&](std::pair<int,int>k){float x=p.orig[0]+k.first*p.tileWidth,y=p.orig[2]+k.second*p.tileHeight;return x<x2&&x+p.tileWidth>x1&&y<y2&&y+p.tileHeight>y1;};for(auto it=a.begin();it!=a.end();)if(in(it->first))it=a.erase(it);else++it;for(auto&t:b)if(in(t.first))a[t.first]=t.second,took++;}
 auto*n=dtAllocNavMesh();n->init(&p);for(auto&t:a){auto*d=(unsigned char*)dtAlloc(t.second.d.size(),DT_ALLOC_PERM);memcpy(d,t.second.d.data(),t.second.d.size());if(dtStatusFailed(n->addTile(d,t.second.d.size(),DT_TILE_FREE_DATA,0,0)))puts("tile refused");}
 std::string o;auto put=[&](const void*d,size_t k){o.append((const char*)d,k);};uint32_t k=a.size();put(&k,4);put(&p,sizeof p);const dtNavMesh*N=n;for(int i=0;i<N->getMaxTiles();i++)if(auto t=N->getTile(i);t&&t->header){uint32_t r=N->getTileRef(t),z=t->dataSize;put(&r,4);put(&z,4);put(t->data,z);}
 uLongf z=compressBound(o.size());std::vector<unsigned char>w(z);compress2(w.data(),&z,(unsigned char*)o.data(),o.size(),9);uint32_t h[3]={2,(uint32_t)z,(uint32_t)o.size()};FILE*f=fopen(v[3],"wb");fwrite("EQNAVMESH",9,1,f);fwrite(h,12,1,f);fwrite(w.data(),z,1,f);fclose(f);printf("%d tiles, %d from the other\n",(int)k,took);}
