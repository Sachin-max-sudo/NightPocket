import SwiftUI
import AppKit

@MainActor final class DashboardState:ObservableObject {
    private let prefs:UserDefaults?
    @Published var mode:ShieldMode = .black {didSet{prefs?.set(mode.rawValue,forKey:"mode")}}
    @Published var allDisplays=true {didSet{prefs?.set(allDisplays,forKey:"allDisplays")}}
    @Published var displayID:UInt32?=nil
    @Published var opacity=0.78 {didSet{prefs?.set(opacity,forKey:"opacity")}}
    @Published var minutes=1 {didSet{prefs?.set(minutes,forKey:"minutes")}}
    @Published var keepAwake=false {didSet{prefs?.set(keepAwake,forKey:"keepAwake")}}
    @Published var hindi=false {didSet{prefs?.set(hindi,forKey:"hindi")}}
    init(persist:Bool=true){
        prefs=persist ? UserDefaults(suiteName:"in.nightpocket.macos.beta") : nil
        if let v=prefs?.string(forKey:"mode"),let choice=ShieldMode(rawValue:v){mode=choice}
        if let v=prefs?.object(forKey:"allDisplays") as? Bool{allDisplays=v}
        if let v=prefs?.object(forKey:"opacity") as? Double,v.isFinite{opacity=min(0.9,max(0.15,v))}
        if let v=prefs?.object(forKey:"minutes") as? Int,[1,5,15,30,60,120].contains(v){minutes=v}
        keepAwake=prefs?.bool(forKey:"keepAwake") ?? false;hindi=prefs?.bool(forKey:"hindi") ?? false
    }
    @Published var displays:[DisplayArea]=[];@Published var active=false;@Published var remaining:TimeInterval=0;@Published var status="Ready";@Published var shortcutReady=false
    @Published var report:String="Not tested";@Published var showReport=false
    var onStart:()->Void={};var onStop:()->Void={};var onRetry:()->Void={};var onRefresh:()->Void={}
    var settings:ShieldSettings{ShieldSettings(mode:mode,allDisplays:allDisplays,displayID:displayID,visualOpacity:opacity,duration:TimeInterval(minutes*60),keepAwake:keepAwake)}
    func t(_ en:String,_ hi:String)->String{hindi ? hi : en}
    func copyReport(){let text="NightPocket macOS compatibility report\nMode: \(mode.rawValue)\nDisplays: \(allDisplays ? "all" : "selected")\nPrevent display sleep: \(keepAwake)\nManual observations: \(report)\nNo hardware-off claim.";NSPasteboard.general.clearContents();NSPasteboard.general.setString(text,forType:.string);status=t("Report copied (not sent)","रिपोर्ट कॉपी हुई (भेजी नहीं गई)")}
    func openNotifications(){if let url=URL(string:"x-apple.systempreferences:com.apple.Notifications-Settings.extension"){NSWorkspace.shared.open(url)}}
}
struct Dashboard:View {
    @ObservedObject var s:DashboardState
    private var countdown:String{let n=Int(ceil(s.remaining));return String(format:"%02d:%02d",n/60,n%60)}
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
                Toggle(s.t("Prevent automatic display sleep during session", "सेशन में ऑटोमेटिक स्क्रीन स्लीप रोकें"),isOn:$s.keepAwake)
                Picker(s.t("Auto-exit timer", "ऑटो-एग्जिट टाइमर"),selection:$s.minutes){ForEach([1,5,15,30,60,120],id:\.self){Text("\($0) min").tag($0)}}
            }.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.11,green:0.15,blue:0.22),in:RoundedRectangle(cornerRadius:13)).disabled(s.active)
            HStack{Button(action:s.active ? s.onStop : s.onStart){Label(s.active ? s.t("Stop & restore", "बंद करें") : s.t("Start shield", "शील्ड शुरू करें"),systemImage:s.active ? "stop.circle.fill":"power").frame(maxWidth:.infinity).padding(8)}.buttonStyle(.borderedProminent).controlSize(.large).disabled(!s.active && !s.shortcutReady);if !s.shortcutReady {Button(s.t("Retry shortcut", "शॉर्टकट जाँचें"),action:s.onRetry)}}
            Text(s.status).font(.caption).foregroundStyle(.secondary)
            VStack(alignment:.leading,spacing:7){Label(s.t("Always an exit", "बाहर निकलने का तरीका"),systemImage:"shield.lefthalf.filled").font(.headline);Text(s.t("Use the Exit button, double-click the shield, the menu bar Stop, or \(stopKeyLabel). The timer, screen sleep and leaving a Space also end it.","Exit बटन, डबल-क्लिक, मेनू बार Stop या \(stopKeyLabel) दबाएँ। टाइमर, स्क्रीन स्लीप और Space बदलने पर शील्ड बंद होगी।")).font(.subheadline);Text(s.t("Visual cover only: LCD backlight may remain on; macOS system/security surfaces and notifications remain accessible.","यह केवल विजुअल कवर है: LCD बैकलाइट चालू रह सकती है; macOS सिस्टम और सिक्योरिटी स्क्रीन उपलब्ध रहेंगी।")).font(.caption).foregroundStyle(.secondary)}.padding(15).frame(maxWidth:.infinity,alignment:.leading).background(Color(red:0.11,green:0.15,blue:0.22),in:RoundedRectangle(cornerRadius:13))
            HStack{Button(action:s.openNotifications){Label(s.t("Notifications", "नोटिफिकेशन"),systemImage:"bell").padding(9).frame(maxWidth:.infinity).background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:8))};Button(action:{s.showReport.toggle()}){Label(s.t("Test report", "टेस्ट रिपोर्ट"),systemImage:"checklist").padding(9).frame(maxWidth:.infinity).background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:8))}}.buttonStyle(.plain)
            if s.showReport {VStack(alignment:.leading){Text(s.t("Record manual observations (no automatic upload):", "अपने टेस्ट के परिणाम लिखें (ऑटो अपलोड नहीं):")).font(.caption);TextEditor(text:$s.report).frame(height:70).border(.secondary.opacity(0.3));Button(s.t("Copy report", "रिपोर्ट कॉपी करें"),action:s.copyReport)}}
            Text("0.1.0 beta · Offline · No Accessibility or screen-recording permission").font(.caption2).foregroundStyle(.secondary)
        }.padding(22)}.frame(minWidth:430,idealWidth:460,minHeight:630,idealHeight:720).background(Color(red:0.035,green:0.06,blue:0.10)).environment(\.colorScheme,.dark)
    }
}
