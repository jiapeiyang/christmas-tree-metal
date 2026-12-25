#import <AppKit/AppKit.h>
int main(){
 @autoreleasepool{
 int w=2160,h=3840;
 auto bmp=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
 [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:bmp]];
 auto draw=[&](NSString*s,NSString*font,float size,float y,float space){
  NSFont *f=[NSFont fontWithName:font size:size];
  if(!f){NSLog(@"missing font %@",font);exit(1);}
  NSDictionary *style=@{NSFontAttributeName:f,NSForegroundColorAttributeName:[NSColor whiteColor],NSKernAttributeName:@(space)};
  NSSize bounds=[s sizeWithAttributes:style];
  NSLog(@"%@ width %.0f",font,bounds.width);
  [s drawAtPoint:NSMakePoint((w-bounds.width+space)*.5,h-y*h-bounds.height*.5) withAttributes:style];
 };
 draw(@"Merry Christmas",@"SnellRoundhand",242,.102,0);
 draw(@"岁末将至，平安喜乐。",@"Songti SC",75,.167,13);
 draw(@"愿所有美好，都如期而至。",@"Songti SC",75,.197,13);
 draw(@"2026.12.25",@"Baskerville",63,.906,18);
 NSMutableData *raw=[NSMutableData dataWithLength:w*h];
 for(int j=0;j<h;j++)for(int i=0;i<w;i++) ((unsigned char*)raw.mutableBytes)[j*w+i]=bmp.bitmapData[j*bmp.bytesPerRow+i*4+3];
 [raw writeToFile:@"caption.raw" atomically:YES];
 }
}
