import Foundation

struct Plot: Codable {
    var points = 0
    var watered = 0.0
    var harvests = 0
    var full:Bool { points>=1200 }
    var stage:Int { full ? 3:points>=750 ? 2:points>=300 ? 1:0 }
    var description:String { ["幼苗","舒叶","含苞","成熟"][stage] }
    mutating func grow(_ amount:Int) { points=min(1200,points+max(0,amount)) }
    func wait(_ now:Double)->Int { Int(ceil(bound(watered+600-now,0,600))) }
    mutating func water(_ now:Double)->Bool {
        guard wait(now)==0, !full else{return false}
        watered=now;grow(150);return true
    }
    mutating func collect()->Bool {
        guard full else{return false}
        points=0;harvests+=1;watered=0
        return true
    }
}
struct Planter {
    var waterAt = -100.0, bloomAt = -100.0, sunnyAt = -100.0
    func render(_ a:Ink,_ t:Double,_ style:Int,_ plot:Plot) {
        let stem=0x30594c, ink=0x593f3c
        let age=t-waterAt, bloom=t-bloomAt
        let excited=age<2.4 || bloom<3
        let sway=sin(t*1.8)*0.03+(excited ? sin(10*t)*0.08:0)
        let scale=0.74+Double(plot.points)/1200*0.26
        let day=style==0, berry=style==2
        let petal=day ? 0xff9396:0xffc138
        let bright=day ? 0xffdfce:0xfff59d
        let edge=day ? 0xa34859:0x98532f
        func leaf(_ x:Double,_ y:Double,_ length:Double,_ angle:Double,_ side:Double,_ light:Bool){
            a.at(x,y,angle*side,side*length/60,length/60){
                let blade=path(0,0).c(-2,-28,25,-49,60,-44).c(55,-10,35,10,0,0).z()
                a.gradient(blade,light ? 0xb7ed82:0x72d69d,light ? 0x62c873:0x319978,stem,3.6)
                a.draw(path(0,-1).q(15,-23,52,-39).q(18,-9,0,-1),0xdef6a3)
                a.line(path(2,-2).q(23,-23,45,-33),stem,2.5)
                a.line(path(22,-20).l(23,-31),stem,1.9)
                a.line(path(29,-24).l(41,-24),stem,2)
                a.dot(34,-32,3.7,2.5,0xffffff,no,0,0.56)
            }
        }
        func flower(_ x:Double,_ y:Double,_ s:Double,_ opened:Bool){
            a.at(x,y,-0.13+sway,s,s){
                if !opened {
                    a.gradient(path(0,9).c(-27,-5,-8,-22,-2,-22).q(24,-14,0,9),bright,petal,edge,2.6)
                    a.draw(path(-15,-6).q(-5,-6,0,0).q(9,-8,16,-6).q(12,9,0,10).q(-13,9,-15,-6),0x66c781,stem,2.6)
                    return
                }
                if berry {
                    a.gradient(path(0,-17).c(26,-24,28,-2,9,19).q(0,30,-9,19).c(-28,-2,-28,-24,0,-17),0xff9778,0xf44058,0x86363a,3)
                    for i in 0...2 {
                        for j in -1...1 {a.dot(Double(j)*(11-Double(i)*3),Double(i)*8-4,1.25,2.4,0xffedac)}
                    }
                    a.draw(path(-21,-14).q(-17,-22,-6,-21).l(-1,-30).l(6,-22).q(15,-24,21,-15).q(9,-18,4,-13).l(0,-9).l(-6,-15).z(),0x6ec761,stem,2.4)
                } else {
                    let n=day ? 8:11
                    for i in 0..<n {
                        a.at(0,0,Double(i)*2*Double.pi/Double(n)){
                            let p=path(0,0).c(-21,-13,-12,-31,0,-30).c(11,-31,19,-14,0,0)
                            a.gradient(p,bright,petal,edge,2.15)
                            a.line(path(0,-12).l(1,-18),petal,2.3)
                        }
                    }
                    a.gradient(oval(0,0,14.5,14.5),day ? 0xffe765:0xaf6a38,day ? 0xffaf38:0x814126,ink,2.6)
                    for k in 0...7 {
                        let ang=Double(k)*Double.pi/4
                        a.dot(9*cos(ang),9*sin(ang),1.25,1.25,day ? 0xe28232:0xffbf63)
                    }
                    a.dot(-4,-5,2.5,1.8,0xfff3ba)
                }
            }
        }
        a.dot(84,181,62,9,0x332235,no,0,0.17)
        a.dot(84,124,49,12,0xffe9bf,ink,3.5)
        a.dot(84,124,42,8,0x895435,ink,2)
        a.at(84,126,sway,scale,scale){
            let y = -62-Double(plot.points)*0.021
            let stalk=path(0,0).q(-12,y*0.47,4,y)
            a.line(stalk,stem,10);a.line(stalk,0x92d66e,4)
            if plot.stage>=1 {
                leaf(-4,-42,51,0.07+sway,-1,false)
                leaf(-2,-36,58,0.13-sway,1,true)
            } else {
                leaf(1,-47,46,-0.02+sway,-1,true)
                leaf(1,-47,46,-0.18-sway,1,false)
            }
            if plot.stage>=2 {
                let p=path(-3,-21).q(-36,-27,-43,-58)
                a.line(p,stem,6);a.line(p,0x7dda8e,2)
                flower(-44,-65,0.56,plot.full)
            }
            leaf(-3,-13,62,0.33-sway,-1,true)
            leaf(0,-6,62,0.35+sway,1,false)
            if plot.stage>=1 {leaf(-3,-13,38,-0.35+sway,1,true)}
            if plot.stage>=2 {flower(4,y,1,plot.full)}
            else {leaf(3,y,25,-0.35,1,true)}
            if plot.stage>=1 && plot.stage<3 {leaf(1,y+10,26,-0.68,-1,false)}
        }
        // Glazed, smiling pot.
        let body=path(39,132).q(41,174,58,180).q(84,188,110,180).q(129,174,129,132).z()
        a.gradient(body,0xffedbf,0xffb380,ink,3.4)
        a.clip(body){a.draw(path(39,136).q(66,152,135,138).l(135,125).l(38,125).z(),0xe99b71)}
        a.gradient(path(35,123).q(83,138,133,123).l(132,132).q(132,137,123,138).q(85,146,44,138).q(36,137,35,131).z(),0xfff4db,0xffd99c,ink,3.5)
        a.line(path(44,131).l(55,133),0xffffff,3.7)
        a.line(path(50,147).q(52,158,56,161),0xfffae3,4)
        for i in [-1.0,1.0] {
            let x=84+i*16
            if excited || t.truncatingRemainder(dividingBy:5)<0.2 {
                a.line(path(x-4,157).q(x,150,x+4,157),ink,2.8)
            } else { a.dot(x,155,3.4,4.5,ink);a.dot(x-1,153.5,1.1,1.2,0xffffff) }
            a.dot(x+i*6,162,6,3.2,0xff8880)
        }
        a.line(path(78,159).q(84,167,90,159),ink,2.9)
        if age<2.2 {
            for i in 0..<9 {
                let u=bound((age-Double(i)*0.145)/0.85)
                if u>0 && u<1 {
                    let x=22+Double((i*43)%121)
                    a.at(x,14+u*100,0.14){
                        a.draw(path(0,-10).c(16,11,-16,11,0,-10),0x7bebff,0x236d9a,1.7)
                        a.dot(-1.6,1.5,1.55,1.75,0xffffff)
                    }
                }
            }
        } else if t-sunnyAt<1.3 || plot.full || bloom<3 {
            for i in 0..<3 {
                let s=3+6*wave(t*3+Double(i)*2)
                a.glint([28,140,136][i],[45,28,107][i],s,0xffea64,0xb96c38)
            }
        }
    }
}
