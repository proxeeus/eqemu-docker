// mask old.nav new.nav out.nav height [x1 y1 x2 y2]...  : switch off new pieces lower than `height` where the old map had nothing, except inside the boxes
#include <array>
#include <set>
#include <tuple>
#define main navcheck_main
#include "navcheck.cpp"
#undef main
int main(int c,char**v){Nav o;o.Load(v[1]);float H0=atof(v[4]);std::vector<std::array<float,4>>B;for(int i=5;i+3<c;i+=4)B.push_back({(float)atof(v[i]),(float)atof(v[i+1]),(float)atof(v[i+2]),(float)atof(v[i+3])});
 FILE*f=fopen(v[2],"rb");char mg[9];uint32_t h[3];fread(mg,9,1,f);fread(h,12,1,f);std::vector<unsigned char>a(h[1]),b(h[2]);fread(a.data(),h[1],1,f);fclose(f);uLongf n=h[2];uncompress(b.data(),&n,a.data(),h[1]);
 uint32_t nt;memcpy(&nt,b.data(),4);size_t at=4+sizeof(dtNavMeshParams);int off=0,all=0;
 for(uint32_t i=0;i<nt;i++){uint32_t z;memcpy(&z,b.data()+at+4,4);auto*d=b.data()+at+8;at+=8+z;auto*H=(dtMeshHeader*)d;auto*V=(float*)(d+dtAlign4(sizeof(dtMeshHeader)));auto*P=(dtPoly*)((char*)V+dtAlign4(12*H->vertCount));
  for(int j=0;j<H->polyCount;j++){auto&p=P[j];if(p.getType())continue;all++;vec3 m(0.f);for(int q=0;q<p.vertCount;q++)m+=vec3(V[3*p.verts[q]],V[3*p.verts[q]+1],V[3*p.verts[q]+2])/(float)p.vertCount;if(m.y>=H0)continue;bool keep=false;for(auto&x:B)keep|=m.x>x[0]&&m.x<x[2]&&m.z>x[1]&&m.z<x[3];if(keep)continue;
   vec3 w;const float e[3]={10,12,10};dtPolyRef r=0;float pt[3];o.query->findNearestPoly(&m.x,e,&o.filter,&r,pt);if(r)continue;p.flags=2048;p.setArea(11);off++;}}
 // scraps left over: loose low pieces with no way to anywhere else
 auto save=[&]{uLongf z=compressBound(b.size());std::vector<unsigned char>q(z);compress2(q.data(),&z,b.data(),b.size(),9);uint32_t g[3]={h[0],(uint32_t)z,h[2]};FILE*f=fopen(v[3],"wb");fwrite(mg,9,1,f);fwrite(g,12,1,f);fwrite(q.data(),z,1,f);fclose(f);};save();
 {Nav k;k.Load(v[3]);std::map<int,bool> high;auto mid=[&](const dtMeshTile*t,const dtPoly*p){vec3 m(0.f);for(int q=0;q<p->vertCount;q++)m+=vec3(t->verts[3*p->verts[q]],t->verts[3*p->verts[q]+1],t->verts[3*p->verts[q]+2])/(float)p->vertCount;return m;};
  std::set<std::tuple<int,int,int>> drop;auto box=[&](vec3 m){for(auto&x:B)if(m.x>x[0]&&m.x<x[2]&&m.z>x[1]&&m.z<x[3])return true;return false;};
  k.Each([&](const dtMeshTile*t,const dtPoly*p,int id){if(k.part[id]>=0){auto m=mid(t,p);if(m.y>=H0+30||box(m)||k.area[k.part[id]]>50000)high[k.part[id]]=true;}});
  k.Each([&](const dtMeshTile*t,const dtPoly*p,int id){if(k.part[id]>=0&&!high[k.part[id]])drop.insert({t->header->x,t->header->y,(int)(p-t->polys)});});
  size_t at=4+sizeof(dtNavMeshParams);for(uint32_t i=0;i<nt;i++){uint32_t z;memcpy(&z,b.data()+at+4,4);auto*d=b.data()+at+8;at+=8+z;auto*H=(dtMeshHeader*)d;auto*P=(dtPoly*)(d+dtAlign4(sizeof(dtMeshHeader))+dtAlign4(12*H->vertCount));for(int j=0;j<H->polyCount;j++)if(drop.count({H->x,H->y,j})){P[j].flags=2048;P[j].setArea(11);}}printf("scraps %d\n",(int)drop.size());}
 uLongf z=compressBound(b.size());std::vector<unsigned char>q(z);compress2(q.data(),&z,b.data(),b.size(),9);h[1]=z;f=fopen(v[3],"wb");fwrite(mg,9,1,f);fwrite(h,12,1,f);fwrite(q.data(),z,1,f);fclose(f);printf("switched off %d of %d\n",off,all);}
