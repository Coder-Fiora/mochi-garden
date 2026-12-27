import AppKit
import ImageIO
import UniformTypeIdentifiers
// Run ./artwork.sh from the Garden directory.
let icon=bitmap(256,256,4){a in
    let badge=rr(21,21,214,214,52)
    a.g.setShadow(offset:CGSize(width:0,height:-4),blur:6,color:tone(0x163627,0.21))
    a.draw(badge,0x249a78)
    a.g.setShadow(offset:.zero,blur:0,color:nil)
    a.gradient(badge,0x9cf0be,0x349c82,0x31806b,1.1)
    a.clip(badge){
        a.dot(129,154,96,97,0xfff6cf,no,1,0.37)
        a.at(129,53,0,1.27,1.27){
            a.draw(path(0,6).q(-24,8,-24,-10).q(-4,-13,0,6),0xbcf455,0x2d5941,2)
            a.draw(path(0,6).q(0,-15,23,-15).q(24,5,0,6),0x83dc59,0x2d5941,2)
            a.line(path(0,6).l(0,17),0x2d5941,3)
        }
        a.at(1,32,0,1.17,1.17){Typist().render(a,2.4,0)}
        a.glint(47,72,8,0xfff8bf);a.glint(211,84,6,0xfff8bf)
    }
    a.line(rr(23,23,210,210,50),0xffffff,2,0.44)
}
try writePNG(icon,URL(fileURLWithPath:"Icon.png"))
if !CommandLine.arguments.contains("--demo") {exit(0)}
let url=URL(fileURLWithPath:"Mochi-Garden.gif")
let n=96
let gif=CGImageDestinationCreateWithURL(url as CFURL,UTType.gif.identifier as CFString,n,nil)!
CGImageDestinationSetProperties(gif,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
var cat=Typist(),planter=Planter(),reef=Reef()
let back=bitmap(310,184){Reef.scenery($0,false)}
for i in 0..<n {
    autoreleasepool {
        let t=Double(i)*0.08
        if i<24 && i%2==0 {cat.strike(1,t)}
        if i==24 {cat.play(.erase,t)}
        if i==38 {cat.play(.copy,t)}
        if i==61 {cat.play(.coffee,t)}
        if i==4 {planter.waterAt=t}
        if i==8 || i==66 {reef.feed(t)}
        for j in 0..<2 {reef.update(t+0.04*Double(j),0.04,nil,false,5)}
        let img=bitmap(780,230,1){a in
            a.card(0,0,780,230,0,0xf8f7ed)
            a.card(11,10,228,210,24,0xffebcf)
            a.card(249,10,186,210,24,0xe2f3d9)
            a.card(445,10,324,210,24,0xdff2fc)
            a.at(15,27){cat.render(a,t,0)}
            a.at(258,19){
                let points=Int(1200*bound((t-0.2)/3.4))
                planter.render(a,t,0,Plot(points:points))
            }
            a.at(452,25){reef.render(a,t,false,5,back)}
        }
        CGImageDestinationAddImage(gif,img,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.08]] as CFDictionary)
    }
}
precondition(CGImageDestinationFinalize(gif))
