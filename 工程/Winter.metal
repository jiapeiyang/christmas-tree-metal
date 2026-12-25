#include <metal_stdlib>
using namespace metal;
struct Frame {float t,d,eye,aim,angle,f,star,scale;};
constant float PI=3.14159265;
constant float W=.5625;
constant sampler linearClamp(coord::normalized,filter::linear,address::clamp_to_edge,mip_filter::linear);
float sm(float a,float b,float x){return smoothstep(0.f,1.f,(x-a)/(b-a));}
float hash(float2 p){
 float3 v=fract(p.xyx*float3(.1031,.1030,.0973));v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);
}
float noise(float2 p){
 float2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+float2(1,0)),f.x),mix(hash(i+float2(0,1)),hash(i+1.),f.x),f.y);
}
float nebula(float2 p){
 float s=0,w=.5;
 for(int i=0;i<6;i++){s+=noise(p)*w;p=float2(p.x*1.65-p.y*1.3,p.x*1.3+p.y*1.65)+12.7;w*=.52;}
 return s;
}
float sq(float x){return x*x;}
float horizon(Frame a){return .5+(a.aim-a.eye)*a.f/a.d;}
float base(Frame a){return .5+a.aim*a.f/a.d;}
float2 top(Frame a){return float2(0,base(a)-10.17*a.f/a.d);}
float2 flake(float t,float y){
 float h=clamp(t/3.,0.,1.);
 return float2((.071*sin(6.283*h-1.)+.017*sin(h*12.))*(1.-h*h),mix(.135,y,h)+.021*sin(h*12.566)*(1.-h));
}
struct V {float4 pos[[position]];float2 uv;};
vertex V screen(uint id[[vertex_id]]){
 float2 p=float2((id<<1)&2,id&2);return {float4(p*float2(2,-2)+float2(-1,1),0,1),p};
}
fragment half4 world(V v[[stage_in]],constant Frame&A[[buffer(0)]],texture2d<float> mountain[[texture(0)]]){
 float t=A.t,skyline=horizon(A)+.013,shore=base(A);
 float2 uv=v.uv;float x=(uv.x-.5)*W,y=uv.y,dy=y-skyline;
 float water=step(0.,dy),w=abs(dy),b=y-shore;
 float2 wave=float2(x*42,w*610);
 float n=noise(wave+float2(t*.65,-t*.89))-.5;
 float m=noise(wave*float2(2.,2.2)+float2(t*.77,t*.6))-.5;
 float rip=n+m*.54+.22*sin(w*690+t*2+x*36);
 float z=w+water*rip*(.0015+.055*w);
 float u=x+.12*sin(A.angle*.58)+water*(m*.027+n*.02)*w;
 float2 p=float2(u,z);float neb=nebula(p*6.5+float2(t*.004,0));
 float wind=sm(16.9,21.6,t);
 float3 c=mix(float3(.0006,.002,.012),float3(.016,.073,.151),exp(-z*6));
 c+=float3(.016,.035,.085)*sq(neb)*(.35+1.5*exp(-sq((z-.38-.6*u)*7)));
 c+=float3(.019,.028,.065)*exp(-sq((z-.32-.55*u)*6))*pow(neb,3.)*3.;
 if(wind>.001){
  float3 aur=0.;
  for(int k=0;k<3;k++){
   float sx=u*(1.+.13*k)-z*.21+.028*sin(t*.35+k)+.44*k;
   float band=.23+.1*k+.083*sin(sx*8+t*.3)+.08*noise(float2(sx*5,t*.17))+.015*sin(sx*43+.6*t);
   float dd=z-band;
   float ray=.28+.65*noise(float2(sx*145,t*.29))+.35*noise(float2(sx*570,t*.19));
   aur+=mix(float3(.014,.40,.24),float3(.086,.064,.265),sm(.01,.2,dd))*ray*exp(-abs(dd)*10.)*sm(-.018,.03,dd)*(.56+.5*sin(sx*14+2*k+t*.49));
  }
  c+=aur*wind*.48*(1.-.48*sm(23.,26.,t)*sm(.26,.13,y));
 }
 c+=float3(.26,.14,.05)*(wind*.33+.075)*exp(-z*23);
 if(z<.313){
  float4 hill=mountain.sample(linearClamp,float2(.5+u*.5,z*3.2));
  float3 cliff=hill.rgb*hill.rgb*(.26+.28*wind);
  if(hill.r>.66)cliff+=float3(1,.54,.16)*2.;
  c=mix(c,cliff,hill.a);
 }
 c*=.28+.72*sm(.4,5.5,t);
 if(water>.5){
  c=c*float3(.49,.62,.78)*(.95+.42*rip)*exp(-w*2.4)+float3(.001,.005,.012);
  float rad=length(float2(x,b*5.4));
  float bankRadius=length(float2(x,b*8.65));
  float variation=.042*noise(float2(x*39,b*120))+.013*noise(float2(x*117,b*405))+.003*rip;
  float edge=bankRadius+variation-.222;
  float island=sm(.012,-.006,edge)*sm(3.25,6.8,t)*sm(-.037,-.006,b);
  float waveTime=t-3.;
  float boost=sm(2.97,3.32,t)*sm(7.,3.5,t);
  float energy=exp(-sq(rad*4))*(.019+.54*exp(-abs(waveTime)*1.7)+.038*wind)*sm(2.7,3.15,t);
  float grain=noise(float2(x*130,b*606));
  float3 ice=float3(.031,.075,.14)*(.53+.49*wind)*(.12+.39*grain+.78*exp(-abs(edge+.026)*19.));
  ice+=float3(1,.54,.13)*energy*(.6+.9*grain)*exp(-abs(b)*74.);
  ice+=float3(1.,.71,.32)*pow(grain,18.)*1.4;
  ice*=.39+.61*sm(.014,.089,bankRadius);
  c=mix(c,ice,island);
  float d=rad-waveTime*.18;
  c+=float3(1,.51,.13)*boost*(3.*exp(-abs(d)*205)+.45*exp(-abs(d+.04)*163)+.26*exp(-abs(d)*25));
  c+=float3(.16,.27,.42)*max(0.,rip-.52)*exp(-w*7)*.32;
 }
 c*=.42+.58*sm(0.,2.,t);
 return half4(half3(c),1.h);
}
struct Light{float4 geom,rgba,meta;};
struct Sprite{float4 pos[[position]];float2 q;float4 col;float4 par;};
vertex Sprite spawn(uint id[[vertex_id]],uint idx[[instance_id]],constant Frame&A[[buffer(0)]],device const Light*lights[[buffer(1)]]){
 Light P=lights[idx];
 float r=P.geom.x,y=P.geom.y,a=P.geom.z,sz=P.geom.w,t=A.t;
 int kind=int(P.rgba.w);float3 col=P.rgba.rgb;
 float seed=P.meta.x,h=P.meta.y;
 float2 center=0;float radius=0,alpha=0,blur=0;
 float ph=seed*643.;
 if(kind==5){ // windblown, defocused snow
  float depth=.18+.82*r*r,fall=.018+.059*depth;
  center=float2((fract(a+.035*sin(t*.92+ph)+t*.024-.082*A.angle)-.5)*.59,fract(y+fall*t)*1.04-.02);
  radius=.00032+.0011*depth*sz+.004*pow(depth,12.)*sz;
  col*= (.067+.77*sz*sz)*(.8+.2*sin(ph+t*2.5))*sm(1.1,.84,depth)*(.17+.83*sm(0.,4.,t));
  blur=sm(.83,1.,depth);
 }else if(kind==6){
  center=float2((fract(a-.16*sin(A.angle*.58))-.5)*.62,fract(y)*.87-.08);
  radius=.00024+.00071*pow(r,6.);
  col*=(.12+1.54*pow(sz,5.))*(.74+.26*sin(5*t+ph))*sm(horizon(A)+.004,horizon(A)-.135,center.y)*sm(0.,3.,t);
 }else{
  float grow=3.38+7.8*h+.42*seed;
  float progress=sm(grow-1.1,grow+.36,t),alive=sm(grow-1.05,grow-.24,t);
  float close=sm(11.5,14.4,t)*sm(17.6,16.1,t);
  if(kind==4){
   float path=fract(seed+t*(.047+.034*h));
   y=path*10.8;r*=pow(1.-path,.74);
   a+=t*.36+path*19;
   alive=sm(3.5+path*7.,5.+path*7.,t)*sm(1.,.7,path);
   col*=.4+.45*sin(ph+t*3.2);
  }else{
   float swirl=1.-progress;
   a+=swirl*(3.55+seed*1.55);
   r+=swirl*(1.3+2.*seed);
   y=mix(max(0.,y-2.35-1.3*seed),y,progress);
   if(kind==3)alive=sm(grow+.02,grow+1.1,t);
   col*=.90+.10*sin(2.*t+ph);
   if(kind==1)col*=1.37+3.1*pow(max(0.,cos(38*h-3.4*t)),16.);
   if(kind==2)col*=.4+1.6*pow(.5+.5*sin(3.8*t+ph),4.);
  }
  a+=A.angle;
  float z=A.d-r*cos(a);
  float k=A.f/max(.16,z);
  center=float2(r*sin(a)*k,horizon(A)-(y-A.eye)*k);
  float front=sm(-.55,.76,cos(a));
  float dof=abs(z-(A.d-2.+.155*A.aim));
  blur=close*sm(.35,3.7,dof);
  float focal=sz*k;
  radius=sqrt(sq(focal)+sq(blur*.0048)+sq(.00024/A.scale));
  alive*=sm(3.03,3.94,t)*sm(.34,1.4,z)*sm(base(A)+.003,base(A)-.006,center.y);
  if(kind==3){
    alive*=sm(-.04,.51,cos(a));radius*=sm(0.,.72,alive);
    alpha=alive;
  }else {
    col*=sq(focal/radius)*alive*(.17+.83*front);
    if(kind==2){alpha=sm(.44,.94,seed)*pow(.5+.5*sin(ph+3*t),7.)*(1.-blur);radius*=6.;}
  }
  if(alive<.001)center.y=8.;
 }
 float2 q=float2(id&1,id>>1)*2.-1.;
 float2 screenPos=center+q*radius;
 float2 xy=float2(screenPos.x*2./W,1.-2.*screenPos.y);
 return {float4(xy,0,1),q,float4(col,alpha),float4(kind,blur,seed,P.meta.z)};
}
fragment half4 spark(Sprite in[[stage_in]],constant Frame&A[[buffer(0)]]){
 float2 q=in.q;
 float d=dot(q,q);
 if(d>1.)discard_fragment();
 int k=int(in.par.x);
 float3 c=in.col.rgb;
 float alpha=0;
 if(k==3){
  float z=sqrt(1.-d),rim=pow(1.-z,2.);
  float3 normal=float3(q,z),R=reflect(float3(0,0,-1),normal);
  float3 L=normalize(float3(-.5,-.7,.4));
  float spec=pow(saturate(dot(normal,normalize(L+float3(0,0,1)))),95.);
  float sky=sm(.12,-.18,R.y-.13*sin(R.x*9));
  float window=sm(.25,.18,abs(q.x+.34))*sm(.12,.09,abs(q.y+.48+.1*q.x));
  float stripe=pow(.5+.5*cos(22*R.x+12*R.y+A.angle*2),14.)*exp(-sq((R.y+.15)*4));
  c=c*(.049+.43*sky+.38*rim+.74*pow(saturate(dot(normal,-L)),4.))+float3(1,.84,.54)*(spec*3.+window*.4+stripe*.7+.7*rim)+float3(.044,.066,.11)*sky;
  c+=float3(1,.61,.21)*pow(.5+.5*sin(36*R.y+14*R.x+in.par.z*27),26.)*sm(.47,1.,d);
  alpha=sm(1.,.89,d)*in.col.w;
  c*=alpha;
 }else if(k==2){
  float2 p=abs(q);
  c*=exp(-d*98.)+in.col.w*exp(-min(p.x,p.y)*48.)*sq(1.-sqrt(d));
 }else if(k==5){
  c*=mix(exp(-d*3.6),sm(1.,.62,d)*.28,in.par.y);
 }else c*=exp(-d*4.4);
 return half4(half3(c),half(alpha));
}
float segment(float2 p,float2 a,float2 b){
 float2 v=p-a;
 return length(v-b*saturate(dot(v,b)/dot(b,b)));
}
float2 fold(float2 p,float count,float spin){
 float a=atan2(p.x,-p.y)+spin,s=2.*PI/count;
 float theta=(fract(a/s+.5)-.5)*s;
 return float2(abs(sin(theta)),cos(theta))*length(p);
}
float3 jewel(float2 p,float t){
 float2 a=fold(p,5,0.);
 float d=segment(a,float2(0,1),float2(.262,-.64));
 float side=a.y+2.443*a.x;
 float angle=atan2(p.x,-p.y),f=fract(angle*5./(2.*PI));
 float lit=.4+.44*cos(floor(10.*angle/(2.*PI))*2.513+t*.64);
 float3 col=mix(float3(.95,.25,.025),float3(2.2,1.62,.6),lit)*(.55+.8*side);
 col+=float3(1.8,1.41,.65)*exp(-min(a.x,abs(a.x*.809-a.y*.588))*83.);
 return col*sm(1.04,.96,side)+float3(2.5,1.58,.4)*exp(-58.*d);
}
float3 iceflake(float2 q,float t){
 float2 p=fold(q,6,t*.84+.24);
 float d=segment(p,float2(0),float2(0,1));
 for(int i=0;i<4;i++){
  float h=.29+.156*i;
  d=min(d,segment(p,float2(0,h),float2(.193-.031*i,.12-.012*i)));
 }
 d=min(d,segment(p,float2(0,.38),float2(.139,-.139)));
 d=min(d,abs(length(p-float2(0,.932))-.045));
 d=min(d,abs(length(p-float2(.088,.152))-.088));
 d=min(d,segment(p,float2(0,.695),float2(.13,-.074)));
 float val=sm(.026,.009,d)+.33*exp(-d*14.)+.75*exp(-length(p)*4.);
 return float3(.67,1.48,2.21)*val*(.94+.26*cos(p.y*26+t*5));
}
fragment half4 combine(V v[[stage_in]],constant Frame&A[[buffer(0)]],texture2d<float> landscape[[texture(0)]],texture2d<float> tree[[texture(1)]]){
 float2 uv=v.uv,p=float2((uv.x-.5)*W,uv.y);
 float t=A.t,b=base(A),dy=uv.y-b;
 float3 color=landscape.sample(linearClamp,uv).rgb;
 float3 lights=tree.sample(linearClamp,uv).rgb;
 if(dy>.008){
  float2 wave=float2(p.x*46.,dy*540.);
  float r=noise(wave+float2(t*.41,-t))-.5;
  float r2=noise(wave*float2(2.,2.1)+float2(-t*.27,t*.7))-.5;
  float q=r+r2*.62+.13*sin(dy*510+t*1.33);
  float2 reflected=float2(uv.x+(r*.13+r2*.042)*(.16+dy*3.),b-dy+.015+(.007+dy*.113)*q);
  float lod=clamp(1.3+dy*11.+log2(A.scale),0.,4.);
  float3 ref=tree.sample(linearClamp,reflected,level(lod)).rgb;
  color+=ref*float3(.98,.82,.63)*sm(.009,.026,dy)*(.72+.71*q)*exp(-dy*3.);
 }
 float ht=(b-uv.y)*A.d/A.f;
 float cone=abs(p.x)*A.d/A.f;
 float foliage=sm(3.72,1.67,cone+.318*ht)*sm(-.34,.89,ht)*sm(10.3,8.6,ht)*sm(3.62+.77*ht,4.89+.77*ht,t);
 color=mix(color,float3(.001,.012,.017),.91*foliage);
 color+=lights;
 if(t<3.7){
  float2 pos=flake(t,b),point=p-pos;
  float w=.068-.042*sm(.68,3.,t);
  float2 q=point/w;q.x/=.8+.2*cos(t*4.);
  if(dot(q,q)<1.6)color+=iceflake(q,t)*sm(-.22,.3,t)*sm(3.19,2.97,t);
  color+=float3(.24,.52,1)*exp(-length(point)*26)*sm(3.24,2.8,t)*.38;
  for(int j=1;j<56;j++){
   float age=fract(j*.14159+t*1.21);
   float2 off=(float2(hash(float2(j,1)),hash(float2(j,2)))-.5)*(.058+.045*age);
   float2 delta=p-flake(t-age*.56,b)-off;
   color+=float3(.81,1.4,2)*exp(-dot(delta,delta)*450000.)*(1.-age)*sm(3.6,2.96,t);
  }
 }
 color+=float3(2.8,1.24,.33)*exp(-abs(t-3.)*6.8-length(p-float2(0,b))*24.);
 if(t>16.3){
  float2 q=p-top(A);
  float k=.77*A.f/A.d;
  float flare=exp(-abs(t-18.08)*2.55);
  float growth=sm(16.75,17.98,t);
  if(length(q)<k*1.56)color+=jewel(q/(k*(.05+growth+.16*flare)),t)*growth;
  float2 h=abs(q);
  float3 gold=float3(1.,.59,.22);
  color+=gold*growth*(.14+2.1*flare)*exp(-length(q)*14.);
  color+=gold*(growth*.47+flare*4.)*(exp(-h.x*760.-h.y*13.)+exp(-h.y*990.-h.x*9.));
  color+=gold*(flare*4.)*exp(-length(q)*57.);
  float dist=length(q);
  color+=gold*exp(-abs(dist-(t-18.08)*.29)*218.)*flare*.75;
 }
 return half4(half3(color),1);
}
fragment half4 grade(V v[[stage_in]],constant Frame&A[[buffer(0)]],texture2d<float> hdr[[texture(0)]],texture2d<float> type[[texture(1)]]){
 float2 uv=v.uv;
 float3 c=hdr.sample(linearClamp,uv,level(0)).rgb;
 float3 glow=0;
 for(int i=0;i<4;i++){
  float2 dir=float2((i&1)*2.-1.,(i>>1)*2.-1.);
  float lod=log2(A.scale);
  for(int j=0;j<4;j++){
   float l=max(.1,2.1+lod+float(j)*1.65);
   float2 shift=dir*exp2(l)*.58/float2(hdr.get_width(),hdr.get_height());
   glow+=hdr.sample(linearClamp,uv+shift,level(l)).rgb*(.062+.014*j);
  }
 }
 c+=max(float3(0),glow-float3(.009,.027,.05))*.71;
 float t=A.t;
 float fade=uv.y<.144?sm(24.,25.81,t-.52*uv.x):uv.y<.18?sm(25.2,26.57,t):uv.y<.5?sm(25.98,27.42,t):sm(26.48,27.98,t);
 float a=type.sample(linearClamp,uv).r*fade;
 c*=1.-.34*pow(length((uv-.5)*float2(1.19,1.27)),2.);
 c=1.-exp(-1.29*c);
 c=pow(max(c,0.),float3(.495,.481,.469));
 c=mix(c,float3(1,.924,.746),a);
 c+=(hash(uv*float2(2111,3821))-.5)*.004;
 return half4(half3(c),1.h);
}
