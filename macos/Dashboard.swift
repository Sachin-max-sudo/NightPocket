import SwiftUI
import AppKit

@MainActor final class DashboardState:ObservableObject {
    private let prefs:UserDefaults?
    private let persistEnabled:Bool
    private var initialized=false
    private struct DurablePreferences:Codable { var shortcut:String;var showDockIcon:Bool;var minutes:Int }
    private static var durableURL:URL? {FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first?.appendingPathComponent("NightPocket",isDirectory:true).appendingPathComponent("preferences.json")}
    private func saveDurable(){
        guard initialized,persistEnabled,let url=Self.durableURL else{return}
        do {try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
            try JSONEncoder().encode(DurablePreferences(shortcut:shortcut.rawValue,showDockIcon:showDockIcon,minutes:minutes)).write(to:url,options:[.atomic])
        }catch{NSLog("KeepMoon could not save appearance/duration/shortcut settings.")}
    }
    @Published var mode:ShieldMode = .black {didSet{prefs?.set(mode.rawValue,forKey:"mode")}}
    @Published var allDisplays=true {didSet{prefs?.set(allDisplays,forKey:"allDisplays")}}
    @Published var displayID:UInt32?=nil
    @Published var opacity=0.78 {didSet{prefs?.set(opacity,forKey:"opacity")}}
    @Published var minutes=1 {didSet{prefs?.set(minutes,forKey:"minutes");saveDurable()}}
    @Published var showCustomDuration=false
    @Published var showSettings=false
    @Published var customHours=2
    @Published var customMinutes=0
    var customDurationValue:Int?{guard (0...24).contains(customHours),(0...59).contains(customMinutes) else{return nil};let value=customHours*60+customMinutes;return (1...1440).contains(value) ? value : nil}
    var durationOptions:[Int]{Array(Set([0,1,5,15,30,60,120,240,480,720,1440,minutes])).sorted()}
    func durationLabel(_ n:Int)->String{if n==0{return t("Manual (until exit)","मैनुअल (स्वयं बंद करें)")};return n<60 ? "\(n) min" : n%60==0 ? "\(n/60) hr" : "\(n/60) hr \(n%60) min"}
    @Published var keepAwake=false {didSet{prefs?.set(keepAwake,forKey:"keepAwake")}}
    @Published var standaloneAwake=false
    @Published var showDockIcon=false {didSet{prefs?.set(showDockIcon,forKey:"showDockIcon");saveDurable()}}
    var onDockIcon:(Bool)->Void={_ in}
    var onToggleAwake:(Bool)->Void={_ in}
    var onClosedLidSetup:()->Void={}
    var onChooseDuration:()->Void={}
    var onCheckUpdates:()->Void={};var onOpenUpdate:()->Void={}
    @Published var updateChecking=false;@Published var updateAvailable=false;@Published var updateStatus=""
    @Published var lastLidResult="" {didSet{prefs?.set(lastLidResult,forKey:"lastLidResult")}}
    @Published var lidTrialActive=false
    @Published var lidRemaining:TimeInterval=0
    @Published var lidDuration:TimeInterval=0
    @Published var lidArmed=false
    var lidChecked:Bool {lidArmed || lidTrialActive}
    @Published var hindi=false {didSet{prefs?.set(hindi,forKey:"hindi")}}
    init(persist:Bool=true){
        persistEnabled=persist
        prefs=persist ? UserDefaults(suiteName:"in.nightpocket.macos.beta") : nil
        if let v=prefs?.string(forKey:"mode"),let choice=ShieldMode(rawValue:v){mode=choice}
        if let v=prefs?.object(forKey:"allDisplays") as? Bool{allDisplays=v}
        if let v=prefs?.object(forKey:"opacity") as? Double,v.isFinite{opacity=min(0.9,max(0.15,v))}
        if let v=prefs?.object(forKey:"minutes") as? Int,(0...1440).contains(v){minutes=v}
        keepAwake=prefs?.bool(forKey:"keepAwake") ?? false;hindi=prefs?.bool(forKey:"hindi") ?? false
        lastLidResult=prefs?.string(forKey:"lastLidResult") ?? ""
        showDockIcon=prefs?.bool(forKey:"showDockIcon") ?? false
        if let v=prefs?.string(forKey:"exitShortcut"),let choice=ExitShortcut(rawValue:v){shortcut=choice;shortcutDraft=choice}
        if persist,let url=Self.durableURL,let data=try? Data(contentsOf:url),let value=try? JSONDecoder().decode(DurablePreferences.self,from:data){
            if let choice=ExitShortcut(rawValue:value.shortcut){shortcut=choice;shortcutDraft=choice}
            showDockIcon=value.showDockIcon;if (0...1440).contains(value.minutes){minutes=value.minutes}
        }
        initialized=true;saveDurable()
    }
    @Published var shortcut:ExitShortcut = .n {didSet{prefs?.set(shortcut.rawValue,forKey:"exitShortcut");saveDurable()}}
    @Published var shortcutDraft:ExitShortcut = .n
    @Published var recordingShortcut=false
    @Published var shortcutCandidate:ExitShortcut?
    private var shortcutMonitor:Any?
    private var shortcutTimeout:Timer?
    func beginShortcutCapture(){
        guard !active else{return}
        cancelShortcutCapture()
        recordingShortcut=true
        status=t("Press your desired combination now. Esc cancels.","अपना शॉर्टकट दबाएँ। Esc से रद्द करें।")
        shortcutMonitor=NSEvent.addLocalMonitorForEvents(matching:.keyDown){[weak self] event in
            guard let self,self.recordingShortcut else{return event}
            guard NSApp.isActive,NSApp.keyWindow != nil else{self.cancelShortcutCapture();return event}
            if event.keyCode==53 && event.modifierFlags.intersection([.control,.option,.command,.shift]).isEmpty {self.cancelShortcutCapture();return nil}
            if event.isARepeat{return nil}
            if let value=ExitShortcut.fromKeyEvent(code:event.keyCode,flags:event.modifierFlags){self.showShortcutCandidate(value)}
            else{self.status=self.t("Use a supported key with at least two modifiers including Ctrl or Cmd.","Ctrl या Cmd सहित दो modifier और एक key दबाएँ।")}
            return nil
        }
        guard shortcutMonitor != nil else{recordingShortcut=false;status="Shortcut capture unavailable.";return}
        let timer=Timer(timeInterval:15,repeats:false){[weak self] _ in Task{@MainActor in self?.cancelShortcutCapture()}}
        shortcutTimeout=timer;RunLoop.main.add(timer,forMode:.common)
    }
    private func stopShortcutCapture(){
        if let monitor=shortcutMonitor{NSEvent.removeMonitor(monitor);shortcutMonitor=nil}
        shortcutTimeout?.invalidate();shortcutTimeout=nil;recordingShortcut=false
    }
    func showShortcutCandidate(_ value:ExitShortcut){
        guard recordingShortcut else{return}
        stopShortcutCapture();shortcutCandidate=value
        status=t("Review the captured shortcut, then choose Yes, Save.","शॉर्टकट देखें, फिर Yes, Save दबाएँ।")
    }
    func cancelShortcutCapture(){
        let pending=recordingShortcut || shortcutCandidate != nil
        stopShortcutCapture();shortcutCandidate=nil
        if pending{status=t("Shortcut unchanged · ","शॉर्टकट नहीं बदला · ")+shortcut.label}
    }
    func saveShortcutCandidate(){
        guard !active,let candidate=shortcutCandidate else{return}
        shortcutCandidate=nil;onApplyShortcut(candidate)
    }
    var onApplyShortcut:(ExitShortcut)->Void={_ in}
    @Published var displays:[DisplayArea]=[];@Published var active=false;@Published var remaining:TimeInterval=0;@Published var status="Ready";@Published var shortcutReady=false
    @Published var report:String="Not tested";@Published var showReport=false
    var onStart:()->Void={};var onStop:()->Void={};var onRetry:()->Void={};var onRefresh:()->Void={}
    var settings:ShieldSettings{ShieldSettings(mode:mode,allDisplays:allDisplays,displayID:displayID,visualOpacity:opacity,duration:TimeInterval(minutes*60),keepAwake:keepAwake,manual:minutes==0)}
    func t(_ en:String,_ hi:String)->String{hindi ? hi : en}
    func copyReport(){let text="KeepMoon macOS compatibility report\nMode: \(mode.rawValue)\nDisplays: \(allDisplays ? "all" : "selected")\nPrevent display sleep: \(keepAwake)\nLast Closed-Lid result: \(lastLidResult)\nManual observations: \(report)\nNo hardware-off claim.";NSPasteboard.general.clearContents();NSPasteboard.general.setString(text,forType:.string);status=t("Report copied (not sent)","रिपोर्ट कॉपी हुई (भेजी नहीं गई)")}
    func openNotifications(){if let url=URL(string:"x-apple.systempreferences:com.apple.Notifications-Settings.extension"){NSWorkspace.shared.open(url)}}
}

private let orbitBlue = Color(red:0.46,green:0.68,blue:0.88)
private let orbitInk = Color(red:0.045,green:0.075,blue:0.12)
private let orbitMuted = Color(red:0.66,green:0.74,blue:0.84)

private struct OrbitPanel: ViewModifier {
    func body(content:Content)->some View {
        content.background(
            RoundedRectangle(cornerRadius:16).fill(
                LinearGradient(colors:[Color(red:0.13,green:0.19,blue:0.27),Color(red:0.075,green:0.12,blue:0.18)],startPoint:.topLeading,endPoint:.bottomTrailing)
            ).overlay(RoundedRectangle(cornerRadius:16).strokeBorder(LinearGradient(colors:[orbitBlue.opacity(0.35),.white.opacity(0.06)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1))
            .shadow(color:.black.opacity(0.24),radius:9,y:5)
        )
    }
}
private struct OrbitButton:ButtonStyle {
    let primary:Bool
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration)->some View {
        configuration.label
            .font(.system(size:13,weight:.semibold))
            .foregroundStyle(Color.white.opacity(enabled ? 0.98:0.42))
            .padding(.horizontal,12).frame(minHeight:43)
            .background(RoundedRectangle(cornerRadius:12).fill(LinearGradient(colors:primary ? [Color(red:0.34,green:0.53,blue:0.73),Color(red:0.17,green:0.30,blue:0.46)] : [Color(red:0.19,green:0.26,blue:0.35),Color(red:0.09,green:0.14,blue:0.21)],startPoint:.top,endPoint:.bottom)))
            .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(LinearGradient(colors:[orbitBlue.opacity(primary ? 0.8:0.35),.white.opacity(0.1)],startPoint:.top,endPoint:.bottom),lineWidth:1))
            .shadow(color:.black.opacity(0.35),radius:4,y:3)
            .opacity(configuration.isPressed ? 0.75:1)
    }
}
struct Dashboard:View {
    @ObservedObject var s:DashboardState
    private var timedSession: Bool {s.active || s.lidTrialActive}
    private var seconds: TimeInterval {s.active ? s.remaining:s.lidRemaining}
    private var total: TimeInterval {s.lidTrialActive && s.lidDuration>0 ? s.lidDuration:Double(s.minutes*60)}
    private var countdown:String {
        guard timedSession else{return s.durationLabel(s.minutes)}
        if s.active && s.minutes==0{return s.t("Manual","मैनुअल")}
        let n=max(0,Int(ceil(seconds)))
        return n>=3600 ? String(format:"%d:%02d:%02d",n/3600,(n%3600)/60,n%60):String(format:"%02d:%02d",n/60,n%60)
    }
    private var progress:Double {
        guard timedSession,total>0 else{return timedSession ? 1:0}
        return max(0,min(1,seconds/total))
    }
    private func powerRow(_ label:String,_ symbol:String,_ bind:Binding<Bool>)->some View {
        HStack { Label(label,systemImage:symbol).font(.system(size:14,weight:.medium)); Spacer(); Toggle(label,isOn:bind).labelsHidden().accessibilityLabel(label).toggleStyle(.switch).tint(orbitBlue) }.padding(.horizontal,12).padding(.vertical,9).modifier(OrbitPanel())
    }
    private var orbitRing: some View {
        ZStack {
            Circle().fill(RadialGradient(colors:[Color(red:0.14,green:0.23,blue:0.35),orbitInk],center:.top,startRadius:5,endRadius:117)).shadow(color:.black.opacity(0.55),radius:14,y:6)
            Circle().strokeBorder(.white.opacity(0.15),lineWidth:1).padding(-6)
            Circle().strokeBorder(LinearGradient(colors:[Color(red:0.76,green:0.84,blue:0.93).opacity(0.72),orbitBlue.opacity(0.24),orbitBlue.opacity(0.56)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:9)
            if timedSession {
                Circle().trim(from:0,to:progress).stroke(AngularGradient(colors:[orbitBlue,Color(red:0.74,green:0.85,blue:0.96),orbitBlue],center:.center),style:StrokeStyle(lineWidth:9,lineCap:.round)).rotationEffect(.degrees(-90)).padding(4.5)
            }
            VStack(spacing:6){
                Image(nsImage:KeepMoonGlyph.image(size:48)).renderingMode(.template).resizable().frame(width:48,height:48).foregroundStyle(LinearGradient(colors:[.white,orbitBlue],startPoint:.topLeading,endPoint:.bottomTrailing)).shadow(color:orbitBlue.opacity(0.3),radius:8)
                Text(s.active ? s.t("Active","चालू") : s.lidTrialActive ? s.t("Lid active","Lid चालू") : s.t("Ready","तैयार")).font(.system(size:26,weight:.semibold))
                Text(countdown).font(.system(size:15,weight:.medium,design:.monospaced)).padding(.horizontal,13).padding(.vertical,6).background(.white.opacity(0.08),in:Capsule()).overlay(Capsule().strokeBorder(.white.opacity(0.15),lineWidth:1))
            }
        }.frame(width:184,height:184).accessibilityElement(children:.combine)
    }
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:12){
                HStack{
                    Image(nsImage:KeepMoonGlyph.image(size:25)).renderingMode(.template).resizable().frame(width:25,height:25).foregroundStyle(orbitBlue)
                    Text("KeepMoon").font(.system(size:23,weight:.semibold))
                    Spacer()
                    HStack(spacing:0){Button("EN"){s.hindi=false}.padding(6).background(s.hindi ? Color.clear:orbitBlue.opacity(0.38),in:RoundedRectangle(cornerRadius:5));Button("हिंदी"){s.hindi=true}.padding(6).background(s.hindi ? orbitBlue.opacity(0.38):Color.clear,in:RoundedRectangle(cornerRadius:5))}.buttonStyle(.plain).font(.caption.bold()).padding(2).background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:7))
                }
                orbitRing.frame(maxWidth:.infinity).padding(.vertical,5)
                VStack(spacing:8) {
                    powerRow(s.t("Keep Mac Awake","Mac जागता रखें"),"laptopcomputer",Binding(get:{s.standaloneAwake},set:{s.onToggleAwake($0)}))
                    powerRow(s.t("Closed-Lid Awake","बंद Lid में Mac जागता रखें"),"laptopcomputer.and.arrow.down",Binding(get:{s.lidChecked},set:{_ in s.onClosedLidSetup()})).id(s.lidChecked)
                    HStack(spacing:8) {
                        Button(action:s.onClosedLidSetup){Label(s.t("Linked / Single","Linked / Single"),systemImage:"link").frame(maxWidth:.infinity)}.buttonStyle(OrbitButton(primary:s.lidChecked))
                        Picker("",selection:$s.mode){Text(s.t("Black","काली")).tag(ShieldMode.black);Text(s.t("Dim","मद्धम")).tag(ShieldMode.dim)}.labelsHidden().pickerStyle(.segmented).accessibilityLabel(s.t("Screen mode","स्क्रीन मोड")).disabled(s.active)
                    }
                    Button(action:s.onChooseDuration) {
                        HStack {
                            Image(systemName:"clock").foregroundStyle(orbitBlue)
                            Text(s.t("Timer","टाइमर"))
                            Spacer()
                            Text(s.durationLabel(s.minutes))
                            Image(systemName:"chevron.down").font(.caption)
                        }.frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
                    }.buttonStyle(OrbitButton(primary:false)).accessibilityLabel(s.t("Timer","टाइमर")).accessibilityValue(s.durationLabel(s.minutes)).disabled(s.active)
                    if s.showCustomDuration {
                        VStack(alignment:.leading,spacing:8){
                            Text(s.t("Custom duration (up to 24 hours)","कस्टम अवधि (24 घंटे तक)")).font(.caption.bold()).foregroundStyle(orbitMuted)
                            HStack{Text(s.t("Hours","घंटे"));TextField("0",value:$s.customHours,formatter:NumberFormatter()).frame(width:55);Text(s.t("Minutes","मिनट"));TextField("0",value:$s.customMinutes,formatter:NumberFormatter()).frame(width:55)}
                            HStack{Button(s.t("Apply duration","अवधि लागू करें")){if let value=s.customDurationValue{s.minutes=value;s.showCustomDuration=false}}.disabled(s.customDurationValue==nil);Button(s.t("Cancel","रद्द करें")){s.showCustomDuration=false}}
                        }.frame(maxWidth:.infinity,alignment:.leading).padding(12).modifier(OrbitPanel()).disabled(s.active)
                    }
                }.padding(10).modifier(OrbitPanel())
                HStack(spacing:8){
                    Button(action:s.active ? s.onStop : s.onStart){Label(s.active ? s.t("Stop & restore","बंद करें") : s.t("Start","शुरू करें"),systemImage:s.active ? "stop.fill":"play.fill").frame(maxWidth:.infinity)}.buttonStyle(OrbitButton(primary:true)).disabled((!s.active && !s.shortcutReady) || s.recordingShortcut || s.shortcutCandidate != nil)
                    Button(action:s.onCheckUpdates){Label(s.updateChecking ? s.t("Checking…","जाँच…") : s.t("Check for Updates","अपडेट जाँचें"),systemImage:"arrow.clockwise").frame(maxWidth:.infinity)}.buttonStyle(OrbitButton(primary:false)).disabled(s.updateChecking || s.active || s.lidTrialActive).help(s.t("Check for Updates","अपडेट जाँचें")).accessibilityLabel(s.t("Check for Updates","अपडेट जाँचें"))
                    Button(action:{s.showSettings.toggle()}){Label(s.t("Settings","सेटिंग्स"),systemImage:"gearshape").frame(maxWidth:.infinity)}.buttonStyle(OrbitButton(primary:s.showSettings))
                }
                if !s.shortcutReady {Button(s.t("Retry shortcut","शॉर्टकट जाँचें"),action:s.onRetry)}
                HStack(alignment:.top,spacing:7){Circle().fill(timedSession ? Color.green:orbitBlue).frame(width:7,height:7).padding(.top,4);Text(s.status).font(.caption).foregroundStyle(orbitMuted)}
                if !s.lastLidResult.isEmpty && !s.lidTrialActive {Text(s.t("Last Closed-Lid result: ","पिछला Closed-Lid परिणाम: ")+s.lastLidResult).font(.caption).foregroundStyle(orbitMuted)}
                if !s.updateStatus.isEmpty {Text(s.updateStatus).font(.caption).foregroundStyle(orbitMuted)}
                if s.updateAvailable {Button(s.t("Open GitHub Release","GitHub रिलीज़ खोलें"),action:s.onOpenUpdate).disabled(s.active || s.lidTrialActive)}
                Text(s.t("Emergency exit: ","इमरजेंसी एग्जिट: ")+s.shortcut.label).font(.caption2).foregroundStyle(orbitMuted)
                if s.showSettings {
            VStack(alignment:.leading,spacing:10){
                Text(s.t("DISPLAY", "डिस्प्ले")).font(.caption.bold()).foregroundStyle(.secondary)
                if s.mode == .dim {HStack{Text(s.t("Visual dim", "दृश्य डिम"));Slider(value:$s.opacity,in:0.15...0.90);Text("\(Int(s.opacity*100))%")}}
                Toggle(s.t("Cover all displays", "सभी स्क्रीन ढकें"),isOn:$s.allDisplays)
                if !s.allDisplays {Picker(s.t("Display", "स्क्रीन"),selection:$s.displayID){ForEach(Array(s.displays.enumerated()),id:\.element.id){i,d in Text("Display \(i+1) · \(Int(d.frame.width)) × \(Int(d.frame.height))").tag(Optional(d.id))}}}
                Toggle(s.t("Keep screen & Mac awake during shield", "शील्ड के दौरान स्क्रीन और Mac जागते रखें"),isOn:$s.keepAwake)
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).modifier(OrbitPanel()).disabled(s.active)
            VStack(alignment:.leading,spacing:8){
                Text(s.t("APPEARANCE","ऐप का स्वरूप")).font(.caption.bold()).foregroundStyle(.secondary)
                Toggle(s.t("Keep Dock icon when closed","बंद विंडो में भी Dock आइकन"),isOn:Binding(get:{s.showDockIcon},set:{s.onDockIcon($0)}))
                Text(s.t("Off by default: KeepMoon stays in the menu bar when its main window is closed. Open it from the moon icon or choose Quit to stop it.","डिफ़ॉल्ट बंद: विंडो बंद होने पर भी KeepMoon मेनू बार में रहेगा। चाँद वाले आइकन से खोलें या Quit करें।")).font(.caption).foregroundStyle(.secondary)
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).modifier(OrbitPanel())
            VStack(alignment:.leading,spacing:8){
                Text(s.t("SHORTCUT SETTINGS","शॉर्टकट सेटिंग्स")).font(.caption.bold()).foregroundStyle(.secondary)
                HStack{Picker(s.t("Emergency exit","इमरजेंसी एग्जिट"),selection:$s.shortcutDraft){ForEach(ExitShortcut.options(including:s.shortcut)){choice in Text(choice.label).tag(choice)}}
                    Button(s.t("Apply","लागू करें")){s.onApplyShortcut(s.shortcutDraft)}.disabled((s.shortcutDraft == s.shortcut && s.shortcutReady) || s.recordingShortcut || s.shortcutCandidate != nil)}
                Text(s.t("Current: ","वर्तमान: ")+s.shortcut.label).font(.caption).foregroundStyle(.secondary)
                if s.recordingShortcut {
                    HStack{Text(s.t("Press your shortcut…","अपना शॉर्टकट दबाएँ…")).font(.caption).foregroundStyle(.cyan);Spacer();Button(s.t("Cancel","रद्द करें")){s.cancelShortcutCapture()}}
                } else if let value=s.shortcutCandidate {
                    VStack(alignment:.leading,spacing:7){
                        Text(s.t("New shortcut: ","नया शॉर्टकट: ")+value.label).font(.headline)
                        HStack{Button(s.t("Yes, Save","हाँ, Save")){s.saveShortcutCandidate()}.buttonStyle(.borderedProminent)
                            Button(s.t("Cancel","रद्द करें")){s.cancelShortcutCapture()}}
                    }
                } else {
                    Button(s.t("Record Custom Shortcut","कस्टम शॉर्टकट रिकॉर्ड करें")){s.beginShortcutCapture()}
                }
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).modifier(OrbitPanel()).disabled(s.active)
            VStack(alignment:.leading,spacing:7){Label(s.t("Always an exit", "बाहर निकलने का तरीका"),systemImage:"shield.lefthalf.filled").font(.headline);Text(s.t("Double-click the shield, move to the bottom-right corner for Exit, or \(s.shortcut.label). The timer, system sleep and locking your Mac also end it. Display-only sleep normally ends the shield; during a confirmed lid trial it can restore the same shield on wake.","डबल-क्लिक, नीचे-दाएँ कोने में Exit या \(s.shortcut.label) दबाएँ। टाइमर, सिस्टम स्लीप और Mac लॉक होने पर शील्ड बंद होगी। Lid trial में केवल डिस्प्ले बदलने पर वही शील्ड वापस आएगी।")).font(.subheadline);Text(s.t("Visual cover only: LCD backlight may remain on; macOS system/security surfaces and notifications remain accessible.","यह केवल विजुअल कवर है: LCD बैकलाइट चालू रह सकती है; macOS सिस्टम और सिक्योरिटी स्क्रीन उपलब्ध रहेंगी।")).font(.caption).foregroundStyle(.secondary)}.padding(15).frame(maxWidth:.infinity,alignment:.leading).modifier(OrbitPanel())
            HStack{Button(action:s.openNotifications){Label(s.t("Notifications", "नोटिफिकेशन"),systemImage:"bell").padding(9).frame(maxWidth:.infinity).background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:8))};Button(action:{s.showReport.toggle()}){Label(s.t("Test report", "टेस्ट रिपोर्ट"),systemImage:"checklist").padding(9).frame(maxWidth:.infinity).background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:8))}}.buttonStyle(.plain)
            if s.showReport {VStack(alignment:.leading){Text(s.t("Record manual observations (no automatic upload):", "अपने टेस्ट के परिणाम लिखें (ऑटो अपलोड नहीं):")).font(.caption);TextEditor(text:$s.report).frame(height:70).border(.secondary.opacity(0.3));Button(s.t("Copy report", "रिपोर्ट कॉपी करें"),action:s.copyReport)}}

                    Text(s.t("POWER","पावर")).font(.caption.bold()).foregroundStyle(orbitMuted)
                    Text(s.t("While KeepMoon is open, Keep Mac Awake prevents automatic idle system sleep; the display may still sleep. Quitting and forced system sleep release it.","KeepMoon खुला होने पर ऑटोमेटिक सिस्टम स्लीप रोकता है। डिस्प्ले सो सकता है। ऐप बंद होने या सिस्टम स्लीप पर बंद होगा।")).font(.caption).foregroundStyle(orbitMuted)
                    Text(s.t("Linked: with Black Screen. Single: without Black Screen. Battery sessions up to 30 min, AC up to 120 min.","Linked: Black Screen के साथ। Single: Black Screen के बिना। बैटरी पर 30 मिनट, चार्जर पर 120 मिनट तक।")).font(.caption).foregroundStyle(orbitMuted)
                    Text(s.t("Manual GitHub check only. No automatic download or install.","केवल मैनुअल GitHub जाँच। ऑटो डाउनलोड या इंस्टॉल नहीं।")).font(.caption2).foregroundStyle(orbitMuted)
                }
                Text("0.2.24 Release Candidate · No Accessibility or screen-recording permission").font(.caption2).foregroundStyle(orbitMuted)
            }.padding(19)
        }.frame(minWidth:430,idealWidth:470,minHeight:560,idealHeight:650)
            .background(RadialGradient(colors:[Color(red:0.11,green:0.18,blue:0.28),orbitInk],center:.top,startRadius:5,endRadius:420))
            .environment(\.colorScheme,.dark)
    }
}
