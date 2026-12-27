import AppKit

let paper=0xf7f7ef, accent=0x246d55, dark=0x203c34, secondary=0x566b63
let boardSize=CGSize(width:842,height:555)

func caption(_ str:String,_ r:CGRect,_ size:Double,_ color:Int,_ weight:NSFont.Weight = .regular,_ center:Bool=false) {
    let font=NSFont.systemFont(ofSize:size,weight:weight)
    let attr:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:NSColor(cgColor:tone(color))!]
    let text=str as NSString
    let sz=text.size(withAttributes:attr)
    text.draw(at:pt(center ? r.midX-sz.width/2:r.minX,r.midY-sz.height/2),withAttributes:attr)
}
func sprout(_ a:Ink,_ x:Double,_ y:Double,_ scale:Double,_ color:Int){
    a.at(x,y,0,scale,scale){
        a.draw(path(0,3).c(-2,-8,1,-18,18,-18).q(18,0,0,3).z(),color)
        a.draw(path(-1,6).q(-17,5,-18,-10).q(-2,-10,-1,6).z(),color)
        a.line(path(0,0).l(0,12),color,3.4)
        a.line(path(-13,16).q(0,6,13,16),color,3.5)
    }
}

final class Chip:NSButton {
    var bg=0xffffff, fg=dark
    var menuArrow=false
    var hit:(()->Void)?
    override var isFlipped:Bool {true}
    init(_ title:String,_ r:CGRect,_ cb:@escaping ()->Void){
        super.init(frame:r);isBordered=false;self.title=title;target=self;action=#selector(go)
        setButtonType(.momentaryChange);hit=cb
        setAccessibilityLabel(title)
    }
    required init?(coder:NSCoder){fatalError()}
    @objc func go(){hit?()}
    func label(_ s:String) {if title != s {title=s;setAccessibilityLabel(s);needsDisplay=true}}
    override func resetCursorRects(){addCursorRect(bounds,cursor: isEnabled ? .pointingHand:.arrow)}
    override func draw(_ dirtyRect:NSRect){
        guard let g=NSGraphicsContext.current?.cgContext else{return}
        let a=Ink(g)
        a.fade(isEnabled ? 1:0.5){
            a.card(0.7,0.7,bounds.width-1.4,bounds.height-1.4,10,bg,bg==0xffffff ? 0xdfe6de:bg,1.2)
            if isHighlighted {a.card(1,1,bounds.width-2,bounds.height-2,10,0x29362c,no,0,0.11)}
            let r=bounds.insetBy(dx:menuArrow ? 8:0,dy:0).offsetBy(dx:menuArrow ? -8:0,dy:0)
            caption(title,r,13,fg,.semibold,true)
            if menuArrow {a.line(path(bounds.maxX-21,15).l(bounds.maxX-17,19).l(bounds.maxX-13,15),fg,1.7)}
        }
    }
}
final class Picture:NSView {
    let p:Pet
    let garden:Garden
    var desktop=false
    var moved:((Pet,CGPoint)->Void)?
    var done:(()->Void)?
    var pressedAt=CGPoint.zero
    var last:Double = -10
    init(_ model:Garden,_ pet:Pet,_ r:NSRect,_ forDesktop:Bool){
        garden=model;p=pet;desktop=forDesktop
        super.init(frame:r)
        setAccessibilityLabel(p.name)
        if forDesktop {
            wantsLayer=true
            layerContentsRedrawPolicy = .onSetNeedsDisplay
        }
    }
    required init?(coder:NSCoder){fatalError()}
    override var isOpaque:Bool {false}
    override var isFlipped:Bool {true}
    override var mouseDownCanMoveWindow:Bool {false}
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    var target:CGRect { desktop ? bounds:bounds.insetBy(dx:4,dy:5) }
    func local(_ point:CGPoint)->CGPoint {
        let k=min(target.width/p.canvas.width,target.height/p.canvas.height)
        return pt((point.x-target.midX)/k+p.canvas.width/2,(point.y-target.midY)/k+p.canvas.height/2)
    }
    override func mouseDown(with e:NSEvent) {
        if desktop {
            if e.clickCount>=2 {done?();return}
            let point=NSEvent.mouseLocation
            if let w=window {pressedAt=pt(point.x-w.frame.origin.x,point.y-w.frame.origin.y)}
        } else if p == .tank && garden.live && garden.book.enabled[2] {
            garden.tank.ripple(local(convert(e.locationInWindow,from:nil)),garden.time)
        } else if p == .cat && garden.live && garden.book.enabled[0] {
            garden.cat.strike(1,garden.time)
        }
    }
    override func mouseDragged(with e:NSEvent){
        guard desktop && garden.arranging else{return}
        let mouse=NSEvent.mouseLocation
        moved?(p,pt(mouse.x-pressedAt.x,mouse.y-pressedAt.y))
    }
    var aquarium:TankLayers?
    func clearTank(){aquarium?.container.removeFromSuperlayer();aquarium=nil}
    override var wantsUpdateLayer:Bool {desktop}
    override func updateLayer(){
        guard desktop, let layer=layer, bounds.width>0 else{return}
        if p == .tank && !garden.arranging {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            if aquarium==nil {aquarium=TankLayers()}
            aquarium?.draw(garden,layer,bounds)
            CATransaction.commit()
            return
        }
        clearTank()
        let scale=window?.backingScaleFactor ?? 2
        let picture=bitmap(bounds.width,bounds.height,scale){a in
            a.g.interpolationQuality = .low
            paint(a)
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.contentsScale=scale
        layer.contents=picture
        CATransaction.commit()
    }
    override func draw(_ dirtyRect:NSRect){
        guard let g=NSGraphicsContext.current?.cgContext else{return}
        paint(Ink(g))
    }
    private func paint(_ a:Ink){
        if !desktop {
            a.g.setFillColor(tone(0xffffff))
            a.g.fill(bounds)
            let r=bounds
            a.card(0,0,r.width,r.height,16,p.wash)
            a.clip(rr(0,0,r.width,r.height,16)){
                a.dot(r.midX,111,103,100,0xffffff,no,0,0.31)
                for i in 0...3 {
                    a.glint([21,39,201,185][i],[59,27,91,35][i],i%2==0 ? 7:4,0xffffff)
                }
            }
        } else if garden.arranging {
            a.card(1,1,bounds.width-2,bounds.height-2,13,0xffffff,accent,2,0.87)
        }
        garden.draw(a,p,target)
        if !desktop && !garden.book.enabled[p.rawValue] {a.card(0,0,bounds.width,bounds.height,16,0xffffff,no,1,0.52)}
        if desktop && garden.arranging {
            a.card(bounds.midX-22,1,44,10,5,accent)
            for j in -1...1 {a.dot(bounds.midX+Double(j)*7,6,1.4,1.4,0xffffff)}
        }
    }
}
final class Studio:NSView {
    weak var owner:Director?
    let garden:Garden
    var pictures=[Picture](),toggles=[NSSwitch](),choices=[Chip](),buttons=[Chip]()
    var checks=[NSButton]()
    var layoutButton:Chip!,pause:Chip!,scale:Chip!,extra:Chip!
    var note=""
    override var isFlipped:Bool {true}
    override var isOpaque:Bool {true}
    init(_ boss:Director){
        owner=boss;garden=boss.garden
        super.init(frame:CGRect(origin:.zero,size:boardSize))
        layoutButton=Chip("整理位置",box(579,42,106,36)){[weak boss] in boss?.edit()}
        pause=Chip("全部暂停",box(695,42,121,36)){[weak boss] in boss?.togglePause()}
        pause.bg=accent;pause.fg=0xffffff
        addSubview(layoutButton);addSubview(pause)
        for p in Pet.allCases {
            let i=p.rawValue, x=26+268*Double(i)
            let toggle=NSSwitch(frame:box(x+198,119,40,26))
            toggle.target=self;toggle.action=#selector(togglePet);toggle.tag=i
            toggle.setAccessibilityLabel("显示"+p.name)
            addSubview(toggle);toggles.append(toggle)
            let picture=Picture(garden,p,box(x+16,158,222,154),false)
            addSubview(picture);pictures.append(picture)
            let style=Chip(p.styles[0],box(x+16,363,111,34)){[weak self] in
                guard let s=self else{return}
                s.owner?.styles(p).popUp(positioning:nil,at:pt(0,36),in:s.choices[i])
            }
            style.menuArrow=true;style.toolTip="选择"+p.name+"样式"
            addSubview(style);choices.append(style)
            let button=Chip("",box(x+135,363,103,34)){ [weak self] in
                guard let s=self,let o=s.owner else{return}
                if p == .cat {o.tricks().popUp(positioning:nil,at:pt(0,36),in:s.buttons[0])}
                else if p == .plant {o.water()} else {o.feed()}
            }
            button.fg=p.color;button.bg=p.wash;addSubview(button);buttons.append(button)
        }
        scale=Chip("",box(26,461,125,35)){[weak self] in
            guard let s=self else{return}
            s.owner?.sizes().popUp(positioning:nil,at:pt(0,36),in:s.scale)
        }
        scale.menuArrow=true;addSubview(scale)
        for (i,title) in ["节能模式","全屏时隐藏","仅在桌面层显示"].enumerated() {
            let c=NSButton(checkboxWithTitle:title,target:self,action:#selector(option))
            c.font = .systemFont(ofSize:13);c.tag=i
            c.frame=box([178,293,419][i],466,145,26)
            c.toolTip=["降低动画帧率，减少耗电","识别到前台全屏窗口时暂停动画和计数","将小伙伴放到普通窗口后面"][i]
            addSubview(c);checks.append(c)
        }
        extra=Chip("更多设置",box(695,461,121,35)){[weak self] in
            guard let s=self else{return}
            s.owner?.settingsMenu().popUp(positioning:nil,at:pt(0,36),in:s.extra)
        }
        extra.menuArrow=true;addSubview(extra)
        refresh()
    }
    required init?(coder:NSCoder){fatalError()}
    @objc func togglePet(_ sender:NSSwitch){owner?.setEnabled(sender.tag)}
    @objc func option(_ sender:NSButton){owner?.setting(sender.tag)}
    func refresh(_ all:Bool=true){
        let b=garden.book
        if all {
            for i in 0...2 {
                let p=Pet(rawValue:i)!
                toggles[i].state=b.enabled[i] ? .on:.off
                choices[i].label(p.styles[b.looks[i]])
                buttons[i].isEnabled=b.enabled[i] && garden.live
                checks[i].state=[b.saver,b.fullscreen,b.tucked][i] ? .on:.off
                pictures[i].needsDisplay=true
            }
            layoutButton.isEnabled = !garden.paused && b.enabled.contains(true)
            layoutButton.label(garden.arranging ? "完成摆放":"整理位置")
            pause.label(garden.paused ? "全部继续":"全部暂停")
            scale.label("大小 · "+sizeTitles[b.size])
            buttons[0].label("试播动作")
        }
        let delay=b.garden.wait(Date.timeIntervalSinceReferenceDate)
        buttons[1].label(b.garden.full ? "收获再种":delay>0 ? String(format:"%d:%02d 后",delay/60,delay%60):"浇水 +150")
        buttons[1].isEnabled = garden.live && b.enabled[1] && (delay==0 || b.garden.full)
        buttons[2].label(garden.time-garden.lastFeed<1.1 ? "开饭啦":"投喂")
        buttons[2].isEnabled=garden.live && b.enabled[2] && garden.time>=garden.tank.nextFood
        note=garden.arranging ? "拖动桌面上的小伙伴调整位置，双击任意一个完成摆放。":
            garden.paused ? "小院已暂停。继续后才会恢复动画、计数和成长。":
            b.shortcuts && owner?.cues.running==true ? "特殊按键动作已开启。可在「更多设置」中关闭。":
            "日常点击会穿过小伙伴。点「整理位置」可拖动它们，关掉此窗口后从菜单栏的小芽找回小院。"
        needsDisplay=true
    }
    override func draw(_ dirtyRect:NSRect){
        guard let g=NSGraphicsContext.current?.cgContext else{return}
        let a=Ink(g)
        a.card(0,0,bounds.width,bounds.height,0,paper)
        a.card(26,37,46,46,15,accent)
        sprout(a,49,60,0.78,0xddffb2)
        caption("麻薯小院",box(85,37,130,44),25,dark,.bold)
        caption("Mochi Garden",box(201,42,148,40),15,0x607c6e,.medium)
        for p in Pet.allCases {
            let x=26+268*Double(p.rawValue)
            a.card(x,105,254,337,21,0xdde3d9,no,0,0.55)
            a.card(x,102,254,337,21,0xffffff,0xe2e7dd,1)
            caption(p.name,box(x+17,115,170,33),18,dark,.bold)
            caption(garden.status(p),box(x+17,315,220,30),13,secondary,.medium)
            if p == .plant {
                a.card(x+17,345,220,5,2.5,p.wash)
                let length=220*Double(garden.book.garden.points)/1200
                if length>1 {a.card(x+17,345,length,5,2.5,0x63b979)}
            }
            caption(p.hint,box(x,397,254,37),12,secondary,.regular,true)
        }
        a.line(path(27,509).l(816,509),0xdde4d9,1)
        caption(note,box(27,511,788,37),12,secondary)
    }
}

final class ArrangeBar:NSView {
    override var isFlipped:Bool {true}
    init(_ owner:Director){
        super.init(frame:box(0,0,360,54))
        let reset=Chip("重置",box(181,10,57,34)){ [weak owner] in owner?.reset() }
        let finish=Chip("完成摆放",box(246,10,102,34)){ [weak owner] in owner?.finishEdit() }
        finish.bg=accent;finish.fg=0xffffff
        addSubview(reset);addSubview(finish)
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ dirtyRect:NSRect){
        let a=Ink(NSGraphicsContext.current!.cgContext)
        a.card(1,1,358,52,19,paper,0xdde4d9,1.5)
        sprout(a,25,26.5,0.57,accent)
        caption("拖动小伙伴调整位置",box(44,10,135,34),13,dark,.semibold)
    }
}
