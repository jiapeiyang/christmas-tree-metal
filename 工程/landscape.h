// Panoramic relief map. Heights are measured in units of the picture height.
#include <algorithm>
#include <vector>
#include <random>
#include <cmath>
using namespace std;
static mt19937 rng(25122026);
float U(){return float(rng())/4294967296.f;}
float sq(float a){return a*a;}
float sat(float a){return clamp(a,0.f,1.f);}
float mixf(float a,float b,float t){return a+(b-a)*t;}
float hash2(int x,int y){
 unsigned i=unsigned(x)*753241u+unsigned(y)*17647723u;
 i=(i^(i>>16))*0x7feb352du;i=(i^(i>>15))*0x846ca68bu;
 return float(i^(i>>16))/4294967296.f;
}
float noise(float x,float y){
 int i=floor(x),j=floor(y);float a=x-i,b=y-j;
 a*=a*(3-2*a);b*=b*(3-2*b);
 return mixf(mixf(hash2(i,j),hash2(i+1,j),a),mixf(hash2(i,j+1),hash2(i+1,j+1),a),b);
}
constexpr int LW=8192,LH=1280;
struct Pixel{unsigned char r,g,b,a;};
vector<Pixel> alpine(){
 vector<Pixel> map(LW*LH);
 auto put=[&](int x,int y,Pixel p){if(x>=0&&x<LW&&y>=0&&y<LH)map[y*LW+x]=p;};
 auto tone=[](float r,float g,float b){return Pixel{(unsigned char)clamp(r,0.f,255.f),(unsigned char)clamp(g,0.f,255.f),(unsigned char)clamp(b,0.f,255.f),255};};
 vector<float>prev(LW),row(LW);
 for(int layer=0;layer<3;layer++){
  fill(prev.begin(),prev.end(),0);
  for(int k=0;k<=440;k++){
   float z=k/440.f;
   for(int x=0;x<LW;x++){
    float u=x/4096.f-1.f, v=u+.03f*z+.004f*noise(50*u,8*z);
    float crest=.06+.092*abs(sin(v*7+layer*.26f))+.07*noise(u*7,layer*18+1);
    float r=0,amp=.092,f=12;
    for(int i=0;i<8;++i){
     float n=noise(v*f+layer*101,z*.145f*f+layer*29);
     r+=amp*(.36-abs(2*n-1));f*=2.06;amp*=.52;
    }
    row[x]=max(0.f,4096.f*((crest+r)*(1-.26f*layer)*(.7f+.3f*min(z*4,1.f))-abs(z-.25f)*.31f));
   }
   for(int x=1;x<LW-1;x++){
    float y=row[x],dx=(row[x+1]-row[x-1])*.5f,dz=(y-prev[x])*.65f;
    float len=sqrt(1+dx*dx+dz*dz),lit=sat((dx*(x<LW/2?-1:1)*.85f+.47f+.2f*dz)/len);
    float h=y/4096, snow=sat((h-.038f+noise(x*.016,k*.02)*.034f)*18+(1.f/len-.7f)*1.35f);
    float val=(.14f+lit*.86f)*(.19f+.81f*snow)*(.91+.09*U());
    float fog=(2-layer)*.49f+exp(-h*30)*.38f;
    auto c=tone(6+fog*21+val*117,17+fog*39+val*140,31+fog*53+val*151);
    for(int j=max(0,int(y));j<=int(prev[x]);j++)put(x,j,c);
   }
   row.swap(prev);
  }
 }
 for(int layer=0;layer<4;layer++){
  auto ground=[&](int x){return int(3+(3-layer)*(10+noise(.002*x,layer)*32)+5*noise(x*.03,layer));};
  for(int x=0;x<LW;x++){
   int y=ground(x);auto c=tone(4+3*(3-layer),13+6*(3-layer),24+10*(3-layer));
   for(int j=0;j<y;j++)put(x,j,c);
   if(U()<.22){
    int tall=9+int(pow(U(),3)*(28+layer*10));
    for(int i=0;i<tall;i++){
     int w=(tall-i)*(.05+.16*U());
     for(int a=-w;a<=w;a++)put(x+a,y+i,c);
    }
   }
  }
  if(layer==2)for(int n=0;n<56;n++){
   int mid=int(U()*LW);
   for(int j=0;j<14;j++){
    int x=mid+(U()-.5)*250,y=ground(x)+U()*14,w=3+U()*10;
    for(int a=-w;a<=w;a++){
     int top=y+w*.95+(w-abs(a))*.65;
     for(int i=y;i<top;i++)put(x+a,i,{11,22,36,255});
     put(x+a,top,{105,132,159,255});put(x+a,top+1,{81,110,140,255});
     if((a+w)%5==2)for(int b=1;b<=3;b++)for(int l=0;l<2;l++)put(x+a+l,y+b,{255,190,87,255});
    }
   }
  }
 }
 return map;
}
