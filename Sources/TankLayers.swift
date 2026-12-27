import AppKit

// The desktop aquarium uploads the scenery once. Between meals the only
// per-frame changes are six small poses and their transforms.
final class TankLayers {
    let container=CALayer()
    private let back=CALayer()
    private var swimmers=[CALayer]()
    private var front=CALayer()
    private var light:Bool?
    private var water=CALayer()
    private var particles=[CALayer]()
    private static let air=bitmap(15,15){a in
        a.dot(7.5,7.5,6,6,0xe0ffff,no,0,0.2)
        a.dot(7.5,7.5,6,6,no,0xb6f8ff,1.5,0.8);a.dot(5.5,5.4,1.65,1.65,0xffffff)
    }
    private static let flake=bitmap(10,10){$0.dot(5,5,3,3,0xffd269,0x92472e,1.6)}
    private static let ring=bitmap(96,44){a in
        a.dot(48,22,45,20,no,0xffffff,2.1,0.94);a.dot(48,22,33,13,no,0xc8faff,1.2,0.87)
    }
    init(){
        container.bounds=box(0,0,310,184)
        back.frame=container.bounds;container.addSublayer(back)
        water.frame=box(0,0,310,184);container.addSublayer(water)
        for i in 0..<13 {
            let k=Double(i),x=[46.0,127,229,274][i%4],s=6+wave(k*8)*6
            let air=CALayer();air.contents=Self.air;air.bounds=box(0,0,s,s);air.position=pt(x,140);container.addSublayer(air)
            let path=CGMutablePath()
            path.move(to:pt(x,139))
            path.addCurve(to:pt(x+2,30),control1:pt(x+18,96),control2:pt(x-18,80))
            let rise=CAKeyframeAnimation(keyPath:"position");rise.path=path
            let vanish=CAKeyframeAnimation(keyPath:"opacity");vanish.values=[0,0.95,0.92,0];vanish.keyTimes=[0,0.1,0.91,1]
            let group=CAAnimationGroup();group.animations=[rise,vanish]
            group.duration=6.4+wave(k)*1.6;rise.duration=group.duration;vanish.duration=group.duration
            group.repeatCount = .infinity;group.timeOffset=k*2.74
            air.add(group,forKey:"rise")
        }
        for _ in 0..<6 {
            let layer=CALayer()
            layer.bounds=box(0,0,58,38);layer.anchorPoint=pt(32/58.0,0.5)
            container.insertSublayer(layer,above:water);swimmers.append(layer)
        }
        front.contents=bitmap(310,184){a in Reef.shine(a)}
        front.frame=container.bounds;container.addSublayer(front)
    }
    func draw(_ model:Garden,_ parent:CALayer,_ bounds:CGRect) {
        if container.superlayer !== parent {
            parent.contents=nil
            parent.addSublayer(container)
        }
        container.position=pt(bounds.midX,bounds.midY)
        let k=min(bounds.width/310,bounds.height/184)
        container.setAffineTransform(CGAffineTransform(scaleX:k,y:k))
        if light != model.night {
            light=model.night
            back.contents=model.scenery()
            water.contents=bitmap(310,184){a in
                let sea=path(16,27)
                for i in 0...10 {
                    let x=Double(i)*25+16
                    sea.q(x+13,i%2==1 ? 22:31,x+25,27)
                }
                a.line(sea,0xd8ffff,2.2,0.68)
            }
            let motion=CABasicAnimation(keyPath:"position.x")
            motion.fromValue=151;motion.toValue=159;motion.duration=1.8
            motion.repeatCount = .infinity;motion.autoreverses=true;water.add(motion,forKey:"waves")
        }
        let reef=model.tank
        for i in 0..<6 {
            let layer=swimmers[i]
            layer.isHidden=i>=model.book.fish
            if layer.isHidden {continue}
            let f=reef.fish[i],flip=f.turn>=0 ? 1.0 : -1.0
            layer.position=pt(f.x,f.y)
            layer.setAffineTransform(CGAffineTransform(rotationAngle:atan2(f.vy,abs(f.vx)+36)*flip).scaledBy(x:flip*(0.54+abs(f.turn)*0.46),y:1))
            layer.contents=Reef.pose(f,i)
        }
        var index=0
        func place(_ img:CGImage,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ opacity:Double=1){
            if index==particles.count {
                let p=CALayer();container.insertSublayer(p,below:front);particles.append(p)
            }
            let p=particles[index];index+=1
            p.frame=box(x-w/2,y-h/2,w,h);p.opacity=Float(bound(opacity));p.contents=img;p.isHidden=false
        }
        for f in reef.food {place(Self.flake,f.x,f.y,10,10)}
        for f in reef.bubbles {
            let age=model.time-f.born,y=f.y-age*68,s=14-4*age
            if y>32 {place(Self.air,bound(f.x+sin(age*6)*6,24,286),y,s,s)}
        }
        for f in reef.ripples {
            let u=(model.time-f.born)/0.84
            let x=bound(f.x,21,289),y=bound(f.y,29,151)
            let w=min(10+86*u,2*min(x-16,294-x)),h=min(6+37*u,2*min(y-21,161-y))
            place(Self.ring,x,y,w,h,1-u)
        }
        for i in index..<particles.count {particles[i].isHidden=true}
    }
}
