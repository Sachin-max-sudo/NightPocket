import AppKit

// Same 24x24 filled Moon Power geometry used by KeepMoon Android Quick Settings.
enum KeepMoonGlyph {
    @MainActor static func image(size:CGFloat=24,active:Bool=false)->NSImage {
        let image=NSImage(size:NSSize(width:size,height:size),flipped:true){rect in
            func point(_ x:CGFloat,_ y:CGFloat)->NSPoint {
                NSPoint(x:rect.minX+(x*0.88+1.44)*rect.width/24,
                        y:rect.minY+(y*0.88+1.44)*rect.height/24)
            }
            let crescent=NSBezierPath()
            crescent.move(to:point(9,4.8))
            crescent.curve(to:point(2,14.3),controlPoint1:point(3.8,6.7),controlPoint2:point(2,10.7))
            crescent.curve(to:point(12,23),controlPoint1:point(2,19.5),controlPoint2:point(6.5,23))
            crescent.curve(to:point(22,14.3),controlPoint1:point(17.5,23),controlPoint2:point(22,19.5))
            crescent.curve(to:point(15,4.8),controlPoint1:point(22,10.7),controlPoint2:point(20.2,6.7))
            crescent.curve(to:point(19.4,13.4),controlPoint1:point(17.9,7.2),controlPoint2:point(19.4,10.2))
            crescent.curve(to:point(12,20),controlPoint1:point(19.4,17.5),controlPoint2:point(16.1,20))
            crescent.curve(to:point(4.6,13.4),controlPoint1:point(7.9,20),controlPoint2:point(4.6,17.5))
            crescent.curve(to:point(9,4.8),controlPoint1:point(4.6,10.2),controlPoint2:point(6.1,7.2))
            crescent.close()
            let bar=NSBezierPath()
            bar.move(to:point(12,2.2))
            bar.curve(to:point(13.1,3.4),controlPoint1:point(12.8,2.2),controlPoint2:point(13.1,2.8))
            bar.line(to:point(13.1,10.2))
            bar.curve(to:point(12,11.4),controlPoint1:point(13.1,10.9),controlPoint2:point(12.8,11.4))
            bar.curve(to:point(10.9,10.2),controlPoint1:point(11.2,11.4),controlPoint2:point(10.9,10.9))
            bar.line(to:point(10.9,3.4))
            bar.curve(to:point(12,2.2),controlPoint1:point(10.9,2.8),controlPoint2:point(11.2,2.2))
            bar.close()
            NSColor.black.setFill();crescent.fill();bar.fill()
            if active {
                let a=point(20.5,2.0), b=point(23.5,5.0)
                NSBezierPath(ovalIn:NSRect(x:a.x,y:a.y,width:b.x-a.x,height:b.y-a.y)).fill()
            }
            return true
        }
        image.isTemplate=true
        image.accessibilityDescription=active ? "KeepMoon active":"KeepMoon"
        return image
    }
}
import Carbon.HIToolbox
import IOKit.pwr_mgt

struct ExitShortcut:Hashable,Identifiable {
    let key:String
    let mask:Int
    static let keyCodes:[String:UInt32]=[
        "A":UInt32(kVK_ANSI_A),"B":UInt32(kVK_ANSI_B),"C":UInt32(kVK_ANSI_C),"D":UInt32(kVK_ANSI_D),"E":UInt32(kVK_ANSI_E),"F":UInt32(kVK_ANSI_F),"G":UInt32(kVK_ANSI_G),"H":UInt32(kVK_ANSI_H),"I":UInt32(kVK_ANSI_I),"J":UInt32(kVK_ANSI_J),"K":UInt32(kVK_ANSI_K),"L":UInt32(kVK_ANSI_L),"M":UInt32(kVK_ANSI_M),"N":UInt32(kVK_ANSI_N),"O":UInt32(kVK_ANSI_O),"P":UInt32(kVK_ANSI_P),"Q":UInt32(kVK_ANSI_Q),"R":UInt32(kVK_ANSI_R),"S":UInt32(kVK_ANSI_S),"T":UInt32(kVK_ANSI_T),"U":UInt32(kVK_ANSI_U),"V":UInt32(kVK_ANSI_V),"W":UInt32(kVK_ANSI_W),"X":UInt32(kVK_ANSI_X),"Y":UInt32(kVK_ANSI_Y),"Z":UInt32(kVK_ANSI_Z),
        "0":UInt32(kVK_ANSI_0),"1":UInt32(kVK_ANSI_1),"2":UInt32(kVK_ANSI_2),"3":UInt32(kVK_ANSI_3),"4":UInt32(kVK_ANSI_4),"5":UInt32(kVK_ANSI_5),"6":UInt32(kVK_ANSI_6),"7":UInt32(kVK_ANSI_7),"8":UInt32(kVK_ANSI_8),"9":UInt32(kVK_ANSI_9),
        "F1":UInt32(kVK_F1),"F2":UInt32(kVK_F2),"F3":UInt32(kVK_F3),"F4":UInt32(kVK_F4),"F5":UInt32(kVK_F5),"F6":UInt32(kVK_F6),"F7":UInt32(kVK_F7),"F8":UInt32(kVK_F8),"F9":UInt32(kVK_F9),"F10":UInt32(kVK_F10),"F11":UInt32(kVK_F11),"F12":UInt32(kVK_F12),"Space":UInt32(kVK_Space),"Return":UInt32(kVK_Return),"Backspace":UInt32(kVK_Delete),"Tab":UInt32(kVK_Tab),"←":UInt32(kVK_LeftArrow),"→":UInt32(kVK_RightArrow),"↑":UInt32(kVK_UpArrow),"↓":UInt32(kVK_DownArrow),"Home":UInt32(kVK_Home),"End":UInt32(kVK_End),"Page Up":UInt32(kVK_PageUp),"Page Down":UInt32(kVK_PageDown)]
    static let availableKeys=Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789").map(String.init)+(1...12).map{"F\($0)"}+["Space","Return","Backspace","Tab","←","→","↑","↓","Home","End","Page Up","Page Down"]
    init?(key:String,mask:Int){
        guard Self.keyCodes[key] != nil,mask>0,mask<=15,mask.nonzeroBitCount>=2,(mask & 5) != 0 else{return nil}
        self.key=key;self.mask=mask
    }
    static let n=ExitShortcut(key:"N",mask:7)!
    static let b=ExitShortcut(key:"B",mask:7)!
    static let k=ExitShortcut(key:"K",mask:7)!
    static let x=ExitShortcut(key:"X",mask:7)!
    static let seven=ExitShortcut(key:"7",mask:7)!
    static let nAlt=ExitShortcut(key:"N",mask:3)!
    static let allCases:[ExitShortcut]=[n,b,k,x,seven,nAlt]
    private static let old:[String:ExitShortcut]=["n":n,"b":b,"k":k,"x":x,"seven":seven,"nAlt":nAlt]
    static func options(including value:ExitShortcut)->[ExitShortcut]{allCases.contains(value) ? allCases : [value]+allCases}
    init?(rawValue:String){
        if let value=Self.old[rawValue]{self=value;return}
        let fields=rawValue.split(separator:":");guard fields.count==3,fields[0]=="custom",let m=Int(fields[2]),let value=Self(key:String(fields[1]),mask:m) else{return nil};self=value
    }
    static func fromKeyEvent(code:UInt16,flags:NSEvent.ModifierFlags)->ExitShortcut?{
        guard let key=keyCodes.first(where:{$0.value==UInt32(code)})?.key else{return nil}
        let mask=(flags.contains(.control) ? 1:0)|(flags.contains(.option) ? 2:0)|(flags.contains(.command) ? 4:0)|(flags.contains(.shift) ? 8:0)
        return ExitShortcut(key:key,mask:mask)
    }
    var rawValue:String{"custom:\(key):\(mask)"}
    var id:String{rawValue}
    var token:UInt32{1+keyCode*16+UInt32(mask)}
    var keyCode:UInt32{Self.keyCodes[key]!}
    var modifiers:UInt32{
        var result:UInt32=0
        if mask&1 != 0{result |= UInt32(controlKey)}
        if mask&2 != 0{result |= UInt32(optionKey)}
        if mask&4 != 0{result |= UInt32(cmdKey)}
        if mask&8 != 0{result |= UInt32(shiftKey)}
        return result
    }
    var label:String{(mask&1 != 0 ? "⌃":"")+(mask&2 != 0 ? "⌥":"")+(mask&8 != 0 ? "⇧":"")+(mask&4 != 0 ? "⌘":"")+key}
}
let stopKeyLabel = ExitShortcut.n.label
@MainActor final class EmergencyHotKey {
    private var ref:EventHotKeyRef?; private var handler:EventHandlerRef?
    private(set) var registered:ExitShortcut?
    var action:()->Void = {}
    func register(_ choice:ExitShortcut = .n)->Bool {
        if ref != nil && registered == choice {return true}
        var spec=EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        if handler == nil {
            let status=InstallEventHandler(GetApplicationEventTarget(), {_,event,context in
                guard let context else {return OSStatus(eventNotHandledErr)}
                var identifier=EventHotKeyID()
                let result=GetEventParameter(event,EventParamName(kEventParamDirectObject),EventParamType(typeEventHotKeyID),nil,MemoryLayout<EventHotKeyID>.size,nil,&identifier)
                guard result==noErr && identifier.signature==0x4E504B54 && identifier.id>0 else{return OSStatus(eventNotHandledErr)}
                let owner=Unmanaged<EmergencyHotKey>.fromOpaque(context).takeUnretainedValue()
                DispatchQueue.main.async {owner.action()};return noErr
            },1,&spec,Unmanaged.passUnretained(self).toOpaque(),&handler)
            guard status==noErr else{return false}
        }
        var replacement:EventHotKeyRef?
        let status=RegisterEventHotKey(choice.keyCode,choice.modifiers,EventHotKeyID(signature:0x4E504B54,id:choice.token),GetApplicationEventTarget(),0,&replacement)
        guard status==noErr,let replacement else{return false}
        if let previous=ref{UnregisterEventHotKey(previous)}
        ref=replacement;registered=choice;return true
    }
    func unregister(){if let r=ref{UnregisterEventHotKey(r);ref=nil};registered=nil;if let h=handler{RemoveEventHandler(h);handler=nil}}
}
@MainActor final class SystemIdlePower:IdlePower {
    private var assertion:IOPMAssertionID=0
    func holdDisplayAwake()->Bool {
        if assertion != 0{return true}
        var value:IOPMAssertionID=0
        let result=IOPMAssertionCreateWithName(kIOPMAssertionTypeNoDisplaySleep as CFString,IOPMAssertionLevel(kIOPMAssertionLevelOn),"KeepMoon: user-started timed visual shield" as CFString,&value)
        if result==kIOReturnSuccess {assertion=value;return true};return false
    }
    func release(){if assertion != 0 {IOPMAssertionRelease(assertion);assertion=0}}
}
@MainActor final class StandaloneAwake {
    private var assertion:IOPMAssertionID=0
    var active:Bool{assertion != 0}
    func start()->Bool {
        if active{return true}
        var value:IOPMAssertionID=0
        let result=IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,IOPMAssertionLevel(kIOPMAssertionLevelOn),"KeepMoon: user-enabled Keep Mac Awake (display may sleep)" as CFString,&value)
        guard result==kIOReturnSuccess else{return false}
        assertion=value;return true
    }
    func stop(){if active{IOPMAssertionRelease(assertion);assertion=0}}
}
final class ShieldPanel:NSPanel {
    override var canBecomeKey:Bool {false}; override var canBecomeMain:Bool {false}
}
final class ShieldView:NSView {
    private let mode:ShieldMode;private let opacity:Double;private let exit:()->Void
    private var button:NSButton!
    private var pointerTracking:NSTrackingArea?
    private var idleTimer:Timer?
    private var interactionActive=false
    var onPointerActivity:()->Void={}
    static let idleDelay:TimeInterval=0.9
    init(frame:CGRect,mode:ShieldMode,opacity:Double,shortcutLabel:String=stopKeyLabel,exit:@escaping ()->Void){self.mode=mode;self.opacity=opacity;self.exit=exit;super.init(frame:frame)
        wantsLayer=true;layer?.backgroundColor=NSColor.black.withAlphaComponent(opacity).cgColor
        button=NSButton(title:"Exit KeepMoon  ·  \(shortcutLabel)",target:self,action:#selector(stop));button.bezelStyle = .rounded;button.font = .systemFont(ofSize:14,weight:.semibold);button.setAccessibilityLabel("Exit KeepMoon visual shield");button.translatesAutoresizingMaskIntoConstraints=false;addSubview(button);button.isHidden=true
        NSLayoutConstraint.activate([button.trailingAnchor.constraint(equalTo:trailingAnchor,constant:-18),button.bottomAnchor.constraint(equalTo:bottomAnchor,constant:-18)])
    }
    required init?(coder:NSCoder){nil}
    override func hitTest(_ point:NSPoint)->NSView? {super.hitTest(point) ?? self}
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    override func updateTrackingAreas(){
        super.updateTrackingAreas()
        if let old=pointerTracking {removeTrackingArea(old)}
        let t=NSTrackingArea(rect:bounds,options:[.activeAlways,.mouseEnteredAndExited,.mouseMoved,.inVisibleRect],owner:self,userInfo:nil)
        addTrackingArea(t);pointerTracking=t
    }
    func beginPointerTracking(){
        interactionActive=true
        guard let window,window.frame.contains(NSEvent.mouseLocation) else{return}
        let point=convert(window.convertPoint(fromScreen:NSEvent.mouseLocation),from:nil)
        pointerMoved(point)
    }
    func endPointerTracking(){
        interactionActive=false;idleTimer?.invalidate();idleTimer=nil;button.isHidden=true
    }
    private func pointerMoved(_ point:NSPoint){
        guard interactionActive else{return}
        onPointerActivity()
        // No permanent text or icon. Moving into the bottom-right corner reveals an optional exit.
        button.isHidden = !(point.x >= bounds.maxX-300 && point.y <= bounds.minY+80)
        idleTimer?.invalidate()
        let timer=Timer(timeInterval:Self.idleDelay,repeats:false){[weak self] _ in
            Task{@MainActor in
                guard let self,self.interactionActive,let window=self.window,window.frame.contains(NSEvent.mouseLocation) else{return}
                self.button.isHidden=true
            }
        }
        idleTimer=timer;RunLoop.main.add(timer,forMode:.common)
    }
    override func mouseEntered(with event:NSEvent){pointerMoved(convert(event.locationInWindow,from:nil))}
    override func mouseMoved(with event:NSEvent){pointerMoved(convert(event.locationInWindow,from:nil))}
    override func mouseExited(with event:NSEvent){idleTimer?.invalidate();idleTimer=nil;button.isHidden=true;onPointerActivity()}
    override func mouseDown(with event:NSEvent){if event.clickCount>=2 {exit()} else {pointerMoved(convert(event.locationInWindow,from:nil))}}
    var hasIdleExitHidden:Bool {button.isHidden}

    @objc private func stop(){exit()}
}
@MainActor final class NativeOverlay:OverlayHost {
    private var panels:[ShieldPanel]=[]
    private var pointerTimer:Timer?
    private var lastPointer:NSPoint?
    private var lastPointerMove:TimeInterval=0
    private var pointerWasInside=false
    private var ownsCursorHide=false
    var shortcutLabel:String=stopKeyLabel
    static let shieldLevel = NSWindow.Level(rawValue:NSWindow.Level.mainMenu.rawValue + 1)
    static var shieldBehavior:NSWindow.CollectionBehavior {
        var value:NSWindow.CollectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
        if #available(macOS 14.0, *) {value.insert(.canJoinAllApplications)}
        return value
    }
    private let previewOnly:Bool
    init(previewOnly:Bool=false){self.previewOnly=previewOnly}
    static func displays()->[DisplayArea]{NSScreen.screens.compactMap {screen in
        guard let n=screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else{return nil}
        // The full display frame includes the Dock, menu bar, and notch-adjacent pixels.
        return DisplayArea(id:n.uint32Value,frame:screen.frame)
    }}
    func show(_ plan:SessionPlan,exit:@escaping ()->Void)->Bool {
        hide()
        guard plan.areas.allSatisfy({area in Self.displays().contains(area)}) else{return false}
        for area in plan.areas {
            let p=ShieldPanel(contentRect:area.frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
            p.isReleasedWhenClosed=false;p.isOpaque=plan.mode == .black;p.backgroundColor = .clear;p.hasShadow=false
            p.level = Self.shieldLevel // public window level just above ordinary menu and Dock; never screenSaver
            p.collectionBehavior = Self.shieldBehavior
            p.animationBehavior = .none
            p.hidesOnDeactivate=false;p.isMovable=false;p.ignoresMouseEvents=false;p.acceptsMouseMovedEvents=true
            let view=ShieldView(frame:CGRect(origin:.zero,size:area.frame.size),mode:plan.mode,opacity:plan.opacity,shortcutLabel:shortcutLabel,exit:exit);view.onPointerActivity={[weak self] in self?.pointerActivity()};p.contentView=view
            p.setFrame(area.frame,display:false)
            panels.append(p)
        }
        if !previewOnly {for p in panels {p.orderFrontRegardless();(p.contentView as? ShieldView)?.beginPointerTracking()};startPointerMonitor()}
        return !panels.isEmpty
    }
    private func startPointerMonitor(){
        pointerTimer?.invalidate();lastPointer=nil;lastPointerMove=ProcessInfo.processInfo.systemUptime;pointerWasInside=false
        let timer=Timer(timeInterval:0.10,repeats:true){[weak self] _ in Task{@MainActor in self?.checkPointer()}}
        pointerTimer=timer;RunLoop.main.add(timer,forMode:.common);checkPointer()
    }
    private func setCursorHidden(_ hidden:Bool){
        guard !previewOnly,hidden != ownsCursorHide else{return}
        if hidden{NSCursor.hide();ownsCursorHide=true}
        else{NSCursor.unhide();ownsCursorHide=false}
    }
    private func pointerActivity(){
        guard !previewOnly,!panels.isEmpty else{return}
        lastPointerMove=ProcessInfo.processInfo.systemUptime;lastPointer=NSEvent.mouseLocation
        setCursorHidden(false)
    }
    private func checkPointer(){
        guard !panels.isEmpty,!previewOnly else{return}
        let location=NSEvent.mouseLocation,now=ProcessInfo.processInfo.systemUptime
        // The panel may report invisible during a system Space transition; selected display geometry remains valid.
        let inside=panels.contains{$0.frame.contains(location)}
        if inside {
            if !pointerWasInside || lastPointer != location {lastPointerMove=now;setCursorHidden(false)}
            else if now-lastPointerMove>=ShieldView.idleDelay {setCursorHidden(true)}
        } else {setCursorHidden(false)}
        pointerWasInside=inside;lastPointer=location
    }
    func refreshAfterSpaceChange(){
        guard !previewOnly,!panels.isEmpty else{return}
        // Reassert only our existing ordinary window level, never activate another app or cover OS security surfaces.
        setCursorHidden(false);lastPointer=nil;pointerWasInside=false;lastPointerMove=ProcessInfo.processInfo.systemUptime
        for panel in panels {panel.orderFrontRegardless()}
        checkPointer()
    }
    func hide(){pointerTimer?.invalidate();pointerTimer=nil;setCursorHidden(false);pointerWasInside=false;lastPointer=nil;for p in panels {if !previewOnly {(p.contentView as? ShieldView)?.endPointerTracking()};p.orderOut(nil);p.close()};panels.removeAll()}
    var count:Int{panels.count}
    func matches(_ plan:SessionPlan)->Bool { panels.count == plan.areas.count && zip(panels,plan.areas).allSatisfy { panel,area in panel.frame == area.frame && panel.level == Self.shieldLevel && panel.collectionBehavior.contains(.canJoinAllSpaces) && panel.collectionBehavior.contains(.fullScreenAuxiliary) && panel.collectionBehavior.contains(.stationary) && panel.animationBehavior == .none && !panel.hidesOnDeactivate && (panel.contentView as? ShieldView)?.hasIdleExitHidden == true && !panel.isVisible } }
}
