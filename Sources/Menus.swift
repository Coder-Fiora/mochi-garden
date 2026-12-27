import AppKit
import ServiceManagement

extension Director {
    @discardableResult func item(_ m:NSMenu,_ title:String,_ sel:Selector?=nil,_ tag:Int=0,_ on:Bool=false,_ enabled:Bool=true)->NSMenuItem {
        let i=NSMenuItem(title:title,action:sel,keyEquivalent:"")
        i.target=self;i.tag=tag;i.state=on ? .on:.off;i.isEnabled=enabled;m.autoenablesItems=false;m.addItem(i);return i
    }
    func styles(_ p:Pet)->NSMenu {
        let m=NSMenu()
        for (j,label) in p.styles.enumerated(){
            let title=p == .plant ? label+"   ·   \(b.plots[j].points/12)%":label
            item(m,title,#selector(style(_:)),p.rawValue*10+j,b.looks[p.rawValue]==j)
        }
        return m
    }
    @objc func style(_ i:NSMenuItem){
        b.looks[i.tag/10]=i.tag%10;changed()
    }
    func tricks()->NSMenu {
        let m=NSMenu()
        for kind in Trick.allCases {item(m,kind.title,#selector(play(_:)),kind.rawValue)}
        return m
    }
    @objc func play(_ i:NSMenuItem){
        guard garden.live,b.enabled[0],let cue=Trick(rawValue:i.tag) else{return}
        if cue == .normal {
            for index in 0..<12 {
                DispatchQueue.main.asyncAfter(deadline:.now()+0.09*Double(index)){[weak self] in
                    guard let s=self,s.garden.live && s.b.enabled[0] else{return}
                    s.garden.cat.strike(1,s.garden.time)
                }
            }
        } else {garden.cat.play(cue,garden.time)}
        tick()
    }
    func sizes()->NSMenu {
        let m=NSMenu()
        for (i,label) in sizeTitles.enumerated(){item(m,label,#selector(size(_:)),i,b.size==i)}
        return m
    }
    @objc func size(_ i:NSMenuItem) {b.size=i.tag;changed()}
    func settingsMenu()->NSMenu{
        let m=NSMenu(),fish=NSMenu(),displays=NSMenu()
        for n in 2...6 {item(fish,"\(n) 条",#selector(fishCount(_:)),n,b.fish==n)}
        item(m,"小鱼数量").submenu=fish
        item(m,"特殊按键动作…",#selector(shortcuts),0,b.shortcuts)
        item(m,"查看收获图鉴…",#selector(collection))
        m.addItem(.separator())
        for (i,s) in NSScreen.screens.enumerated(){item(displays,s.localizedName,#selector(display(_:)),i,displayID(screen)==displayID(s))}
        item(m,"显示器").submenu=displays
        item(m,"恢复默认位置",#selector(reset))
        item(m,"登录时启动",#selector(login),0,SMAppService.mainApp.status == .enabled)
        m.addItem(.separator())
        item(m,"玩法与隐私…",#selector(help))
        return m
    }
    @objc func fishCount(_ i:NSMenuItem){b.fish=i.tag;changed()}
    @objc func display(_ i:NSMenuItem){
        if NSScreen.screens.indices.contains(i.tag){b.display=displayID(NSScreen.screens[i.tag]);displays();save()}
    }
    @objc func reset(){b.positions=[nil,nil,nil];changed()}
    @objc func login(){
        let service=SMAppService.mainApp
        do {
            if service.status == .enabled {try service.unregister()}
            else if service.status == .requiresApproval {SMAppService.openSystemSettingsLoginItems()}
            else {try service.register();if service.status == .requiresApproval {SMAppService.openSystemSettingsLoginItems()}}
        }catch{NSApp.presentError(error)}
    }
    func tell(_ title:String,_ message:String,_ actions:[String]=["知道了"],_ picture:NSImage?=nil)->Int {
        NSApp.activate(ignoringOtherApps:true)
        let alert=NSAlert();alert.messageText=title;alert.informativeText=message
        for option in actions {alert.addButton(withTitle:option)}
        if let img=picture {
            let v=NSImageView(frame:CGRect(origin:.zero,size:img.size));v.image=img;alert.accessoryView=v
        }
        return alert.runModal().rawValue-NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
    }
    @objc func shortcuts(){
        if b.shortcuts {
            if cues.running || CGPreflightListenEventAccess() {b.shortcuts=false;changed();return}
            let option=tell("特殊按键动作尚未生效","请在系统设置的「隐私与安全性 → 输入监控」中允许 Mochi Garden，按系统提示重新打开应用。普通打字动画不受影响。",["关闭特殊动作","查看系统设置","取消"])
            if option==0 {
                b.shortcuts=false;changed()
            } else if option==1 {NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)}
            return
        }
        let choice=tell("启用特殊按键动作？","默认仅根据按键总数变化敲爪。开启后，macOS 需要授予「输入监控」。应用会在本机用按键代码识别回车、删除和 ⌘C / ⌘V 来触发动画，不读取剪贴板或转换为文字，也不保存按键代码。可随时在此关闭。",["保持普通模式","启用特殊动作"])
        guard choice==1 else{return}
        b.shortcuts=true
        let allowed=CGPreflightListenEventAccess() || CGRequestListenEventAccess()
        changed()
        if !allowed {
            _=tell("普通打字动画仍可使用","需要特殊按键动画时，请在系统设置的「隐私与安全性 → 输入监控」中允许本应用，按提示重新打开。")
        }
    }
    @objc func collection(){
        let list=Pet.plant.styles.enumerated().map{ (i,name) in
            let plot=b.plots[i]
            return name+"    "+plot.description+" \(plot.points/12)%    收获 \(plot.harvests) 次"
        }.joined(separator:"\n")
        let image=NSImage(size:CGSize(width:318,height:121),flipped:true){_ in
            let a=Ink(NSGraphicsContext.current!.cgContext)
            for i in 0...2 {
                a.at(Double(i)*106,0,0,0.61,0.61){Planter().render(a,0.6,i,Plot(points:1200))}
            }
            return true
        }
        _=tell("我的植物图鉴",list+"\n\n累计 1,200 点成长即可开花或结果。收获后会从新苗开始，保留收获次数。",["知道了"],image)
    }
    @objc func help(){
        _=tell("麻薯小院  1.0","键盘喵会跟着打字敲爪，安静 32 秒后打盹。每运行约一小时，下次打字会喝咖啡。试播动作不会增加计数。\n\n盆栽每次敲击和每秒活跃各加 1 点，手动浇水加 150 点，每盆间隔 10 分钟。活跃满一分钟后再休息一分钟，回来时额外加 60 点。切换品种会保留各自进度。\n\n鱼缸支持靠近、点击涟漪、拖动冒泡和投喂。桌面默认穿透，请在小院窗口内体验点击和拖动，以免点到底下的文件。\n\n默认只用按键总数变化和闲置时长，不记录正文。统计和设置保存在这台 Mac 上。总数可能忽略修饰键、长按连发等。")
    }
    @objc func edit(){
        if garden.arranging {finishEdit();return}
        guard !garden.paused && b.enabled.contains(true) else{return}
        restoreStudio=panel?.isVisible==true
        if restoreStudio {panel?.orderOut(nil)}
        garden.arranging=true;apply()
    }
    func finishEdit(){
        garden.arranging=false
        let restore=restoreStudio;restoreStudio=false
        changed()
        if restore {showBoard()}
    }
    @objc func togglePause(){
        if garden.arranging {finishEdit()}
        garden.paused.toggle();guardFull.next=0;apply();save()
        if !garden.paused {tick()}
    }
    func setEnabled(_ i:Int) {
        b.enabled[i].toggle()
        if !b.enabled[0] {garden.cat=Typist(first:garden.time,nextCoffee:garden.time+3600)}
        if !b.enabled[2] {garden.tank=Reef()}
        changed()
    }
    @objc func enable(_ item:NSMenuItem){setEnabled(item.tag)}
    func setting(_ i:Int){
        switch i {case 0:b.saver.toggle()
        case 1:b.fullscreen.toggle();garden.obscured=false;guardFull.next=0
        default:b.tucked.toggle()}
        changed()
    }
    @objc func setOption(_ i:NSMenuItem){setting(i.tag)}
    @objc func water(){
        if garden.water(Date.timeIntervalSinceReferenceDate){save();board?.refresh();tick()}
    }
    @objc func feed(){garden.feed();save();board?.refresh();tick()}
    func menuNeedsUpdate(_ m:NSMenu) {
        m.removeAllItems()
        if garden.arranging {
            item(m,"拖动小伙伴，双击完成摆放",nil,0,false,false)
            item(m,"完成摆放",#selector(edit));item(m,"恢复默认位置",#selector(reset))
            return
        }
        item(m,"打开麻薯小院…",#selector(showBoard))
        item(m,garden.paused ? "继续运行":"全部暂停",#selector(togglePause))
        item(m,"整理位置…",#selector(edit),0,false,!garden.paused && b.enabled.contains(true))
        m.addItem(.separator())
        for p in Pet.allCases {item(m,p.name,#selector(enable(_:)),p.rawValue,b.enabled[p.rawValue])}
        item(m,"大小").submenu=sizes()
        m.addItem(.separator())
        if b.enabled[0] {item(m,"键盘喵 · 今日 \(b.today) 次",nil,0,false,garden.live).submenu=tricks()}
        if b.enabled[1] {
            let wait=b.garden.wait(Date.timeIntervalSinceReferenceDate)
            let text=b.garden.full ? "收获再种":wait==0 ? "浇水 +150":String(format:"%d:%02d 后可浇水",wait/60,wait%60)
            item(m,"\(Pet.plant.styles[b.plant]) · \(text)",#selector(water),0,false,garden.live && (wait==0 || b.garden.full))
        }
        if b.enabled[2] {item(m,"投喂小鱼",#selector(feed),0,false,garden.live && garden.time>=garden.tank.nextFood)}
        m.addItem(.separator())
        item(m,"节能模式",#selector(setOption(_:)),0,b.saver)
        item(m,"全屏时隐藏",#selector(setOption(_:)),1,b.fullscreen)
        item(m,"仅在桌面层显示",#selector(setOption(_:)),2,b.tucked)
        item(m,"更多设置").submenu=settingsMenu()
        m.addItem(.separator())
        item(m,"退出麻薯小院",#selector(quit))
    }
}
