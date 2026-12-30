import AppKit
import CoreGraphics
let out=CommandLine.arguments[1]
let w=1024
let ctx=CGContext(data:nil,width:w,height:w,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.translateBy(x:0,y:CGFloat(w));ctx.scaleBy(x:CGFloat(w)/108.0,y:-CGFloat(w)/108.0)
func c(_ r:CGFloat,_ g:CGFloat,_ b:CGFloat)->CGColor{CGColor(red:r,green:g,blue:b,alpha:1)}
func gradient(_ path:CGPath,_ a:CGColor,_ b:CGColor,_ from:CGPoint,_ to:CGPoint){ctx.saveGState();ctx.addPath(path);ctx.clip();let gradient=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[a,b] as CFArray,locations:[0,1])!;ctx.drawLinearGradient(gradient,start:from,end:to,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation]);ctx.restoreGState()}
let bg=CGPath(roundedRect:CGRect(x:6,y:6,width:96,height:96),cornerWidth:22,cornerHeight:22,transform:nil);gradient(bg,c(0.06,0.12,0.23),c(0.015,0.025,0.075),CGPoint(x:5,y:6),CGPoint(x:100,y:102))
func path(_ f:(CGMutablePath)->Void)->CGPath{let p=CGMutablePath();f(p);p.closeSubpath();return p}
let moon=path{p in p.move(to:CGPoint(x:62,y:26));p.addCurve(to:CGPoint(x:25,y:56),control1:CGPoint(x:42,y:20),control2:CGPoint(x:23,y:35));p.addCurve(to:CGPoint(x:58,y:55),control1:CGPoint(x:36,y:48),control2:CGPoint(x:47,y:50));p.addCurve(to:CGPoint(x:82,y:49),control1:CGPoint(x:65,y:58),control2:CGPoint(x:75,y:56));p.addCurve(to:CGPoint(x:62,y:26),control1:CGPoint(x:67,y:55),control2:CGPoint(x:53,y:45))}
gradient(moon,c(1,1,1),c(0.70,0.98,0.94),CGPoint(x:39,y:24),CGPoint(x:53,y:57))
let wave=path{p in p.move(to:CGPoint(x:25.5,y:60));p.addCurve(to:CGPoint(x:82.5,y:53),control1:CGPoint(x:45,y:44),control2:CGPoint(x:60,y:72));p.addCurve(to:CGPoint(x:54,y:82),control1:CGPoint(x:82,y:68),control2:CGPoint(x:70,y:82));p.addCurve(to:CGPoint(x:25.5,y:60),control1:CGPoint(x:40,y:82),control2:CGPoint(x:29,y:73))}
gradient(wave,c(0.51,0.97,0.87),c(0.10,0.39,0.75),CGPoint(x:34,y:54),CGPoint(x:65,y:87))
let small=path{p in p.move(to:CGPoint(x:30,y:69));p.addCurve(to:CGPoint(x:79,y:65),control1:CGPoint(x:45,y:75),control2:CGPoint(x:65,y:60));p.addCurve(to:CGPoint(x:54,y:82),control1:CGPoint(x:74,y:75),control2:CGPoint(x:65,y:82));p.addCurve(to:CGPoint(x:30,y:69),control1:CGPoint(x:43,y:82),control2:CGPoint(x:35,y:76))};gradient(small,c(0.71,1,0.95),c(0.26,0.55,0.87),CGPoint(x:73,y:66),CGPoint(x:45,y:81))
let star=path{p in p.move(to:CGPoint(x:73,y:28));p.addQuadCurve(to:CGPoint(x:81,y:36),control:CGPoint(x:73,y:36));p.addQuadCurve(to:CGPoint(x:73,y:44),control:CGPoint(x:73,y:36));p.addQuadCurve(to:CGPoint(x:65,y:36),control:CGPoint(x:73,y:36));p.addQuadCurve(to:CGPoint(x:73,y:28),control:CGPoint(x:73,y:36))};ctx.addPath(star);ctx.setFillColor(c(0.95,1,0.98));ctx.fillPath()
let image=ctx.makeImage()!;let png=NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!;try png.write(to:URL(fileURLWithPath:out))
