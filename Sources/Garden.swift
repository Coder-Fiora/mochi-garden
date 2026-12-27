import AppKit

enum Pet:Int, CaseIterable {
    case cat, plant, tank
    var name:String { ["键盘喵","桌面盆栽","小鱼缸"][rawValue] }
    var canvas:CGSize { [CGSize(width:220,height:180),CGSize(width:168,height:198),CGSize(width:310,height:184)][rawValue] }
    var styles:[String] { [["蜜糖橘","蓝莓灰","奶油白","焦糖三花"],["粉雏菊","向日葵","小草莓"],["跟随昼夜","晴天","月夜"]][rawValue] }
    var wash:Int { [0xffefd6,0xe2f3d9,0xdff2fc][rawValue] }
    var color:Int { [0xa74a2c,0x287052,0x216191][rawValue] }
    var hint:String { ["打字越快，小爪子越忙","打字和专注都能帮助生长","靠近会躲开，拖过水面冒泡"][rawValue] }
    var initial:CGPoint { [pt(0,0),pt(0.126,0),pt(1,0)][rawValue] }
}
struct Book:Codable {
    var enabled=[true,true,true], looks=[0,0,0]
    var plots=[Plot(),Plot(),Plot()]
    var positions=[CGPoint?](repeating:nil,count:3)
    var display:UInt32=0
    var size=1, fish=4, today=0, meals=0, active=0
    var date=Date.distantPast
    var saver=false, fullscreen=true, tucked=false, shortcuts=false, started=false
    var zoom:Double {[0.52,0.71,0.94,1.17][size]}
    var plant:Int {looks[1]}
    var garden:Plot {plots[plant]}
    var valid:Bool {
        enabled.count==3 && looks.count==3 && plots.count==3 && positions.count==3 &&
        (0...3).contains(size) && (2...6).contains(fish) &&
        Pet.allCases.allSatisfy{$0.styles.indices.contains(looks[$0.rawValue])} &&
        plots.allSatisfy{(0...1200).contains($0.points)}
    }
    mutating func calendar(_ now: Date) {
        if !Calendar.current.isDate(now,inSameDayAs:date) {
            date=now;today=0;active=0;meals=0
        }
    }
    static let key="garden.book.1"
    static func load()->Book {
        guard let data=UserDefaults.standard.data(forKey:key),let book=try? JSONDecoder().decode(Book.self,from:data),book.valid else{return Book()}
        return book
    }
    func write(){
        if let data=try? JSONEncoder().encode(self){UserDefaults.standard.set(data,forKey:Self.key)}
    }
}
struct KeyMeter {
    private var old:UInt32?
    mutating func sample(_ current:UInt32)->Int {
        defer{old=current}
        guard let previous=old else{return 0}
        let delta=current &- previous
        return delta<=128 ? Int(delta):0
    }
    static func total()->UInt32{CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown)}
}
final class Garden {
    var book:Book
    var cat=Typist(),planter=Planter(),tank=Reef()
    var meter=KeyMeter()
    var time=0.0, lastClock=0.0, lastActive=0.0, lastFeed = -20.0
    var focus=0, quiet=0, night=false
    var dirty=false
    var saved=0.0
    var paused=false, obscured=false, sleeping=false, arranging=false
    var live:Bool { !(paused || sleeping || obscured || arranging) && book.enabled.contains(true) }
    var wantsCount:Bool {book.enabled[0] || book.enabled[1]}
    private var reefCache: (Bool,CGImage)?
    init(_ b:Book=Book()){
        book=b
        calendar(Date())
    }
    func calendar(_ now:Date) {
        let d=book.date
        book.calendar(now)
        if d != book.date {dirty=true}
        let hour=Calendar.current.component(.hour,from:now)
        let dark=book.looks[2]==2 || (book.looks[2]==0 && (hour>=19 || hour<7))
        if night != dark { reefCache=nil;night=dark }
    }
    func sync(){
        meter=KeyMeter()
        if live && wantsCount {_=meter.sample(KeyMeter.total())}
        if !live || !book.enabled[1] {focus=0;quiet=0}
        if !book.enabled[2] {reefCache=nil}
    }
    func save(_ force:Bool=false) {
        if force || (dirty && time-saved>12) {
            book.write();saved=time;dirty=false
        }
    }
    func add(_ n:Int) {
        guard n>0 && book.enabled[1] && !book.garden.full else{return}
        let i=book.plant, prior=book.garden.stage
        book.plots[i].grow(n)
        if book.garden.stage != prior {planter.bloomAt=time}
        dirty=true
    }
    func keys(_ count:Int) {
        guard live && count>0 else{return}
        if book.enabled[0] {cat.strike(count,time);book.today+=count;dirty=true}
        if book.enabled[1] {add(count);planter.sunnyAt=time}
    }
    // One growth point per active second. A break after a minute of use waters the plant.
    func activity(_ idle:Double) {
        guard live && book.enabled[1] else{return}
        if idle<15 {
            if quiet>=60 && focus>=60 {add(60);planter.waterAt=time;focus=0}
            quiet=0;focus+=1;book.active+=1;add(1);dirty=true
        } else {quiet+=1}
    }
    func water(_ now:Double)->Bool {
        guard live && book.enabled[1] else{return false}
        let i=book.plant
        if book.garden.full {
            if book.plots[i].collect(){planter.bloomAt=time;dirty=true;return true}
        } else if book.plots[i].water(now) {
            planter.waterAt=time;dirty=true;return true
        }
        return false
    }
    func feed(){
        guard live && book.enabled[2] && time>=tank.nextFood else{return}
        tank.feed(time);book.meals+=1;lastFeed=time;dirty=true
    }
    func scenery()->CGImage {
        if reefCache?.0 != night {reefCache=(night,bitmap(310,184){Reef.scenery($0,night)})}
        return reefCache!.1
    }
    func draw(_ a:Ink,_ p:Pet,_ rect:CGRect){
        let k=min(rect.width/p.canvas.width,rect.height/p.canvas.height)
        let x=rect.midX-p.canvas.width*k/2,y=rect.midY-p.canvas.height*k/2
        a.at(x,y,0,k,k){
            switch p {
            case .cat:cat.render(a,time,book.looks[0])
            case .plant:planter.render(a,time,book.plant,book.garden)
            case .tank:
                tank.render(a,time,night,book.fish,scenery())
            }
        }
    }
    func status(_ p:Pet)->String {
        switch p {
        case .cat: return "今日敲击  \(book.today.formatted())  次"
        case .plant: return "\(book.garden.description)  ·  \(book.garden.points/12)%    已收获 \(book.garden.harvests) 次"
        case .tank: return "\(book.fish) 条小鱼    今日投喂 \(book.meals) 次"
        }
    }
}
