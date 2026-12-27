import Foundation

enum Trick: Int, CaseIterable {
    case normal, enter, erase, copy, coffee
    var title:String { ["敲键盘","拍回车","擦擦汗","偷看小鱼","喝咖啡"][rawValue] }
}
struct Typist {
    var left = -100.0, right = -100.0, last = -100.0, special = -100.0
    var speed = 0.0, first = 0.0
    var nextLeft = true
    var trick = Trick.normal
    var nextCoffee = 3600.0
    mutating func strike(_ count:Int,_ t:Double) {
        guard count>0 else{return}
        let dt=t-last
        speed = min(14,speed*exp(-max(0,dt)*1.8)+Double(count)*1.8)
        for _ in 0..<min(2,count) {
            if nextLeft {left=t} else {right=t}
            nextLeft.toggle()
        }
        if count>2 && count%2==1 {nextLeft.toggle()}
        last=t
        if t >= nextCoffee {play(.coffee,t);nextCoffee=t+3600}
    }
    mutating func play(_ kind:Trick,_ t:Double) {trick=kind;special=t;last=t}
    func sleeping(_ t:Double)->Bool {t-max(first,last)>32}
    func busy(_ t:Double)->Bool {t-last<0.72 || t-special<2.6}
    func render(_ a:Ink,_ t:Double,_ style:Int) {
        let base=[0xffb460,0x697398,0xfff8e9,0xffe1ad][style]
        let shade=[0xe78039,0x465071,0xe4ceba,0xeb9962][style]
        let ear=[0xf39753,0x545e82,0xf5ddce,0xdb834c][style]
        let line=0x503738, white=0xfff9ec, mint=0x83d6bc
        let age=t-special, sleep=sleeping(t), rapid=speed*exp(-max(0,t-last)*2.5)
        let slam=trick == .enter && age<0.56
        let wipe=trick == .erase && age<1.18
        let sip=trick == .coffee && age<2.4
        let peep=trick == .copy && age<1.65
        let hit=slam ? pow(sin(.pi*bound(age/0.38)),2):0
        func tap(_ elapsed:Double)->Double {elapsed>0.23 ? 0:max(0,1-elapsed/0.23)}
        let l=tap(t-left),r=tap(t-right)
        let bob=sin(t*2.9)*1.5 + 3*(l+r) + hit*6
        let lift=sip ? min(bound(age*5),bound((2.4-age)*4)):0
        let brush=wipe ? min(bound(age*5),bound((1.18-age)*5)):0
        let headY=sleep ? 89+2*sin(t*2.25):71+bob
        a.dot(110,164,98,10,0x241730,no,0,0.17)
        // Tail and body sit behind the keyboard.
        let tip=sin(t*3)*12
        let tail=path(154,141).c(210,144,207,105+tip,192,100+tip)
        a.line(tail,line,23);a.line(tail,base,16)
        a.line(path(198,129+tip*0.5).q(203,109+tip,192,100+tip),white,15.5)
        a.gradient(oval(109,123,61,37),base,shade,line,3.6)
        a.dot(108,129,41,32,white)
        a.at(108,headY,(sleep ? -0.08:peep ? -0.15:(r-l)*0.035 + sin(t*1.8)*0.018)){
            let head=path(-63,-6).c(-64,-22,-64,-49,-54,-53).q(-47,-57,-25,-36)
                .q(-3,-42,23,-37).q(46,-56,54,-52).q(64,-49,62,-6)
                .c(83,28,52,48,2,48).c(-43,48,-82,34,-63,-6).z()
            a.gradient(head,base,ear,line,3.8)
            a.clip(head){
                if style==3 {a.draw(oval(40,-27,40,44),0x666278)}
                for side in [-1.0,1.0] {
                    a.at(0,0,0,side,1){
                        a.draw(path(36,-30).q(53,-51,54,-37).l(56,-15).q(47,-26,36,-30),0xff9b9d,line,2.2)
                        a.draw(path(70,-4).q(33,0,69,8).z(),shade)
                        a.draw(path(71,11).q(44,12,67,20).z(),shade)
                    }
                }
                if style != 3 {
                    for j in -1...1 {
                        let x=Double(j)*14
                        a.at(x,-39,-Double(j)*0.2){a.draw(path(-5,0).q(0,j==0 ? 44:34,5,0).l(5,-7).l(-5,-7).z(),shade)}
                    }
                }
                a.draw(path(-63,49).q(-63,15,-31,20).c(-11,23,-11,8,0,8).c(13,8,14,25,34,20).q(62,16,64,51).z(),white)
            }
            a.line(head,line,3.6)
            let blink=sleep || t.truncatingRemainder(dividingBy:4.1)<0.16 || sip || hit>0.55
            for side in [-1.0,1.0] {
                a.at(0,0,0,side,1){
                    a.dot(39,18,10,5.5,0xff8c8f,no,0,0.78)
                    if blink {
                        a.line(path(15,7).q(24,sleep ? 17:-2,33,7),line,3.8)
                    } else {
                        let x=24+(peep ? 6*side:0)
                        a.dot(x,6,7,9.6,line);a.dot(x-1.5*side,2,2.8,3,0xffffff)
                        a.dot(x+2,11,1.45,1.25,0xf8c288)
                        if rapid>5 {a.line(path(16,-8).l(27,-13),line,2.6)}
                    }
                    a.line(path(51,16).l(76,11),line,2.4);a.line(path(53,23).l(73,27),line,2.25)
                }
            }
            if rapid>6 || slam {a.dot(0,23,6,7,0xff8783,line,2.3)}
            a.line(path(-10,17).q(-6,24,0,16).q(6,24,10,17),line,2.7)
            a.draw(path(-4,12).q(0,10,4,12).q(0,20,-4,12),line,line,1.6)
            // Padded headphones with a brass star.
            for s in [-1.0,1.0] {
                a.at(0,0,0,s,1){
                    a.card(58,-15,17,40,8,0x3a665f,line,3)
                    a.card(64,-11,12,32,6,mint,line,2.4)
                    a.card(67,-6,3,12,1.5,0xe0ffed)
                }
            }
            a.star(-45,-22,10,0xffde62,line)
            if wipe || rapid>7 {
                a.at(41,-13+wave(t*9)*16){a.draw(path(0,-12).c(-18,10,17,11,0,-12),0x76d7ff,line,1.8);a.dot(-2,0,1.8,2.4,white)}
            }
        }
        let keyboard=path(31,126).q(33,120,40,120).l(175,120).q(183,120,185,126).l(197,152).q(201,166,187,166).l(28,166).q(14,166,18,152).z()
        a.draw(keyboard,0x43837d,line,3.8)
        a.draw(path(31,125).q(33,120,40,120).l(176,120).q(183,120,185,126).l(196,151).q(198,158,188,158).l(27,158).q(16,158,20,151).z(),mint,line,2.8)
        for row in 0..<3 {
            let count=[9,10,7][row]
            var x=[40.0,33.0,26.0][row]
            for col in 0..<count {
                let dy=(row==1 && col==2 ? l*4:row==1 && col==7 ? r*4:row==1 && col==9 ? hit*4:0)
                let y=122.5+Double(row)*10.5+dy
                let w=row==2 && col==3 ? 67.0:row==2 ? 13.0:12.2
                let color=(col==count-1 || col==0) ? 0xff9698:row==2 && col==3 ? 0xffdd8d:white
                a.card(x,y,w,9,2.6,0x58877e,line,1.6)
                a.card(x,y-1,w,6.7,2.4,color,line,1.3)
                x+=w+3
            }
        }
        for side in [-1.0,1.0] {
            let active=side<0 ? l:r
            let px=109+side*(37+5*active+hit*15)+(side<0 ? -brush*(5+sin(t*16)*9):-lift*16)
            let py=(sleep ? 137:118)+active*17+hit*15-(side<0 ? brush*57:lift*13)
            let arm=path(109+side*51,109).q(109+side*65,py+6,px,py)
            a.line(arm,line,27);a.line(arm,base,20)
            a.at(px,py,side*0.16){
                a.dot(0,0,17,13,white,line,3.3)
                for x in [-5.0,4.0]{a.line(path(x,8).l(x,12),line,1.9)}
            }
        }
        if sleep {
            for i in 0...1 {
                let u=(t*0.65+Double(i)*0.5).truncatingRemainder(dividingBy:1)
                a.at(169+25*u,53-39*u,0.18,0.8+u*0.38,0.8+u*0.38){
                    let z=path(-5,-6).l(5,-6).l(-5,5).l(6,5)
                    a.line(z,0xfffcf0,7);a.line(z,0x576991,3.7)
                }
            }
        } else if sip {
            a.at(180-61*lift,134-28*lift,-0.32*lift){
                a.dot(16,0,9,8,mint,line,3);a.card(-16,-11,32,30,9,white,line,3)
                a.dot(0,-10,16,5,0x945948,line,2.6)
                a.star(0,4,7,0xffae70)
                a.line(path(6,-21).c(15,-28,-4,-28,5,-38),white,3.5)
            }
        } else if peep {
            a.at(183,26+4*sin(t*6),-0.33){
                a.dot(0,0,24,16,white,line,2.5);a.dot(-15,19,3,3,white,line,1.8)
                a.draw(path(4,0).l(15,-7).l(15,7).z(),0xffa057,line,1.8)
                a.dot(-3,0,11,7,0xffa057,line,1.8);a.dot(-8,-1,1.7,2,line)
            }
        } else if rapid>4 || slam {
            a.glint(20,53+4*sin(t*14),9,0xffe175,line);a.glint(196,36,7+wave(t*13)*3,0xffe175,line)
            a.glint(181,19,5,white,line)
        }
    }
}
