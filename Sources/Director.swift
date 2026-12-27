import AppKit
import ServiceManagement

let sizeTitles=["迷你","标准","大号","特大"]
func displayID(_ screen:NSScreen)->UInt32{
    (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
}
struct Placement {
    let area:CGRect, size:CGSize
    var dx:Double {max(1,area.width-size.width)}
    var dy:Double {max(1,area.height-size.height)}
    init(_ p:Pet,_ b:Book,_ visible:CGRect) {
        area=visible.insetBy(dx:9,dy:5)
        let k=min(b.zoom,(visible.width-56)/698,(visible.height-24)/200)
        size=CGSize(width:ceil(k*p.canvas.width),height:ceil(k*p.canvas.height))
    }
    func origin(_ p:Pet,_ b:Book) -> CGPoint {
        let pos=b.positions[p.rawValue] ?? (p == .plant ? pt((ceil(size.height*220/198)+6)/dx,0):p.initial)
        return pt(round(area.minX+bound(pos.x)*dx),round(area.minY+bound(pos.y)*dy))
    }
    func relative(_ pos:CGPoint)->CGPoint {pt(bound((pos.x-area.minX)/dx),bound((pos.y-area.minY)/dy))}
}
final class Director:NSObject,NSApplicationDelegate,NSWindowDelegate,NSMenuDelegate {
    let args=CommandLine.arguments
    lazy var testing=args.contains("--exercise") || args.contains("--bench")
    lazy var garden=Garden(testing ? Book():Book.load())
    let cues=ShortcutCues(),guardFull=FullscreenGuard()
    var status:NSStatusItem!
    var windows=[NSPanel](),sprites=[Picture]()
    var panel:NSWindow?,board:Studio?,editBar:NSPanel?
    var screen:NSScreen!
    var timer:Timer?,hz=0
    var lastWall=0.0, second=0.0, lastRefresh=0.0
    var lastClick:UInt32=0
    var restoreStudio=false
    var signals=[DispatchSourceSignal]()
    var shown:Bool {guard let w=panel else{return false};return w.isVisible && !w.isMiniaturized && w.occlusionState.contains(.visible)}
    var b:Book {get{garden.book}set{garden.book=newValue}}
    func applicationDidFinishLaunching(_ note:Notification){
        if args.contains("--verify") {do {try verifyAll();exit(0)}catch{print(error);exit(1)}}
        status=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        let icon=NSImage(size:NSSize(width:20,height:20),flipped:true){ _ in
            if let ctx=NSGraphicsContext.current?.cgContext {sprout(Ink(ctx),10,10,0.505,0x000000)}
            return true
        }
        icon.isTemplate=true
        status.button?.image=icon;status.button?.toolTip="麻薯小院 · Mochi Garden"
        let menu=NSMenu()
        menu.delegate=self;status.menu=menu
        let appMenu=NSMenu(),appItem=NSMenuItem()
        appMenu.addItem(appItem);let main=NSMenu();appItem.submenu=main
        main.addItem(withTitle:"关闭小院窗口",action:#selector(closeBoard),keyEquivalent:"w").target=self
        main.addItem(withTitle:"退出麻薯小院",action:#selector(quit),keyEquivalent:"q").target=self
        NSApp.mainMenu=appMenu
        for p in Pet.allCases {
            let r=CGRect(origin:.zero,size:p.canvas)
            let w=NSPanel(contentRect:r,styleMask:[.nonactivatingPanel,.borderless],backing:.buffered,defer:false)
            w.isOpaque=false;w.isReleasedWhenClosed=false;w.hasShadow=false;w.hidesOnDeactivate=false
            w.isMovable=false;w.animationBehavior = .none;w.backgroundColor = .clear
            w.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle,.fullScreenAuxiliary]
            w.ignoresMouseEvents=true;w.title=p.name
            let v=Picture(garden,p,r,true)
            v.autoresizingMask=[.width,.height]
            v.moved={ [weak self] pet,origin in self?.move(pet,origin) }
            v.done={ [weak self] in self?.finishEdit() }
            w.contentView=v;windows.append(w);sprites.append(v)
        }
        let workspace=NSWorkspace.shared.notificationCenter
        for n in [NSWorkspace.willSleepNotification,NSWorkspace.screensDidSleepNotification,NSWorkspace.sessionDidResignActiveNotification]{
            workspace.addObserver(self,selector:#selector(sleep),name:n,object:nil)
        }
        for n in [NSWorkspace.didWakeNotification,NSWorkspace.screensDidWakeNotification,NSWorkspace.sessionDidBecomeActiveNotification]{
            workspace.addObserver(self,selector:#selector(wake),name:n,object:nil)
        }
        for n in [NSWorkspace.didActivateApplicationNotification,NSWorkspace.activeSpaceDidChangeNotification] {
            workspace.addObserver(self,selector:#selector(front),name:n,object:nil)
        }
        NotificationCenter.default.addObserver(self,selector:#selector(displays),name:NSApplication.didChangeScreenParametersNotification,object:nil)
        for n in [SIGTERM,SIGHUP,SIGINT] {
            signal(n,SIG_IGN)
            let s=DispatchSource.makeSignalSource(signal:n,queue:.main)
            s.setEventHandler{NSApp.terminate(nil)};signals.append(s);s.resume()
        }
        cues.receive={ [weak self] trick in
            guard let g=self?.garden,g.live && g.book.enabled[0] else{return}
            g.cat.play(trick,g.time)
        }
        if args.contains("--bench") {b.saver=args.contains("--eco");b.fullscreen=false}
        let first = !b.started
        b.started=true
        displays()
        if !testing && !args.contains("--quiet") && (first || args.contains("--show")) {showBoard()}
        save()
        tick()
        if args.contains("--exercise") {runExercise()}
    }
    func save(){if !testing {garden.save(true)}}
    @objc func displays(){
        guard !NSScreen.screens.isEmpty else{return}
        screen=NSScreen.screens.first{displayID($0)==b.display} ?? NSScreen.screens[0]
        guardFull.next=0;apply()
    }
    @objc func front(){
        guardFull.next=0
        if !garden.sleeping && !windows.isEmpty {tick()}
    }
    @objc func sleep(){
        garden.sleeping=true
        if garden.arranging {garden.arranging=false;restoreStudio=false}
        apply();save()
    }
    @objc func wake(){
        garden.sleeping=false;garden.calendar(Date());lastWall=0;displays();tick()
    }
    func move(_ p:Pet,_ origin:CGPoint){
        guard garden.arranging else{return}
        let place=Placement(p,b,screen.visibleFrame),i=p.rawValue
        b.positions[i]=place.relative(origin)
        windows[i].setFrameOrigin(place.origin(p,b))
    }
    func updateBar(){
        if !garden.arranging {editBar?.orderOut(nil);editBar=nil;return}
        if editBar==nil {
            let bar=ArrangeBar(self)
            let w=NSPanel(contentRect:bar.bounds,styleMask:[.nonactivatingPanel,.borderless],backing:.buffered,defer:false)
            w.hidesOnDeactivate=false;w.isOpaque=false;w.backgroundColor = .clear
            w.level=NSWindow.Level(rawValue:NSWindow.Level.popUpMenu.rawValue+1)
            w.contentView=bar;w.isReleasedWhenClosed=false;w.isMovableByWindowBackground=true
            w.appearance=NSAppearance(named:.aqua)
            w.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
            editBar=w
        }
        let v=screen.visibleFrame
        editBar?.setFrameOrigin(pt(round(v.midX-180),v.maxY-73))
        editBar?.orderFrontRegardless()
    }
    func apply(){
        guard screen != nil && windows.count==3 else{return}
        garden.calendar(Date())
        for p in Pet.allCases {
            let i=p.rawValue,w=windows[i],place=Placement(p,b,screen.visibleFrame)
            let visible=(garden.live || garden.arranging) && b.enabled[i] && !garden.sleeping
            w.ignoresMouseEvents = !garden.arranging
            if !visible {sprites[i].clearTank();if w.isVisible {w.orderOut(nil)};continue}
            w.level=garden.arranging ? .popUpMenu:b.tucked ? NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopIconWindow))+1):.floating
            let r=CGRect(origin:place.origin(p,b),size:place.size)
            if w.frame != r {w.setFrame(r,display:false)}
            w.alphaValue=1
            if !w.isVisible {w.orderFrontRegardless()}
            sprites[i].needsDisplay=true
        }
        updateBar()
        status.button?.appearsDisabled=garden.paused
        status.button?.toolTip=garden.arranging ? "点击完成摆放":"麻薯小院 · Mochi Garden"
        garden.sync()
        if garden.live && b.enabled[0] && b.shortcuts && !testing {cues.start()} else {cues.stop()}
        lastClick=CGEventSource.counterForEventType(.combinedSessionState,eventType:.leftMouseDown)
        board?.refresh()
        rate(garden.sleeping ? 0:garden.live ? 20:2)
    }
    func changed(){apply();save()}
    func rate(_ value:Int){
        guard hz != value else{return}
        timer?.invalidate();timer=nil;hz=value
        guard hz>0 else{return}
        let t=Timer(timeInterval:1/Double(hz),repeats:true){[weak self] _ in self?.tick()}
        t.tolerance=hz>=15 ? 0.003:0.022
        RunLoop.main.add(t,forMode:.common);timer=t
    }
    func tick(){
        guard !garden.sleeping,screen != nil else{return}
        let wall=ProcessInfo.processInfo.systemUptime
        let delta=lastWall==0 ? 0:bound(wall-lastWall,0,0.35)
        lastWall=wall
        if wall>=guardFull.next && !garden.arranging && !garden.paused {
            let blocked=b.fullscreen && guardFull.update(screen,now:wall)
            if !b.fullscreen {guardFull.next=wall+2}
            if garden.obscured != blocked {garden.obscured=blocked;apply()}
        }
        if !garden.live {rate(garden.paused || garden.arranging || !b.enabled.contains(true) ? 0:1);return}
        garden.time+=delta
        let t=garden.time,displayed=shown
        if t-second>=1 {
            second=t;garden.calendar(Date())
            if b.enabled[1] {
                let idle=CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:CGEventType(rawValue:UInt32.max)!)
                garden.activity(idle)
            }
            if !testing {garden.save()}
        }
        if garden.wantsCount {
            let keys=garden.meter.sample(KeyMeter.total())
            if keys>0 {garden.keys(keys)}
        }
        let mouse=NSEvent.mouseLocation
        let overPanel=displayed && panel?.frame.contains(mouse)==true
        var visitor:CGPoint?
        var tankVisible=false
        for i in 0...2 where b.enabled[i] {
            let w=windows[i]
            let isVisible=w.occlusionState.contains(.visible)
            let over=isVisible && !overPanel && w.frame.contains(mouse)
            let opacity=over ? (i == 2 ? 0.62:0.28):1.0
            if w.alphaValue != opacity {w.alphaValue=opacity}
            if i==2 {
                tankVisible=isVisible || displayed
                if over {visitor=sprites[2].local(pt(mouse.x-w.frame.minX,w.frame.maxY-mouse.y))}
                if overPanel,let v=board?.pictures[2],let panel=panel {
                    let point=v.convert(panel.convertPoint(fromScreen:mouse),from:nil)
                    if v.bounds.contains(point){visitor=v.local(point)}
                }
            }
        }
        if tankVisible {
            let clicks=CGEventSource.counterForEventType(.combinedSessionState,eventType:.leftMouseDown)
            if let pos=visitor, clicks != lastClick && !overPanel {garden.tank.ripple(pos,t)}
            lastClick=clicks
            garden.tank.update(t,delta,visitor,visitor != nil && NSEvent.pressedMouseButtons&1 != 0,b.fish)
        }
        let busy=b.enabled[0] && garden.cat.busy(t)
        let watering=b.enabled[1] && (t-garden.planter.waterAt<2.4 || t-garden.planter.bloomAt<3)
        let swift=busy || watering || visitor != nil || !garden.tank.food.isEmpty
        let target=swift ? (b.saver ? 18:30):tankVisible ? (b.saver ? 9:18):garden.wantsCount ? (b.saver ? 8:13):3
        rate(target)
        let rates=[busy ? target:garden.cat.sleeping(t) ? 3:(b.saver ? 3:5),watering ? target:(b.saver ? 2:4),target]
        for i in 0...2 where b.enabled[i] {
            let sprite=sprites[i]
            if t-sprite.last<0.86/Double(rates[i]) {continue}
            if windows[i].occlusionState.contains(.visible) {sprite.needsDisplay=true}
            if displayed {board?.pictures[i].needsDisplay=true}
            sprite.last=t
        }
        if displayed && t-lastRefresh >= 0.26 {
            lastRefresh=t;board?.refresh(false)
        }
    }
    @objc func showBoard(){
        if garden.arranging {restoreStudio=false;finishEdit()}
        if panel==nil {
            let view=Studio(self)
            let w=NSWindow(contentRect:view.bounds,styleMask:[.titled,.closable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
            w.title="麻薯小院 · Mochi Garden";w.titlebarAppearsTransparent=true;w.titleVisibility = .hidden
            w.isMovableByWindowBackground=true;w.isReleasedWhenClosed=false
            w.appearance=NSAppearance(named:.aqua)
            w.backgroundColor=NSColor(cgColor:tone(paper))!
            w.contentView=view;w.delegate=self;w.center()
            panel=w;board=view
        }
        NSApp.activate(ignoringOtherApps:true);panel?.makeKeyAndOrderFront(nil)
        board?.refresh()
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {showBoard();return true}
    @objc func closeBoard(){panel?.performClose(nil)}
    func windowWillClose(_ n:Notification){panel?.contentView=nil;panel=nil;board=nil;restoreStudio=false;save()}
    @objc func quit(){NSApp.terminate(nil)}
    func applicationWillTerminate(_ note:Notification){
        timer?.invalidate();cues.stop();save()
        for w in windows {w.orderOut(nil)}
    }
}
