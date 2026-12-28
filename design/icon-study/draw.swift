import AppKit
let fm=FileManager.default
let paths=["M 195 218 Q195 192 221 192 H327 V832 H221 Q195 832 195 806 Z","M365 192 H510 A320 320 0 0 1 777 336 L665 401 A190 190 0 0 0 510 322 H365 Z","M796 369 A320 320 0 0 1 796 655 L684 590 A190 190 0 0 0 684 434 Z","M777 688 A320 320 0 0 1 510 832 H365 V702 H510 A190 190 0 0 0 665 623 Z"]
func svg(_ colors:[String])->String {
 var s="<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1024' viewBox='0 0 1024 1024'>"
 for (i,p) in paths.enumerated(){s+="<path id='part-\(i)' d='\(p)' fill='#\(colors[i])'/>"}
 return s+"</svg>"
}
let palettes=[["122942","00A992","0081BD","3157BD"],["F5FAFF","63EDCE","52C6F5","8599FF"],["184E4C","184E4C","184E4C","184E4C"]]
let titles=["Light","Dark","Tinted"]
func color(_ h:Int)->NSColor{NSColor(srgbRed:CGFloat(h>>16)/255,green:CGFloat(h>>8&255)/255,blue:CGFloat(h&255)/255,alpha:1)}
let board=NSImage(size:NSSize(width:1200,height:660))
board.lockFocus()
color(0xF0F1F4).setFill();NSRect(x:0,y:0,width:1200,height:660).fill()
func label(_ t:String,_ x:CGFloat,_ y:CGFloat,_ n:CGFloat,_ bold:Bool=false){
 (t as NSString).draw(at:NSPoint(x:x,y:y),withAttributes:[.font:NSFont.systemFont(ofSize:n,weight:bold ? .semibold:.regular),.foregroundColor:color(bold ? 0x18212D:0x525D6C)])
}
label("Diskard",68,561,42,true);label("App icon    /    Segmented D",853,572,21)
for i in 0..<3 {
 let x=CGFloat(240+i*360)
 let source=svg(palettes[i])
 try source.write(toFile:titles[i]+".svg",atomically:true,encoding:.utf8)
 let mark=NSImage(data:Data(source.utf8))!
 func icon(_ cx:CGFloat,_ y:CGFloat,_ d:CGFloat){
 let r=NSRect(x:cx-d/2,y:y,width:d,height:d)
 let path=NSBezierPath(roundedRect:r,xRadius:d*0.235,yRadius:d*0.235)
 NSGraphicsContext.saveGraphicsState()
 let sh=NSShadow();sh.shadowBlurRadius=d*0.045;sh.shadowOffset=NSSize(width:0,height:-d*0.025);sh.shadowColor=NSColor.black.withAlphaComponent(0.18);sh.set()
 color([0xFFFFFF,0x14233C,0xC6EAE3][i]).setFill();path.fill()
 NSGraphicsContext.restoreGraphicsState()
 mark.draw(in:r)
 }
 icon(x,242,264)
 let t=titles[i]
 label(t,x-CGFloat(t.count)*5.5,180,22,true)
 for (j,d) in [64,32,16].enumerated(){
 let c=x+CGFloat(j-1)*94
 icon(c,98-CGFloat(d)/2,CGFloat(d));label(String(d),c-9,33,15)
 }
}
board.unlockFocus()
try NSBitmapImageRep(data:board.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Diskard.png"))
