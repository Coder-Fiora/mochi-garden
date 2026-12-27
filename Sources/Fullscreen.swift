import AppKit

// Only compare front app bounds. No screenshots, titles or window contents are read.
final class FullscreenGuard {
    var next=0.0, blocked=false, lastPID:pid_t=0
    var lastID: CGDirectDisplayID=0
    static func covers(_ window:CGRect,_ display:CGRect) -> Bool {
        abs(window.minX-display.minX)<2 && abs(window.minY-display.minY)<2 &&
        abs(window.width-display.width)<3 && abs(window.height-display.height)<3
    }
    func update(_ screen:NSScreen, now:Double)->Bool{
        guard let id=(screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value else{return false}
        if now<next && id==lastID {return blocked}
        next=now+2.2;lastID=id;blocked=false
        guard let app=NSWorkspace.shared.frontmostApplication,app.processIdentifier != getpid(),app.bundleIdentifier != "com.apple.finder" else{return false}
        let display=CGDisplayBounds(id)
        guard let rows=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements], kCGNullWindowID) as? [[String:Any]] else{return false}
        for row in rows {
            guard (row[kCGWindowOwnerPID as String] as? Int32)==app.processIdentifier,
                  (row[kCGWindowLayer as String] as? Int)==0,
                  let info=row[kCGWindowBounds as String] as? NSDictionary,
                  let frame=CGRect(dictionaryRepresentation:info) else{continue}
            if Self.covers(frame,display){blocked=true;break}
        }
        return blocked
    }
}
