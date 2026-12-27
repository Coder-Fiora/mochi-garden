import AppKit
import Carbon.HIToolbox

// All checks use an in-memory book. No generated keystrokes, permissions or login changes.
func verifyAll() throws {
    var meter=KeyMeter()
    precondition(meter.sample(100)==0 && meter.sample(103)==3 && meter.sample(103)==0)
    precondition(meter.sample(8)==0 && meter.sample(10)==2)
    precondition(meter.sample(UInt32.max)==0 && meter.sample(1)==2)
    var typist=Typist()
    typist.strike(1,1)
    precondition(typist.left==1 && typist.right<0)
    typist.strike(1,1.1)
    precondition(typist.right==1.1 && typist.speed>2 && typist.sleeping(34))
    typist.strike(3,3602)
    precondition(typist.trick == .coffee && !typist.sleeping(3602.4))
    precondition(ShortcutCues.cue(Int64(kVK_Return),false) == .enter)
    precondition(ShortcutCues.cue(Int64(kVK_ForwardDelete),false) == .erase)
    precondition(ShortcutCues.cue(Int64(kVK_ANSI_C),true) == .copy)
    precondition(ShortcutCues.cue(Int64(kVK_ANSI_V),false)==nil)
    let garden=Garden()
    let t=Date.timeIntervalSinceReferenceDate
    garden.keys(73)
    precondition(garden.book.garden.points==73 && garden.book.today==73)
    precondition(garden.water(t) && !garden.water(t+599) && garden.water(t+600))
    precondition(garden.book.garden.points==373)
    for _ in 0..<60 {garden.activity(1)}
    for _ in 0..<60 {garden.activity(90)}
    garden.activity(0.1)
    precondition(garden.book.garden.points==494)
    garden.book.looks[1]=1
    precondition(garden.book.garden.points==0)
    garden.keys(1500);precondition(garden.book.garden.full && garden.book.garden.points==1200)
    precondition(garden.water(t) && garden.book.garden.harvests==1 && garden.book.garden.points==0)
    garden.book.looks[1]=0
    precondition(garden.book.garden.points==494)
    garden.paused=true;garden.keys(3);garden.feed()
    precondition(garden.book.today==1573 && garden.tank.food.isEmpty && !garden.water(t+2000))
    garden.paused=false;garden.book.enabled[0]=false;garden.keys(40)
    precondition(garden.book.today==1573 && garden.book.garden.points==534)
    garden.book.enabled[1]=false;garden.keys(40)
    precondition(!garden.wantsCount && garden.book.garden.points==534)
    garden.calendar(Date().addingTimeInterval(86400*2))
    precondition(garden.book.today==0 && garden.book.garden.points==534 && garden.book.active==0)
    garden.book.positions[1]=pt(0.3,0.7)
    let file=try JSONEncoder().encode(garden.book)
    let copy=try JSONDecoder().decode(Book.self,from:file)
    precondition(copy.valid && copy.positions[1]==pt(0.3,0.7) && copy.garden.points==534 && copy.plots[1].harvests==1)
    precondition(FullscreenGuard.covers(box(0,0,1000,600),box(0,0,1000,600)))
    precondition(!FullscreenGuard.covers(box(0,0,1000,577),box(0,0,1000,600)))
    var record=Book()
    for v in [box(0,50,1680,940),box(-1440,-20,1440,800),box(600,-1200,800,500)] {
        for i in 0...3 {
            record.size=i
            var frames=[CGRect]()
            for p in Pet.allCases {
                let place=Placement(p,record,v)
                let f=CGRect(origin:place.origin(p,record),size:place.size)
                precondition(v.contains(f) && frames.allSatisfy{!$0.intersects(f)})
                frames.append(f)
                let pos=place.relative(pt(8000,-5000))
                precondition(pos==pt(1,0))
            }
        }
    }
    print("PASS · keystrokes, special cues, sleep, growth, water, harvest, persistence, daily rollover, bounds")
    for count in 2...6 {
        var reef=Reef()
        reef.feed(0);reef.feed(0.5)
        precondition(reef.food.count==6)
        for j in 0..<3600 {
            let now=Double(j)/24
            if j==230 {precondition(reef.eaten>0)}
            if j%45==0 && j>230 {reef.feed(now)}
            let mouse=j>250 ? pt(157+110*cos(now),80+70*sin(now*2)):nil
            if let point=mouse,j%7==0 {reef.ripple(point,now)}
            reef.update(now,1/24,mouse,j%3==1,count)
            precondition(reef.food.count<=18 && reef.bubbles.count<=28 && reef.ripples.count<=8)
            for f in reef.fish {
                precondition(f.vx.isFinite && f.vy.isFinite && (37...273).contains(f.x) && (38...141).contains(f.y))
            }
        }
    }
    for i in 0..<40 {
        let img=bitmap(710,200,1){a in
            var cat=Typist()
            cat.strike(4,0.7);cat.play(Trick(rawValue:i%5)!,0.85)
            cat.render(a,i%7==0 ? 35:1.2,i%4)
            a.at(220,0){Planter().render(a,1.4,i%3,Plot(points:[1,350,880,1200][i%4]))}
            a.at(394,0){Reef().render(a,2,i%2==0,2+i%5)}
        }
        precondition(img.width==710 && img.height==200)
    }
    print("PASS · 18,000 school steps, 40 scenes, two lighting modes, 4 coats, 3 crops")
}
extension Director {
    func runExercise(){
        b.fullscreen=false;garden.obscured=false;apply()
        showBoard()
        DispatchQueue.main.asyncAfter(deadline:.now()+0.9){[self] in
            let v=board!
            let out=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent(".build/garden")
            try! FileManager.default.createDirectory(at:out,withIntermediateDirectories:true)
            let img=v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:img)
            try! img.representation(using:.png,properties:[:])!.write(to:out.appendingPathComponent("studio.png"))
            for i in 0...2 {
                let w=windows[i],layer=sprites[i].layer!
                precondition(w.isVisible && w.ignoresMouseEvents && w.frame.size==sprites[i].bounds.size)
                precondition(i==2 ? layer.sublayers?.isEmpty==false:layer.contents != nil)
                let snap=bitmap(layer.bounds.width,layer.bounds.height){a in layer.render(in:a.g)}
                try! writePNG(snap,out.appendingPathComponent("layer-\(i).png"))
            }
            let m=NSMenu()
            menuNeedsUpdate(m)
            precondition(m.items.count>15 && !cues.running && settingsMenu().items.count>=8)
            v.buttons[1].performClick(nil)
            precondition(b.garden.points>=150 && !v.buttons[1].isEnabled)
            v.buttons[2].performClick(nil)
            precondition(b.meals==1 && !garden.tank.food.isEmpty)
            let before=windows[2].frame
            v.layoutButton.performClick(nil)
            precondition(garden.arranging && editBar?.isVisible==true && windows.allSatisfy{!$0.ignoresMouseEvents})
            move(.tank,pt(225,270))
            precondition(before != windows[2].frame)
            let button=editBar?.contentView?.subviews.last as! Chip
            button.performClick(nil)
            precondition(editBar==nil && !garden.arranging && windows.allSatisfy{$0.ignoresMouseEvents})
            reset();precondition(windows[2].frame==before)
            for i in 0...2 {setEnabled(i);precondition(!windows[i].isVisible)}
            precondition(!garden.live)
            for i in 0...2 {setEnabled(i)}
            v.pause.performClick(nil)
            precondition(garden.paused && windows.allSatisfy{!$0.isVisible})
            v.pause.performClick(nil)
            precondition(!garden.paused && windows.allSatisfy{$0.isVisible})
            sleep();precondition(hz==0 && windows.allSatisfy{!$0.isVisible})
            wake();precondition(hz>0 && windows.allSatisfy{$0.isVisible})
            let styleChoice=styles(.plant).items[2]
            style(styleChoice)
            precondition(b.plant==2 && b.garden.points<150)
            let count=settingsMenu().items.first!.submenu!.items.last!
            fishCount(count);precondition(b.fish==6)
            closeBoard()
            precondition(board==nil && panel==nil)
            print("PASS · native overlays, switches, water, food, drag, pause, sleep/wake, style menus, panel close")
            NSApp.terminate(nil)
        }
    }
}
