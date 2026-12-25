#import <Metal/Metal.h>
#import <Foundation/Foundation.h>
#include <chrono>
#include "scene.h"
struct Frame{float t,d,eye,aim,angle,f,star,scale;};
float smooth(float a,float b,float x){
 float p=sat((x-a)/(b-a));return p*p*(3.f-2.f*p);
}
Frame shot(float t,float scale){
 float back=smooth(2.65,10.45,t),into=smooth(10.63,14.76,t),out=smooth(16.02,22.45,t),last=smooth(20.85,30.8,t);
 float d=5.45+15.3*back-16.55*into+16.75*out+4.42*last;
 float aim=.84+4.31*back-1.21*smooth(10.46,13.35,t)+5.17*smooth(13.48,17.76,t)-4.3*smooth(18.55,23.7,t)+.11*last;
 float eye=.95+1.46*back+(aim-2.38)*smooth(10.6,14.6,t)-.48*smooth(14.,17.1,t)-2.15*smooth(18.62,22.88,t);
 float spin=.08*t+1.4*smooth(3.,11.3,t)+2.96*smooth(10.81,18.81,t)+.6*smooth(18.5,30.,t);
 return {t,d,eye,aim,spin,1.12,0,scale};
}
int main(int argc,const char**argv){
 @autoreleasepool {
 if(argc!=4){fprintf(stderr,"film WIDTH FIRST_FRAME EXCLUSIVE_END\n");return 2;}
 int w=atoi(argv[1]),h=w*16/9,first=atoi(argv[2]),end=atoi(argv[3]);
 id<MTLDevice>dev=MTLCreateSystemDefaultDevice();
 id<MTLCommandQueue>queue=[dev newCommandQueue];
 NSError *error=nil;
 NSString*source=[NSString stringWithContentsOfFile:@"Winter.metal" encoding:NSUTF8StringEncoding error:&error];
 auto lib=[dev newLibraryWithSource:source options:nil error:&error];
 if(!lib){NSLog(@"%@",error);return 1;}
 auto fp=MTLPixelFormatRGBA16Float,bgra=MTLPixelFormatBGRA8Unorm;
 auto make=[&](NSString*v,NSString*f,MTLPixelFormat format,bool blend=false){
   NSError *err=nil;
   auto d=[MTLRenderPipelineDescriptor new];d.vertexFunction=[lib newFunctionWithName:v];d.fragmentFunction=[lib newFunctionWithName:f];
   auto color=d.colorAttachments[0];color.pixelFormat=format;
   if(blend){color.blendingEnabled=YES;color.sourceRGBBlendFactor=MTLBlendFactorOne;color.destinationRGBBlendFactor=MTLBlendFactorOneMinusSourceAlpha;}
   auto p=[dev newRenderPipelineStateWithDescriptor:d error:&err];if(!p){NSLog(@"%@",err);exit(2);}return p;
 };
 auto world=make(@"screen",@"world",fp),particles=make(@"spawn",@"spark",fp,true),combine=make(@"screen",@"combine",fp),grade=make(@"screen",@"grade",bgra);
 auto tex=[&](MTLPixelFormat f,int width,int height,bool mip,bool shared=false){
   auto d=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:f width:width height:height mipmapped:mip];
   d.storageMode=shared?MTLStorageModeShared:MTLStorageModePrivate;
   d.usage=MTLTextureUsageShaderRead|MTLTextureUsageRenderTarget;
   return [dev newTextureWithDescriptor:d];
 };
 auto terrain=tex(MTLPixelFormatRGBA8Unorm,LW,LH,false,true);
 auto letters=tex(MTLPixelFormatR8Unorm,2160,3840,true,true);
 NSData *bitmap=[NSData dataWithContentsOfFile:@"caption.raw"];if(bitmap.length!=2160*3840)return 3;
 [letters replaceRegion:MTLRegionMake2D(0,0,2160,3840) mipmapLevel:0 withBytes:bitmap.bytes bytesPerRow:2160];
 auto mip=[](id<MTLCommandBuffer>cmd,id<MTLTexture>dest){
  auto blit=[cmd blitCommandEncoder];[blit generateMipmapsForTexture:dest];[blit endEncoding];
 };
 auto init=[queue commandBuffer];mip(init,letters);[init commit];
 auto map=alpine();
 [terrain replaceRegion:MTLRegionMake2D(0,0,LW,LH) mipmapLevel:0 withBytes:map.data() bytesPerRow:LW*4];
 auto stars=lights();
 int count=int(stars.size());
 auto data=[dev newBufferWithBytes:stars.data() length:sizeof(Light)*count options:MTLResourceStorageModeShared];
 auto bg=tex(fp,w,h,false),tree=tex(fp,w,h,true),hdr=tex(fp,w,h,true);
 id<MTLTexture>output[3];id<MTLCommandBuffer>commands[3];
 for(int i=0;i<3;i++)output[i]=tex(bgra,w,h,false,true);
 vector<unsigned char>frame(w*h*4);
 auto start=chrono::steady_clock::now();
 for(int i=first;i<end+2;i++)@autoreleasepool{
  if(i<end){
   auto cmd=[queue commandBuffer];commands[i%3]=cmd;
   Frame a=shot(i/60.f,w/2160.f);
   auto begin=[&](id<MTLTexture>dest,id<MTLRenderPipelineState>pipeline,bool clear=false,bool load=false){
    auto pass=[MTLRenderPassDescriptor renderPassDescriptor];auto color=pass.colorAttachments[0];color.texture=dest;
    color.loadAction=load?MTLLoadActionLoad:clear?MTLLoadActionClear:MTLLoadActionDontCare;
    color.storeAction=MTLStoreActionStore;color.clearColor=MTLClearColorMake(0,0,0,0);
    auto enc=[cmd renderCommandEncoderWithDescriptor:pass];[enc setRenderPipelineState:pipeline];
    [enc setFragmentBytes:&a length:sizeof(a) atIndex:0];[enc setVertexBytes:&a length:sizeof(a) atIndex:0];return enc;
   };
   auto plane=[&](id<MTLTexture>dest,id<MTLRenderPipelineState>pipeline,id<MTLTexture>src,id<MTLTexture>src2){
    auto enc=begin(dest,pipeline);[enc setFragmentTexture:src atIndex:0];if(src2)[enc setFragmentTexture:src2 atIndex:1];
    [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];[enc endEncoding];
   };
   auto dots=[&](id<MTLTexture>dest,int offset,int n,bool clear){
    auto enc=begin(dest,particles,clear,!clear);[enc setVertexBuffer:data offset:offset*sizeof(Light) atIndex:1];
    [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:n];[enc endEncoding];
   };
   plane(bg,world,terrain,nil);dots(bg,count-3000,3000,false);
   dots(tree,0,count-8500,true);mip(cmd,tree);
   plane(hdr,combine,bg,tree);dots(hdr,count-8500,5500,false);mip(cmd,hdr);
   plane(output[i%3],grade,hdr,letters);
   [cmd commit];
  }
  if(i>=first+2){
   int s=(i-2)%3;auto cmd=commands[s];[cmd waitUntilCompleted];if(cmd.error){NSLog(@"%@",cmd.error);return 4;}
   [output[s] getBytes:frame.data() bytesPerRow:w*4 fromRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0];
   if(fwrite(frame.data(),1,frame.size(),stdout)!=frame.size())return 5;
   if((i-1-first)%60==0||i==end+1)fprintf(stderr,"%d/%d frames, %.2fs\n",i-1-first,end-first,chrono::duration<double>(chrono::steady_clock::now()-start).count());
  }
 }
 }
}
