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
        }catch{NSLog("NightPocket could not save appearance/duration/shortcut settings.")}
    }
    @Published var mode:ShieldMode = .black {didSet{prefs?.set(mode.rawValue,forKey:"mode")}}
    @Published var allDisplays=true {didSet{prefs?.set(allDisplays,forKey:"allDisplays")}}
    @Published var displayID:UInt32?=nil
    @Published var opacity=0.78 {didSet{prefs?.set(opacity,forKey:"opacity")}}
    @Published var minutes=1 {didSet{prefs?.set(minutes,forKey:"minutes");saveDurable()}}
    @Published var showCustomDuration=false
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
    var onCheckUpdates:()->Void={};var onOpenUpdate:()->Void={}
    @Published var updateChecking=false;@Published var updateAvailable=false;@Published var updateStatus=""
    @Published var lidTrialActive=false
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
    func copyReport(){let text="NightPocket macOS compatibility report\nMode: \(mode.rawValue)\nDisplays: \(allDisplays ? "all" : "selected")\nPrevent display sleep: \(keepAwake)\nManual observations: \(report)\nNo hardware-off claim.";NSPasteboard.general.clearContents();NSPasteboard.general.setString(text,forType:.string);status=t("Report copied (not sent)","रिपोर्ट कॉपी हुई (भेजी नहीं गई)")}
    func openNotifications(){if let url=URL(string:"x-apple.systempreferences:com.apple.Notifications-Settings.extension"){NSWorkspace.shared.open(url)}}
}
struct Dashboard:View {
    @ObservedObject var s:DashboardState
    private var countdown:String{if s.minutes==0{return s.t("Manual","मैनुअल")};let n=Int(ceil(s.remaining));return String(format:"%02d:%02d",n/60,n%60)}
    var body:some View {
        ScrollView {VStack(alignment:.leading,spacing:14) {
            ZStack(alignment:.bottomLeading){RoundedRectangle(cornerRadius:18).fill(LinearGradient(colors:[Color(red:0.075,green:0.15,blue:0.28),Color(red:0.025,green:0.03,blue:0.075)],startPoint:.topLeading,endPoint:.bottomTrailing));
                VStack(alignment:.leading,spacing:7){HStack{Image(systemName:"moon.stars.fill").font(.system(size:34)).foregroundStyle(Color(red:0.63,green:0.99,blue:0.91));Spacer();Text("macOS · BETA").font(.caption.monospaced().bold()).foregroundStyle(.white.opacity(0.62))};Text("NightPocket").font(.system(size:31,weight:.bold,design:.rounded)).foregroundStyle(.white);Text(s.t("A quiet screen, while your media keeps playing where supported.","स्क्रीन शांत रखें, मीडिया समर्थित होने पर चलता रहे।")).font(.subheadline).foregroundStyle(.white.opacity(0.76))}.padding(20)
            }.frame(height:155)
            HStack{Circle().fill(s.active ? Color.green : Color.blue.opacity(0.8)).frame(width:8,height:8);Text(s.active ? s.t("Shield active", "शील्ड चालू")+" · "+countdown : s.t("Ready to start", "शुरू करने के लिए तैयार")).font(.headline);Spacer();HStack(spacing:0){Button("EN"){s.hindi=false}.padding(6).background(s.hindi ? Color.clear:Color.blue.opacity(0.65),in:RoundedRectangle(cornerRadius:5));Button("हिंदी"){s.hindi=true}.padding(6).background(s.hindi ? Color.blue.opacity(0.65):Color.clear,in:RoundedRectangle(cornerRadius:5))}.buttonStyle(.plain).font(.caption.bold()).padding(2).background(Color.white.opacity(0.09),in:RoundedRectangle(cornerRadius:7))}
            VStack(alignment:.leading,spacing:10){
                Text(s.t("DISPLAY", "डिस्प्ले")).font(.caption.bold()).foregroundStyle(.secondary)
                Picker(s.t("Screen mode", "स्क्रीन मोड"),selection:$s.mode){Text(s.t("Black", "काली स्क्रीन")).tag(ShieldMode.black);Text(s.t("Dim", "मद्धम")).tag(ShieldMode.dim)}.pickerStyle(.segmented)
                if s.mode == .dim {HStack{Text(s.t("Visual dim", "दृश्य डिम"));Slider(value:$s.opacity,in:0.15...0.90);Text("\(Int(s.opacity*100))%")}}
                Toggle(s.t("Cover all displays", "सभी स्क्रीन ढकें"),isOn:$s.allDisplays)
                if !s.allDisplays {Picker(s.t("Display", "स्क्रीन"),selection:$s.displayID){ForEach(Array(s.displays.enumerated()),id:\.element.id){i,d in Text("Display \(i+1) · \(Int(d.frame.width)) × \(Int(d.frame.height))").tag(Optional(d.id))}}}
                Toggle(s.t("Keep screen & Mac awake during shield", "शील्ड के दौरान स्क्रीन और Mac जागते रखें"),isOn:$s.keepAwake)
                Picker(s.t("Auto-exit timer", "ऑटो-एग्जिट टाइमर"),selection:$s.minutes){ForEach(s.durationOptions,id:\.self){Text(s.durationLabel($0)).tag($0)}}
                DisclosureGroup(s.t("Custom duration (up to 24 hours)","कस्टम अवधि (24 घंटे तक)"),isExpanded:$s.showCustomDuration){
                    HStack{Text(s.t("Hours","घंटे"));TextField("0",value:$s.customHours,formatter:NumberFormatter()).frame(width:55);Text(s.t("Minutes","मिनट"));TextField("0",value:$s.customMinutes,formatter:NumberFormatter()).frame(width:55)}
                    Button(s.t("Apply duration","अवधि लागू करें")){if let value=s.customDurationValue{s.minutes=value;s.showCustomDuration=false}}.disabled(s.customDurationValue==nil)
                }
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.11,green:0.15,blue:0.22),in:RoundedRectangle(cornerRadius:13)).disabled(s.active)
            VStack(alignment:.leading,spacing:8){
                Text(s.t("APPEARANCE","ऐप का स्वरूप")).font(.caption.bold()).foregroundStyle(.secondary)
                Toggle(s.t("Keep Dock icon when closed","बंद विंडो में भी Dock आइकन"),isOn:Binding(get:{s.showDockIcon},set:{s.onDockIcon($0)}))
                Text(s.t("Off by default: NightPocket stays in the menu bar when its main window is closed. Open it from the moon icon or choose Quit to stop it.","डिफ़ॉल्ट बंद: विंडो बंद होने पर भी NightPocket मेनू बार में रहेगा। चाँद वाले आइकन से खोलें या Quit करें।")).font(.caption).foregroundStyle(.secondary)
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.11,green:0.15,blue:0.22),in:RoundedRectangle(cornerRadius:13))
            VStack(alignment:.leading,spacing:8){
                Text(s.t("POWER","पावर")).font(.caption.bold()).foregroundStyle(.secondary)
                Toggle(s.t("Keep Mac Awake (allow display sleep)","Mac जागता रखें (डिस्प्ले बंद हो सकता है)"),isOn:Binding(get:{s.standaloneAwake},set:{s.onToggleAwake($0)}))
                Text(s.t("While NightPocket is open, prevents automatic idle system sleep, even outside Black Screen. Off by default; quits and forced system sleep release it.","NightPocket खुला होने पर ऑटोमेटिक सिस्टम स्लीप रोकता है, Black Screen के बाहर भी। ऐप बंद होने या सिस्टम स्लीप पर बंद होगा।")).font(.caption).foregroundStyle(.secondary)
                Toggle(s.t("Closed-Lid Awake","बंद Lid में Mac जागता रखें"),isOn:Binding(get:{s.lidChecked},set:{_ in s.onClosedLidSetup()})).toggleStyle(.checkbox).id(s.lidChecked)
                Button(s.t("Select or stop mode…","मोड चुनें या बंद करें…"),action:s.onClosedLidSetup)
                Text(s.t("Linked: with Black Screen. Single: without Black Screen. Choose a timer; battery sessions up to 30 min, AC up to 120 min.","Linked: Black Screen के साथ। Single: Black Screen के बिना। टाइमर चुनें; बैटरी पर 30 मिनट, चार्जर पर 120 मिनट तक।")).font(.caption).foregroundStyle(.secondary)
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.11,green:0.15,blue:0.22),in:RoundedRectangle(cornerRadius:13))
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
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.11,green:0.15,blue:0.22),in:RoundedRectangle(cornerRadius:13)).disabled(s.active)
            HStack{Button(action:s.active ? s.onStop : s.onStart){Label(s.active ? s.t("Stop & restore", "बंद करें") : s.t("Start shield", "शील्ड शुरू करें"),systemImage:s.active ? "stop.circle.fill":"power").frame(maxWidth:.infinity).padding(8)}.buttonStyle(.borderedProminent).controlSize(.large).disabled((!s.active && !s.shortcutReady) || s.recordingShortcut || s.shortcutCandidate != nil);if !s.shortcutReady {Button(s.t("Retry shortcut", "शॉर्टकट जाँचें"),action:s.onRetry)}}
            Text(s.status).font(.caption).foregroundStyle(.secondary)
            VStack(alignment:.leading,spacing:7){Label(s.t("Always an exit", "बाहर निकलने का तरीका"),systemImage:"shield.lefthalf.filled").font(.headline);Text(s.t("Double-click the shield, move to the bottom-right corner for Exit, or \(s.shortcut.label). The timer, system sleep and locking your Mac also end it. Display-only sleep normally ends the shield; during a confirmed lid trial it can restore the same shield on wake.","डबल-क्लिक, नीचे-दाएँ कोने में Exit या \(s.shortcut.label) दबाएँ। टाइमर, सिस्टम स्लीप और Mac लॉक होने पर शील्ड बंद होगी। Lid trial में केवल डिस्प्ले बदलने पर वही शील्ड वापस आएगी।")).font(.subheadline);Text(s.t("Visual cover only: LCD backlight may remain on; macOS system/security surfaces and notifications remain accessible.","यह केवल विजुअल कवर है: LCD बैकलाइट चालू रह सकती है; macOS सिस्टम और सिक्योरिटी स्क्रीन उपलब्ध रहेंगी।")).font(.caption).foregroundStyle(.secondary)}.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.11,green:0.15,blue:0.22),in:RoundedRectangle(cornerRadius:13))
            HStack{Button(action:s.openNotifications){Label(s.t("Notifications", "नोटिफिकेशन"),systemImage:"bell").padding(9).frame(maxWidth:.infinity).background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:8))};Button(action:{s.showReport.toggle()}){Label(s.t("Test report", "टेस्ट रिपोर्ट"),systemImage:"checklist").padding(9).frame(maxWidth:.infinity).background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:8))}}.buttonStyle(.plain)
            if s.showReport {VStack(alignment:.leading){Text(s.t("Record manual observations (no automatic upload):", "अपने टेस्ट के परिणाम लिखें (ऑटो अपलोड नहीं):")).font(.caption);TextEditor(text:$s.report).frame(height:70).border(.secondary.opacity(0.3));Button(s.t("Copy report", "रिपोर्ट कॉपी करें"),action:s.copyReport)}}
            VStack(alignment:.leading,spacing:7){
                Button(action:s.onCheckUpdates){Label(s.updateChecking ? s.t("Checking…","जाँच रहे हैं…") : s.t("Check for Updates","अपडेट जाँचें"),systemImage:"arrow.clockwise")}.disabled(s.updateChecking || s.active || s.lidTrialActive)
                if !s.updateStatus.isEmpty {Text(s.updateStatus).font(.caption).foregroundStyle(.secondary)}
                if s.updateAvailable {Button(s.t("Open GitHub Release","GitHub रिलीज़ खोलें"),action:s.onOpenUpdate).disabled(s.active || s.lidTrialActive)}
                Text(s.t("Manual GitHub check only. No automatic download or install.","केवल मैनुअल GitHub जाँच। ऑटो डाउनलोड या इंस्टॉल नहीं।")).font(.caption2).foregroundStyle(.secondary)
            }
            Text("0.2.16 beta · No Accessibility or screen-recording permission").font(.caption2).foregroundStyle(.secondary)
        }.padding(22)}.frame(minWidth:430,idealWidth:460,minHeight:630,idealHeight:720).background(Color(red:0.035,green:0.06,blue:0.10)).environment(\.colorScheme,.dark)
    }
}
