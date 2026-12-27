import Foundation
import CoreGraphics

struct Swimmer {
    var x:Double, y:Double, vx:Double, vy:Double=0, turn:Double, phase:Double=0
}
struct Drop {var x:Double,y:Double,born:Double}
struct Reef {
    var fish=[Swimmer(x:78,y:68,vx:25,turn:1),Swimmer(x:218,y:90,vx:-30,turn:-1),
              Swimmer(x:145,y:118,vx:22,turn:1),Swimmer(x:181,y:52,vx:-22,turn:-1),
              Swimmer(x:243,y:121,vx:-18,turn:-1),Swimmer(x:96,y:103,vx:18,turn:1)]
    var food=[Drop](),ripples=[Drop](),bubbles=[Drop]()
    var nextFood = 0.0, lastDrag = -1.0
    var eaten=0
    mutating func ripple(_ p:CGPoint,_ t:Double) {
        guard box(14,21,282,145).contains(p) else{return}
        if ripples.count>=8 {ripples.removeFirst()}
        ripples.append(Drop(x:p.x,y:p.y,born:t))
    }
    mutating func feed(_ t:Double,_ center:Double=154) {
        guard t>=nextFood else{return}
        nextFood=t+1.1
        for offset in [-46.0,19,-14,40,0,65] where food.count<18 {
            let x=bound(center+offset,31,277)
            food.append(Drop(x:x,y:26,born:t))
            ripple(pt(x,26),t)
        }
    }
    mutating func update(_ t:Double,_ delta:Double,_ mouse:CGPoint?,_ drag:Bool,_ count:Int) {
        let dt=bound(delta,0,0.16)
        let visitor = mouse.flatMap{box(9,14,292,155).contains($0) ? $0:nil}
        if drag, let m=visitor, t-lastDrag>0.066 {
            if bubbles.count>=28 {bubbles.removeFirst()}
            bubbles.append(Drop(x:m.x,y:m.y,born:t));lastDrag=t
        }
        ripples.removeAll{t-$0.born>0.84}
        bubbles.removeAll{t-$0.born>1.6}
        for i in food.indices { food[i].y+=dt*(13+6*wave(food[i].x));food[i].x+=dt*3*sin(t*3+food[i].x) }
        food.removeAll{$0.y>153 || t-$0.born>10}
        let old=fish
        for i in 0..<count {
            var f=old[i]
            let id=Double(i)
            let cruising=23+6*cos(id*3+t*0.56)
            var dx=cruising*(f.vx<0 ? -1:1),dy=sin(t*1.55+id*2.7)*12 + (62+id.truncatingRemainder(dividingBy:3)*26-f.y)*0.38
            if let nearest=food.indices.min(by:{ hypot(food[$0].x-f.x,food[$0].y-f.y) < hypot(food[$1].x-f.x,food[$1].y-f.y) }) {
                let p=food[nearest],dist=hypot(p.x-f.x,p.y-f.y)
                if dist<17 {food.remove(at:nearest);eaten+=1;ripple(pt(p.x,p.y),t)}
                else {dx=(p.x-f.x)/dist*78;dy=(p.y-f.y)/dist*56}
            }
            for j in 0..<count where j != i {
                let u=f.x-old[j].x,v=f.y-old[j].y
                let repulse=bound(1-hypot(u/55,v/31))
                dx+=u*repulse*1.9;dy+=v*repulse*4.5
            }
            if let m=visitor {
                let u=f.x-m.x,v=f.y-m.y
                let repulse=bound(1-hypot(u,v)/94)
                dx+=u*repulse*5.6;dy+=v*repulse*4
            }
            if f.x<48 {dx=max(20,dx)} else if f.x>262 {dx=min(-20,dx)}
            if f.y<45 {dy=max(11,dy)} else if f.y>134 {dy=min(-11,dy)}
            let ease=1-exp(-dt*5.8)
            f.vx+=(bound(dx,-116,116)-f.vx)*ease;f.vy+=(bound(dy,-58,58)-f.vy)*ease
            f.x=bound(f.x+f.vx*dt,37,273);f.y=bound(f.y+f.vy*dt,38,141)
            f.turn+=bound((f.vx<0 ? -1:1)-f.turn,-dt*9,dt*9)
            f.phase+=dt*(5+abs(f.vx)*0.096)
            fish[i]=f
        }
    }
    static func scenery(_ a:Ink,_ night:Bool){
        let glass=night ? 0x223759:0x265b67
        a.dot(155,171,144,9,0x162d46,no,0,0.18)
        let tank=rr(10,10,290,161,26)
        a.gradient(tank,night ? 0x79b4d9:0xf4fdff,night ? 0x5489bf:0x9ce2e7,glass,3.8,0.82)
        a.clip(tank){
            a.gradient(rr(10,26,290,146,3),night ? 0x4075a8:0x83f1ef,night ? 0x222b6c:0x238cbc,no,0,0.92)
            for (x,w) in [(52.0,35.0),(95,12),(194,59),(268,12)]{
                a.draw(path(x,27).l(x+w,27).l(x+w-94,170).l(x-125,170).z(),0xe9fffb,no,0,night ? 0.054:0.12)
            }
            let deep=night ? 0x233c70:0x2689a9
            for i in 0..<12 {
                let x=Double(i)*27+11
                a.dot(x,145,30,18+wave(x)*24,deep,no,0,0.36)
            }
            func seaweed(_ x:Double,_ y:Double,_ size:Double,_ palette:Int) {
                let colors=[(0x99ed95,0x249876,0x1c6d65),(0x7bf6d4,0x1ba49c,0x145f76),(0xffb592,0xe86b83,0x894664)]
                let (light,shade,edge)=colors[palette]
                a.at(x,y,0,size,size){
                    for i in -2...2 {
                        let h=63-Double(abs(i))*11+sin(Double(i)*2)*6
                        a.at(0,0,Double(i)*0.34){
                            let leaf=path(0,0).c(-21,-36,6,-37,0,-h).c(24,-37,0,-21,5,0)
                            a.gradient(leaf,light,shade,edge,2.2)
                            a.line(path(1,0).q(-4,-25,5,-h*0.67),edge,1.4,0.63)
                        }
                    }
                }
            }
            seaweed(32,150,1.38,1);seaweed(67,156,0.71,0)
            seaweed(191,156,0.52,1);seaweed(279,148,1.14,0);seaweed(248,153,0.82,2)
            seaweed(24,153,0.62,2)
            let floor=path(7,143).c(60,132,115,163,192,147).q(257,134,304,146).l(304,185).l(4,185).z()
            a.gradient(floor,0xffefae,0xd29a77,0x816565,2.3)
            for i in 0..<43 {
                let x=Double((i*59)%288)+12,y=156+sin(x)*5
                let c=[0xca9970,0xfff2bd,0xf3bd76,0xac8171][i%4]
                a.dot(x,y,2.6+sin(x*2),1.5,c)
            }
            for (x,y,w,c) in [(38.0,149.0,14.0,0x607f9e),(56,150,9,0x91a2aa),(240,147,14,0xa2a5c0),(279,149,18,0x657a9e),(259,151,10,0x96abc4)] {
                a.gradient(oval(x,y,w,w*0.63),0xe2ddd5,c,0x445371,2)
            }
            a.at(99,148,0.45){
                a.star(0,0,13,0xff896b,0xa44c4c);a.dot(0,0,2.6,2.3,0xffd596)
            }
            if night {
                a.draw(tank,0x102369,no,0,0.29)
                for i in 0..<8 {a.glint(29+Double(i)*35,43+wave(Double(i)*31)*71,2.8,0xa2e5ff)}
                a.draw(path(256,39).c(233,39,235,68,256,66).q(266,64,268,57).c(254,63,245,49,256,39),0xffedb0)
            }
        }
        a.line(tank,glass,3.5)
    }
    // The tail sweeps through nine poses. Cache only the local silhouettes,
    // while heading, pitch, school separation and position change continuously.
    private static let poses:[[CGImage]]=(0..<6).map { i in
        (-4...4).map { index in
            bitmap(58,38,2){ ink in
                let pose=Swimmer(x:32,y:19,vx:1,turn:1,phase:asin(Double(index)/4))
                paintFish(ink,pose,i)
            }
        }
    }
    static func pose(_ f:Swimmer,_ i:Int)->CGImage {poses[i][Int((sin(f.phase)*4).rounded())+4]}
    static func swimmer(_ a:Ink,_ f:Swimmer,_ i:Int) {
        let flip=f.turn>=0 ? 1.0 : -1.0
        let pose=Int((sin(f.phase)*4).rounded())+4
        a.at(f.x,f.y,atan2(f.vy,abs(f.vx)+36)*flip,flip*(0.54+abs(f.turn)*0.46),1){
            a.image(poses[i][pose],box(-32,-19,58,38))
        }
    }
    private static func paintFish(_ a:Ink,_ f:Swimmer,_ i:Int) {
        let size=[1.05,0.94,0.78,0.63,0.67,0.62][i],flip=f.turn>=0 ? 1.0 : -1.0
        let colors=[(0xffc648,0xff7047,0x753839),(0x73ecff,0x4376ec,0x213f72),(0xffa3c5,0xfa6386,0x813453),(0xffef83,0xffad32,0x93432a),(0xbd9cff,0x7760c9,0x452a78),(0x74fbce,0x07b692,0x13596e)]
        let (top,base,edge)=colors[i]
        let beat=sin(f.phase),width=0.54+abs(f.turn)*0.46
        a.at(f.x,f.y,atan2(f.vy,abs(f.vx)+36)*flip,flip*size*width,size){
            a.at(-13,0,beat*0.45,0.88+0.12*beat,1){
                a.gradient(path(1,0).c(-3,-8,-19,-17,-14,-5).q(-11,0,-14,6).c(-18,17,-5,9,1,2).z(),top,base,edge,2.3)
                a.line(path(-5,0).l(-10,-3),edge,1.2)
            }
            a.draw(path(-9,-7).q(-17,-22,7,-11).l(6,-7).z(),base,edge,2)
            let body=path(-16,0).c(-5,-21,16,-13,20,-1).c(18,10,-3,20,-16,0).z()
            a.gradient(body,top,base,edge,2.4)
            a.clip(body){
                if i%3==0 {
                    for x in [-9.0,4.0] {
                        a.draw(path(x,-14).q(x-8,-1,x,14).l(x+5,14).q(x-4,0,x+5,-14).z(),0xfffae9,edge,1.45)
                    }
                } else {
                    a.draw(path(-16,0).q(0,11,21,1).l(18,18).l(-15,19).z(),0xfff4cc)
                    if i%3==1 {a.line(path(-13,0).q(-5,-9,5,-6),edge,3)}
                    else {for x in [-7.0,-1,4]{a.dot(x,-5,1.3,1.5,0xfffdd2)}}
                }
            }
            a.at(0,3,beat*0.33){
                a.draw(path(1,0).q(-12,-4,-8,5).q(-3,9,1,0),top,edge,1.6)
            }
            a.dot(11,-2,3.25,3.7,0x292342);a.dot(11.8,-3.3,1.25,1.4,0xffffff)
            a.dot(10,3.5,3,1.6,0xff8b81)
        }
    }
    func render(_ a:Ink,_ t:Double,_ night:Bool,_ count:Int,_ cache:CGImage?=nil) {
        if let image=cache {a.image(image,box(0,0,310,184))} else {Self.scenery(a,night)}
        a.clip(rr(12,15,286,151,23)){
            let surface=path(9,30)
            for i in 0...12 {
                let x=Double(i)*25+10
                surface.q(x+12,23+5*sin(t*3+x*0.09),x+25,26+2*cos(t*3+x*0.08))
            }
            a.draw(surface.l(310,32).l(9,32).z(),night ? 0x4e8abc:0x8becf1)
            a.line(surface,0xd8ffff,1.3,0.5)
            func air(_ x:Double,_ y:Double,_ r:Double){
                if y>31 {
                    a.dot(x,y,r,r,0xdcffff,no,0,0.16)
                    a.dot(x,y,r,r,no,0xb6f8ff,1.2,0.8);a.dot(x-r*0.3,y-r*0.38,r*0.25,r*0.25,0xffffff)
                }
            }
            for i in 0..<13 {
                let k=Double(i)
                let u=(k*0.41+0.14*t).truncatingRemainder(dividingBy:1)
                air([46.0,127,229,274][i%4]+sin(k+t*3)*5,140-115*u,(2.5+wave(k*8)*3)*(0.6+0.4*u))
            }
            for f in food {a.dot(f.x,f.y,3,3,0xffd269,0x92472e,1.6)}
            for i in (0..<count).reversed(){Self.swimmer(a,fish[i],i)}
            for d in bubbles {let u=t-d.born;air(d.x+sin(u*6)*6,d.y-u*68,6-2*u)}
            for d in ripples {
                let u=(t-d.born)/0.84
                a.dot(d.x,d.y,4+u*42,3+u*17,no,0xffffff,2.3,bound(1-u))
                a.dot(d.x,d.y,3+u*31,1+u*12,no,0xa2f7ff,1.4,bound(1-u))
            }
        }
        Self.shine(a)
    }
    static func shine(_ a:Ink){
        a.line(path(20,59).l(20,38).q(21,20,39,20).l(68,20),0xffffff,4.8,0.79)
        a.line(path(21,71).l(21,76),0xffffff,4,0.63)
        a.line(path(290,115).l(290,141).q(290,160,266,162),0xffffff,3.4,0.64)
        a.line(path(51,164).l(237,164),0xffffff,1.7,0.38)
    }
}
