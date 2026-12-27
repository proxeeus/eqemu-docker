#define main navcheck_main
#include "navcheck.cpp"
#undef main
// routes old.nav new.nav npcs.txt : patrol stretches, and "chases" from every walking spawn to up to 12 others within 400 units
struct R{int ok;float len,low;};
R Go(Nav&n,vec3 a,vec3 b){vec3 sa,sb;auto s=n.Nearest(a,&sa),e=n.Nearest(b,&sb);R r{0,0,1e9};if(!s||!e)return r;dtPolyRef p[256];int c=0;n.query->findPath(s,e,&sa.x,&sb.x,&n.filter,p,&c,256);if(!c)return r;
 vec3 end=sb;if(p[c-1]!=e){n.query->closestPointOnPoly(p[c-1],&sb.x,&end.x,0);}
 std::vector<float>q(3*2048);int k=0;n.query->findStraightPath(&sa.x,&end.x,p,c,q.data(),0,0,&k,2048,DT_STRAIGHTPATH_AREA_CROSSINGS|DT_STRAIGHTPATH_ALL_CROSSINGS);
 for(int i=0;i<k;i++){r.low=std::min(r.low,q[3*i+1]);if(i)r.len+=std::hypot(std::hypot(q[3*i]-q[3*i-3],q[3*i+1]-q[3*i-2]),q[3*i+2]-q[3*i-1]);}
 r.ok=p[c-1]==e&&std::hypot(end.x-b.x,end.z-b.z)<12?1:0;return r;}
int main(int c,char**v){Nav o,n;o.Load(v[1]);n.Load(v[2]);FILE*f=fopen(v[3],"r");char l[4096],nm[256];std::vector<vec3>S;struct T{vec3 a,b;std::string w;};std::vector<T>P,C;vec3 last;bool have=false;std::string g;
 while(fgets(l,sizeof l,f)){int i,k,gr,t,q,u;float x,y,z;if(sscanf(l,"S %d %d %d %f %f %f",&i,&k,&gr,&x,&y,&z)==6){if(!k)S.push_back({x,z,y});}else if(sscanf(l,"G %d %d %d %d %255[^\n]",&gr,&t,&q,&u,nm)==5){have=false;g=std::string(nm)+" grid "+std::to_string(gr);if(q==1||q==2)g="";}else if(sscanf(l,"W %f %f %f",&x,&y,&z)==3){vec3 p(x,z,y);if(have&&g!="")P.push_back({last,p,g});last=p;have=true;}}
 for(size_t i=0;i<S.size();i++){int k=0;for(size_t d=1;d<S.size()&&k<12;d++){auto b=S[(i+d*7)%S.size()];float h=std::hypot(S[i].x-b.x,S[i].z-b.z);if(h>20&&h<400&&std::fabs(S[i].y-b.y)<150)C.push_back({S[i],b,"chase"}),k++;}}
 for(auto*L:{&P,&C}){int all=0,on=0,no=0,both=0,longer=0,shorter=0,dip=0;std::vector<std::pair<float,std::string>>w;for(auto&t:*L){auto a=Go(o,t.a,t.b),b=Go(n,t.a,t.b);all++;if(a.ok&&!b.ok){on++;char m[200];snprintf(m,200,"LOST (%.0f,%.0f,%.0f)->(%.0f,%.0f,%.0f) %s",t.a.x,t.a.z,t.a.y,t.b.x,t.b.z,t.b.y,t.w.c_str());w.push_back({1e6,m});}if(!a.ok&&b.ok)no++;if(a.ok&&b.ok){both++;if(b.len>a.len*1.3+20){longer++;char m[200];snprintf(m,200,"longer %.0f to %.0f low %.0f>%.0f (%.0f,%.0f,%.0f)->(%.0f,%.0f,%.0f) %s",a.len,b.len,a.low,b.low,t.a.x,t.a.z,t.a.y,t.b.x,t.b.z,t.b.y,t.w.c_str());w.push_back({b.len-a.len,m});}if(a.len>b.len*1.3+20)shorter++;if(b.low<a.low-30)dip++,(getenv("D")?printf("     dip %.0f>%.0f (%.0f,%.0f,%.0f)->(%.0f,%.0f,%.0f) %s\n",a.low,b.low,t.a.x,t.a.z,t.a.y,t.b.x,t.b.z,t.b.y,t.w.c_str()):0);}}
 printf("  %s %d: works in both %d, only new %d, ONLY OLD %d | longer %d shorter %d dips lower %d\n",L==&P?"patrol":"chase ",all,both,no,on,longer,shorter,dip);std::sort(w.rbegin(),w.rend());for(size_t i=0;i<w.size()&&i<6;i++)printf("     %s\n",w[i].second.c_str());}
}
