import AppKit
import Carbon.HIToolbox

// Off by default. The opt-in listener dispatches three animation cues only.
// It never asks the system to translate an event to text or accesses the pasteboard.
final class ShortcutCues {
    private var tap:CFMachPort?
    private var source:CFRunLoopSource?
    var running:Bool {tap != nil}
    var receive:((Trick)->Void)?
    static func cue(_ code:Int64, _ command:Bool)->Trick? {
        switch Int(code) {
        case kVK_Return,kVK_ANSI_KeypadEnter:return .enter
        case kVK_Delete,kVK_ForwardDelete:return .erase
        case kVK_ANSI_C,kVK_ANSI_V:return command ? .copy:nil
        default:return nil
        }
    }
    func start() {
        guard tap==nil,CGPreflightListenEventAccess() else{return}
        guard let hook=CGEvent.tapCreate(tap:.cgSessionEventTap,place:.tailAppendEventTap,options:.listenOnly,
            eventsOfInterest:1 << CGEventType.keyDown.rawValue,callback:{ _,type,event,context in
                if let context=context {
                    let owner=Unmanaged<ShortcutCues>.fromOpaque(context).takeUnretainedValue()
                    if type == .tapDisabledByTimeout, let hook=owner.tap { CGEvent.tapEnable(tap:hook,enable:true) }
                    if type == .keyDown, let trick=ShortcutCues.cue(event.getIntegerValueField(.keyboardEventKeycode),event.flags.contains(.maskCommand)){
                        owner.receive?(trick)
                    }
                }
                return Unmanaged.passUnretained(event)
            },userInfo:Unmanaged.passUnretained(self).toOpaque()) else{return}
        guard let src=CFMachPortCreateRunLoopSource(kCFAllocatorDefault,hook,0) else{CFMachPortInvalidate(hook);return}
        tap=hook;source=src
        CFRunLoopAddSource(CFRunLoopGetMain(),src,.commonModes)
        CGEvent.tapEnable(tap:hook,enable:true)
    }
    func stop(){
        if let hook=tap {CGEvent.tapEnable(tap:hook,enable:false);CFMachPortInvalidate(hook)}
        if let src=source {CFRunLoopRemoveSource(CFRunLoopGetMain(),src,.commonModes)}
        source=nil;tap=nil
    }
    deinit {stop()}
}
