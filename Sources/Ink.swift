import AppKit

// All illustration coordinates are in points with the origin at the top left.
let rgbSpace = CGColorSpace(name: CGColorSpace.sRGB)!
let no = -1
func tone(_ n: Int, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: rgbSpace, components: [Double(n >> 16 & 255)/255, Double(n >> 8 & 255)/255, Double(n & 255)/255, a])!
}
func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x:x, y:y) }
func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x:x,y:y,width:w,height:h) }
func path(_ x:Double,_ y:Double) -> CGMutablePath {
    let p = CGMutablePath()
    p.move(to:pt(x,y))
    return p
}
extension CGMutablePath {
    @discardableResult func l(_ x:Double,_ y:Double) -> CGMutablePath { addLine(to:pt(x,y));return self }
    @discardableResult func q(_ a:Double,_ b:Double,_ x:Double,_ y:Double) -> CGMutablePath { addQuadCurve(to:pt(x,y),control:pt(a,b));return self }
    @discardableResult func c(_ a:Double,_ b:Double,_ d:Double,_ e:Double,_ x:Double,_ y:Double) -> CGMutablePath {
        addCurve(to:pt(x,y),control1:pt(a,b),control2:pt(d,e));return self
    }
    @discardableResult func z() -> CGMutablePath {closeSubpath();return self}
}
func rr(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double) -> CGPath {
    CGPath(roundedRect:box(x,y,w,h),cornerWidth:r,cornerHeight:r,transform:nil)
}
func oval(_ x:Double,_ y:Double,_ rx:Double,_ ry:Double) -> CGPath {
    CGPath(ellipseIn:box(x-rx,y-ry,2*rx,2*ry), transform:nil)
}
func bound(_ x:Double,_ lo:Double=0,_ hi:Double=1) -> Double { min(hi,max(lo,x)) }
func wave(_ t:Double) -> Double { 0.5 + 0.5*sin(t) }
struct Ink {
    let g: CGContext
    init(_ c:CGContext){g=c;g.setLineCap(.round);g.setLineJoin(.round)}
    func draw(_ p:CGPath,_ fill:Int,_ edge:Int=no,_ width:Double=2,_ opacity:Double=1) {
        if fill != no { g.setFillColor(tone(fill,opacity)) }
        if edge != no {g.setLineWidth(width);g.setStrokeColor(tone(edge,opacity))}
        g.addPath(p)
        g.drawPath(using: fill == no ? .stroke : edge == no ? .fill : .fillStroke)
    }
    func line(_ p:CGPath,_ stroke:Int,_ width:Double,_ opacity:Double=1){ draw(p,no,stroke,width,opacity) }
    func dot(_ x:Double,_ y:Double,_ rx:Double,_ ry:Double,_ color:Int,_ stroke:Int=no,_ width:Double=2,_ opacity:Double=1){
        draw(oval(x,y,rx,ry),color,stroke,width,opacity)
    }
    func card(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double,_ fill:Int,_ stroke:Int=no,_ width:Double=2,_ opacity:Double=1){
        draw(rr(x,y,w,h,r),fill,stroke,width,opacity)
    }
    func clip(_ p:CGPath,_ body:()->Void){g.saveGState();g.addPath(p);g.clip();body();g.restoreGState()}
    func at(_ x:Double,_ y:Double,_ angle:Double=0,_ sx:Double=1,_ sy:Double=1,_ body:()->Void){
        g.saveGState();g.translateBy(x:x,y:y);g.rotate(by:angle);g.scaleBy(x:sx,y:sy);body();g.restoreGState()
    }
    func fade(_ alpha:Double,_ body:()->Void){g.saveGState();g.setAlpha(bound(alpha));body();g.restoreGState()}
    func gradient(_ p:CGPath,_ top:Int,_ bottom:Int,_ edge:Int=no,_ w:Double=2,_ a:Double=1){
        let r=p.boundingBoxOfPath
        clip(p){
            let grad=CGGradient(colorsSpace:rgbSpace,colors:[tone(top,a),tone(bottom,a)] as CFArray,locations:nil)!
            g.drawLinearGradient(grad,start:pt(r.midX,r.minY),end:pt(r.midX,r.maxY),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        }
        if edge != no {line(p,edge,w)}
    }
    func glint(_ x:Double,_ y:Double,_ size:Double,_ color:Int=0xffffff,_ edge:Int=no){
        at(x,y,0,size/10,size/10){
            draw(path(0,-11).q(1,-1,9,0).q(1,1,0,11).q(-1,1,-9,0).q(-1,-1,0,-11).z(),color,edge,1.5)
        }
    }
    func star(_ x:Double,_ y:Double,_ r:Double,_ fill:Int,_ edge:Int=no){
        let p = path(x,y-r)
        for j in 1...9 {
            let a=Double(j)*Double.pi/5,d=j%2==0 ? r:r*0.56
            p.l(x+sin(a)*d,y-cos(a)*d)
        }
        draw(p.z(),fill,edge,1.7)
    }
    func image(_ img:CGImage,_ r:CGRect){
        at(r.minX,r.maxY,0,1,-1){g.draw(img,in:CGRect(origin:.zero,size:r.size))}
    }
}
func bitmap(_ w:Double,_ h:Double,_ factor:Double=2,_ body:(Ink)->Void) -> CGImage {
    let width=Int(ceil(w*factor)),height=Int(ceil(h*factor))
    let g=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,space:rgbSpace,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    g.translateBy(x:0,y:Double(height));g.scaleBy(x:factor,y:-factor)
    body(Ink(g))
    return g.makeImage()!
}
func writePNG(_ img:CGImage,_ url:URL) throws {
    try NSBitmapImageRep(cgImage:img).representation(using:.png,properties:[:])!.write(to:url)
}
