#include "landscape.h"
struct Light{float r,y,a,size,red,green,blue,type,seed,birth,b,c;};
vector<Light> lights(){
 vector<Light> L;
 const float tau=M_PI*2;
 auto add=[&](float r,float y,float a,float size,float R,float G,float B,int type,float birth,float b=0,float c=0){
 L.push_back({r,y,a,size,R,G,B,float(type),U(),birth,b,c});
 };
 // Radiating sprays of needles. Each branch splits into small curved twigs.
 for(int tier=0;tier<16;tier++){
  float v=tier/16.f,root=.45+v*9.05;
  int count=28-tier;
  for(int j=0;j<count;j++){
   float ori=tau*(j+U()*.35)/count+1.33*tier;
   float span=(3.65f*pow(1-v,.90f))*(.84+.18*U());
   float slope=.88+U()*.4;
   for(int k=0;k<28;k++){
    float t=(k+U())/28,side=(k%2?1:-1);
    for(int m=0;m<9;m++){
     float s=U(),r=span*(.08+.92*t+.12*s*(1-t)),a=ori+side*s*(1-t*.88)*.26;
     float y=root+(1.18-slope*t+.18*pow(t,7)+s*.32)*(1-v*.73)+.09*(U()-.5);
     float power=(.13+pow(U(),5)*4)*(.3+.7*t);
     float rnd=U(), sz=.006+.018*pow(U(),2);
     if(rnd<.12)add(r,y,a,sz,power*.4,power*.78,power,0,y/10);
     else if(rnd<.44)add(r,y,a,sz,power*.031,power*.32,power*.27,0,y/10);
     else add(r,y,a,sz,power,power*(.36+.31*U()),power*.125,0,y/10);
    }
   }
  }
 }
 // Braided helices with a bright centre and a fine scattering of sparks.
 for(int i=0;i<30000;i++){
  float h=U(),strand=(i%3)-1,w=pow(U(),4),phi=U()*tau;
  float a=h*tau*4.65+1.9+strand*.026;
  float r=(3.97*pow(1-h,.91)+.025)+cos(phi)*w*.28;
  float y=.55+9.29*h+.27*sin(a*1.9)*(.99-h)+.12*strand*sin(a*1.32)+sin(phi)*w*.25;
  float p=(.3+U()*1.2)*(1-w*.89)*(.38+.62*(1-h));
  add(r,y,a,.006+.012*U(),p,p*(.35+.31*U()),.095*p,1,h);
 }
 for(int i=0;i<680;i++){
  float h=U(),a=U()*tau,r=(3.45+U()*.45)*pow(1-h,.91);
  float q=U();add(r,.63+9.05*h,a,.014+.026*U(),5,q<.3?4:2.3,q<.3?3:.4,2,h);
 }
 for(int row=0;row<10;row++){
  int n=17-row;float off=U()*tau;
  for(int i=0;i<n;i++){
   float h=.037+row*.091+.044*U(),a=tau*(i+U()*.32)/n+off;
   float radius=(.07+.105*U())*(1-h*.45);
   int col=(int)(U()*5);
   add((3.65+.14*U())*pow(1-h,.92),.57+9.03*h,a,radius,col==0?.65:1,col<=1?.05:col==2?.84:.55,col<=1?.065:col==2?.65:.17,3,h,col);
  }
 }
 for(int i=0;i<4800;i++)add(3.9+pow(U(),2)*2.3,U()*10,U()*tau,.003+.014*U(),2,.88,.25,4,U());
 for(int i=0;i<5500;i++)add(U(),U(),U(),U(),.72,.86,1,5,U());
 for(int i=0;i<3000;i++)add(U(),U(),U(),U(),.55,.8,1,6,U());
 return L;
}
