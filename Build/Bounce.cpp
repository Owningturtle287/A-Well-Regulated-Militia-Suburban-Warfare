// Offline diffuse transport on a 20 cm grid. No renderer or third-party libraries required.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <vector>
using namespace std;
constexpr int W=960, D=640, H=74, S=W*D;
struct V {
    float x,y,z;
    float dot(V p)const { return x*p.x+y*p.y+z*p.z; }
    V operator*(float f)const {return {x*f,y*f,z*f};}
    V operator+(V p)const {return {x+p.x,y+p.y,z+p.z};}
    V operator-(V p)const {return {x-p.x,y-p.y,z-p.z};}
};
struct Shape { V p,size,b[3],rgb; float a,glow; };
struct Cell { uint8_t r,g,b,a; V value()const{return V{float(r),float(g),float(b)}*(1.f/255.f);} };
uint8_t q(float v){return (uint8_t)clamp(int(v*255+.5f),0,255);}
Cell pixel(V c,float a){return {q(c.x),q(c.y),q(c.z),q(a)};}
vector<Cell> cells(S*H), lit(S*H);
vector<Shape> lights;
int idx(int x,int y,int z){return x+z*W+y*S;}
V world(int x,int y,int z){return V{x+.5f-W*.5f,y+.5f,z+.5f-D*.5f}*.2f;}
void add(Shape v){
    if(v.a<0){lights.push_back(v);return;}
    V p=v.p*5+V{W/2,0,D/2};
    V r=v.size*2.5f;
    V span={0,0,0};
    for(int i=0;i<3;i++){
        V b=v.b[i]*(i==0?r.x:i==1?r.y:r.z);
        span=span+V{abs(b.x),abs(b.y),abs(b.z)};
    }
    V lo=p-span-V{1,1,1},hi=p+span+V{1,1,1};
    for(int y=max(0,int(lo.y));y<min(H,int(hi.y)+1);y++)
    for(int z=max(0,int(lo.z));z<min(D,int(hi.z)+1);z++)
    for(int x=max(0,int(lo.x));x<min(W,int(hi.x)+1);x++){
        V d=V{x+.5f,y+.5f,z+.5f}-p;
        if(v.a<.9f || v.a==.93f){
            if(d.dot(d)>r.dot(r) && v.a>=.9f)continue;
            V e={d.dot(v.b[0])/max(.54f,r.x),d.dot(v.b[1])/max(.54f,r.y),d.dot(v.b[2])/max(.54f,r.z)};
            if(e.dot(e)>1)continue;
        }else if(abs(d.dot(v.b[0]))>max(.54f,r.x)||abs(d.dot(v.b[1]))>max(.54f,r.y)||abs(d.dot(v.b[2]))>max(.54f,r.z))continue;
        int j=idx(x,y,z);
        if(v.a<.9f && cells[j].a)continue;
        cells[j]=pixel(v.rgb,v.a);
        lit[j]=pixel(v.rgb*v.glow,1);
    }
}
float visibility(int x,int y,int z){
    float transmission=1;
    for(int i=1;i<205;i++){
        int u=x+i,v=y+int(i*.38f+.5f),w=z+int(i*.28f+.5f);
        if(u>=W||v>=H||w>=D)break;
        int alpha=cells[idx(u,v,w)].a;
        if(alpha>200)return 0;
        if(alpha)transmission*=1-alpha/255.f;
    }
    return transmission;
}
// Visibility to three samples across the diffuser. Ignore the first and last
// occupied cells so a worktop does not occlude its own reflected contribution.
float clear_to(V p,V light){
    V v=light-p;
    int n=ceil(sqrt(v.dot(v))*7.5f);
    for(int i=2;i<n-1;++i){
        V q=(p+v*(float(i)/n))*5+V{W/2,0,D/2};
        if(q.y<0||q.y>=H||q.x<0||q.x>=W||q.z<0||q.z>=D)return 0;
        if(cells[idx(q.x,q.y,q.z)].a>200)return 0;
    }
    return 1;
}
int main(int argc,char** argv){
    if(argc!=3)return 2;
    ifstream file(argv[1],ios::binary);
    Shape shape;
    while(file.read((char*)&shape,sizeof shape))add(shape);
    if(lights.empty())return 3;
    cerr<<"Baking "<<lights.size()<<" practical lights\n";
    // A lit voxel contributes one diffuse bounce. Lamps add warm falloff around their fixtures.
    #pragma omp parallel for schedule(dynamic)
    for(int y=0;y<H;y++)for(int z=0;z<D;z++)for(int x=0;x<W;x++){
        int j=idx(x,y,z);
        auto c=cells[j];
        if(!c.a)continue;
        V p=world(x,y,z),L=lit[j].value();
        float sky=visibility(x,y,z);
        L=L+c.value()*.094f+V{.81f*c.r,.57f*c.g,.345f*c.b}*(sky/255.f);
        for(auto& l:lights){
            V d=p-l.p;
            float d2=d.dot(d), r=1-d2/(l.size.x*l.size.x);
            if(r<=0)continue;
            float cone=clamp(.45f-d.y/sqrt(.02f+d2),.22f,1.f);
            float width=l.rgb.z>.8f?.51f:.14f;
            float visible=clear_to(p,l.p)*.5f+.25f*(clear_to(p,l.p+V{width,0,0})+clear_to(p,l.p-V{width,0,0}));
            V paint=c.value();
            V diffuse={paint.x*l.rgb.x,paint.y*l.rgb.y,paint.z*l.rgb.z};
            L=L+diffuse*(min(2.f,l.size.y)*.74f*r*r*cone*visible/(1.f+d2*.19f));
        }
        lit[j]=pixel(L,1);
    }
    // Re-emit a second, albedo-weighted diffuse bounce from occupied cells.
    // Read the first pass from an immutable buffer to keep thread order irrelevant.
    constexpr int secondary=38;
    V hemi[secondary];
    for(int i=0;i<secondary;i++){
        float t=(2.f*i+1)/secondary-1, r=sqrt(1-t*t);
        hemi[i]={cos(i*2.3999632f)*r,t,sin(i*2.3999632f)*r};
    }
    vector<Cell> bounced=lit;
    #pragma omp parallel for schedule(dynamic)
    for(int y=0;y<H;y++)for(int z=0;z<D;z++)for(int x=0;x<W;x++){
        int j=idx(x,y,z);
        if(cells[j].a<200)continue;
        V gathered={0,0,0};
        for(auto d:hemi){
            for(int step=1;step<=44;step++){
                int u=x+lround(d.x*step),v=y+lround(d.y*step),w=z+lround(d.z*step);
                if(u<0||v<0||w<0||u>=W||v>=H||w>=D)break;
                int k=idx(u,v,w);
                if(!cells[k].a)continue;
                if(step>1) gathered=gathered+lit[k].value()*(1.f/(1.f+.0016f*step*step));
                break;
            }
        }
        V c=cells[j].value();
        V reflected={gathered.x*c.x,gathered.y*c.y,gathered.z*c.z};
        bounced[j]=pixel(lit[j].value()+reflected*(.81f/secondary),1.);
    }
    lit.swap(bounced);
    cerr<<"Secondary diffuse pass complete\n";
    constexpr int samples=144;
    V dirs[samples];
    for(int i=0;i<samples;i++){
        float t=(2.f*i+1)/samples-1;
        float r=sqrt(1-t*t);
        dirs[i]={cos(i*2.3999632f)*r,t,sin(i*2.3999632f)*r};
    }
    vector<Cell> probes(S/4*32);
    vector<uint8_t> edges(probes.size());
    #pragma omp parallel for schedule(dynamic)
    for(int yz=0;yz<32*D/2;yz++){
        int y=yz/(D/2)*2,z=yz%(D/2)*2;
        for(int x=0;x<W;x+=2){
            V sum={0,0,0};
            for(V d:dirs){
                float remain=1;
                V L={0,0,0};
                for(int k=1;k<=100;k++){
                    int u=int(x+1+d.x*k),v=int(y+1+d.y*k),w=int(z+1+d.z*k);
                    if(u<0||v<0||w<0||u>=W||v>=H||w>=D)break;
                    int j=idx(u,v,w);
                    int a=cells[j].a;
                    if(!a)continue;
                    float hit=a>200?1.f:a/255.f;
                    L=L+lit[j].value()*(remain*hit);
                    remain*=1-hit;
                    if(remain<.025f)break;
                }
                V ambient=d.y>0?V{.57f,.727f,.878f}*(.72f+.42f*d.y):V{.13f,.117f,.093f};
                sum=sum+L+ambient*remain;
            }
            // Soft spill just above the diffuser, with occluded room boundaries.
            V p=world(x,y,z)+V{.1f,.1f,.1f};
            if(y<34)for(auto &l:lights){
                V d=p-l.p; float r2=d.dot(d);
                if(r2>6.25f||d.y>.68f||d.y< -1.5f)continue;
                float k=1-r2*.16f;
                sum=sum+l.rgb*(samples*.117f*k*k*clear_to(p,l.p)/(1+1.86f*r2));
            }
            float vis=(visibility(x,y,z)+visibility(x+1,y,z)+visibility(x,y,z+1)+visibility(x+1,y,z+1))*.25f;
            int at=yz*(W/2)+x/2;
            probes[at]=pixel(sum*(1.56f/samples),vis);
            // A per-edge visibility stencil prevents separable filtering through walls.
            int j=idx(x+1,y+1,z+1);
            int stride[]={S,W,1};
            for(int i=0;i<3;i++){
                int k=stride[i];
                if((i==1&&z+2>=D)||(i==2&&x+2>=W))continue;
                if(cells[j].a>200||cells[j+k].a>200)edges[at]|=1<<i;
            }
        }
    }
    ofstream out(argv[2],ios::binary);
    out.write((char*)probes.data(),probes.size()*sizeof(Cell));
    out.write((char*)edges.data(),edges.size());
    return out?0:4;
}
