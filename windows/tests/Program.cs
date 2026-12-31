using NightPocket;
int n=0;
void Check(bool condition,string label){if(!condition)throw new Exception(label);Console.WriteLine("PASS "+label);n++;}
var s=new SessionPolicy();var p=SessionOptions.Default;
try{s.Begin(p,0,false);throw new Exception("missing hotkey accepted");}catch(InvalidOperationException){Check(!s.Active,"missing emergency hotkey rejects start");}
long a=s.Begin(p,1000,true);
Check(s.Active&&s.Deadline==901000,"default 15-minute deadline");
try{s.Begin(p,1001,true);throw new Exception("double started");}catch(InvalidOperationException){Check(s.Generation==a,"duplicate start rejected");}
Check(s.Evaluate(4000,true,true)==EndReason.None,"ordinary desktop retains shield");
Check(s.Evaluate(4000,false,true)==EndReason.DesktopChanged,"secure/non-default or inaccessible desktop ends shield");
Check(s.Evaluate(4000,true,false)==EndReason.ForegroundChanged,"foreground change always ends shield");
Check(s.Evaluate(s.Deadline-1,true,true)==EndReason.None&&s.Evaluate(s.Deadline,true,true)==EndReason.TimedOut,"deadline exact");
Check(s.SecondsLeft(s.Deadline-500)==1&&s.SecondsLeft(s.Deadline)==0,"countdown");
Check(s.End(a,EndReason.TimedOut)&&!s.Active,"deadline cleanup state");
Check(!s.End(a,EndReason.User),"idempotent repeated stop");
long b=s.Begin(new(0,0,false,false,false),5000,true);
Check(s.Options.Minutes==1&&s.Options.Opacity==35&&!s.Options.KeepAwake&&!s.Options.AllDisplays,"invalid duration/opacity clamped; no wake setting preserved");
Check(s.Evaluate(6000,true,false)==EndReason.ForegroundChanged,"foreground safety is never disabled");
Check(!s.End(a,EndReason.Failure)&&s.Active,"stale watchdog generation cannot end new session");
Check(s.End(b,EndReason.DisplayChanged),"display topology exit");
long c=s.Begin(new(9999,999,true,true,true),6000,true);
Check(s.Options.Minutes==1440&&s.Options.Opacity==100,"bounded maximum duration and opacity");
Check(s.End(c,EndReason.SessionLocked),"session lock ends state");
var g=new HoldGesture();g.Begin(100,100,0);
Check(!g.Check(1999)&&g.Check(2000)&&!g.Check(2001),"two-second stationary hold once");
g.Begin(100,100,3000);g.Move(119,100);
Check(!g.Check(5500),"movement cancels hold");
g.Begin(100,100,6000);g.Cancel();Check(!g.Check(9000),"mouse release/capture loss cancels");
var manual=s.Begin(new(1,100,true,true,true,true),100,true);
Check(s.Manual&&s.Deadline==long.MaxValue&&s.Evaluate(1_000_000_000,true,true)==EndReason.None,"manual ordinary shield does not expire");Check(s.End(manual,EndReason.User),"manual emergency/user exit");
var l=new LidSessionPolicy();var scheme=Guid.NewGuid();var ac=new LidPowerSnapshot(PowerSource.AC,90,true,true,scheme);var battery=ac with {Source=PowerSource.Battery};
l.ArmLinked();Check(l.Checked&&!l.Active&&l.Mode==LidMode.Linked,"Linked checkbox immediately armed without wake lease");
Check(l.Begin(LidMode.Linked,1,ac,1000)==null&&l.Active&&l.Deadline==61000,"Linked active matches timer");Check(l.Evaluate(60999,ac,true)==EndReason.None&&l.Evaluate(61000,ac,true)==EndReason.TimedOut,"linked exact expiry");l.Stop();Check(!l.Checked&&!l.Active,"linked exit clears checkbox");
Check(l.Begin(LidMode.Single,5,battery,1000)==null&&l.Active&&l.Mode==LidMode.Single,"Single battery session without shield");Check(l.Evaluate(2000,battery with {BatteryPercent=39},true)==EndReason.BatterySafety,"battery lower threshold ends lease");l.Stop();
Check(l.Begin(LidMode.Single,31,battery,1000)!=null&&!l.Active,"battery duration cap");Check(l.Begin(LidMode.Single,1,battery with {BatteryPercent=59},0)!=null,"battery minimum start charge");Check(l.Begin(LidMode.Single,1,ac with {ActionDoNothing=false},0)!=null,"Windows native lid Sleep action refused");Check(l.Begin(LidMode.Single,1,ac with {HasLaptopBattery=false},0)!=null,"desktop or absent battery unsupported");Check(l.Begin(LidMode.Single,1,ac with {Source=PowerSource.Unknown},0)!=null,"unknown source refused");
Check(l.Begin(LidMode.Single,60,ac,0)==null,"AC allows up to 120 minute timed lease");Check(l.Evaluate(1000,battery,true)==EndReason.BatterySafety,"unplug with excess duration safely ends session");Check(l.Evaluate(1000,ac with {Scheme=Guid.NewGuid()},true)==EndReason.LidPolicyChanged,"power scheme changes end session");Check(l.Evaluate(1000,ac,false)==EndReason.DesktopChanged,"secure desktop stops lid lease");l.Stop();
Check(!LidSessionPolicy.DurationAllowed(0,PowerSource.AC)&&!LidSessionPolicy.DurationAllowed(121,PowerSource.AC),"closed-lid mode refuses manual/excessive duration");
Check(WakeRequest.For(true,false,false)==new WakeRequest(true,false),"standalone PC awake allows display sleep");Check(WakeRequest.For(false,true,false)==new WakeRequest(true,true),"shield requires display and system awake");Check(WakeRequest.For(false,false,true)==new WakeRequest(true,true),"single mode uses display awake without shield");Check(WakeRequest.For(true,false,false).System&&!WakeRequest.For(true,false,false).Display,"ending shield preserves independent awake only");Check(WakeRequest.For(false,false,false)==new WakeRequest(false,false),"stop all releases all power requests");
Check(ShortcutChoice.Default.Valid&&ShortcutChoice.Default.Label=="Ctrl+Alt+Shift+N","default emergency key");Check(new ShortcutChoice(3,(uint)'B').Valid&&new ShortcutChoice(3,(uint)'B').Label=="Ctrl+Alt+B","custom chord valid");Check(!new ShortcutChoice(2,(uint)'B').Valid&&!new ShortcutChoice(5,(uint)'B').Valid&&!new ShortcutChoice(3,0x7B).Valid,"reject unsafe/unsupported chord");
ReleaseVersion ParseVer(string version){if(!ReleaseVersion.TryParse(version,out var parsed)||parsed is null)throw new Exception("bad test version");return parsed;}
object Asset(string v,string tag="beta-2",string? assetName=null,string? url=null){string name=assetName??$"NightPocket-Windows-{v}-x64.exe";return new {name,browser_download_url=url??$"https://github.com/Sachin-max-sudo/NightPocket/releases/download/{tag}/{name}"};}
object Release(string tag,bool draft,bool prerelease,object[] assets,string? page=null)=>new{tag_name=tag,draft,prerelease,html_url=page??$"https://github.com/Sachin-max-sudo/NightPocket/releases/tag/{tag}",assets};
UpdateRelease? Latest(params object[] releases)=>UpdateCheck.ParseLatest(System.Text.Json.JsonSerializer.SerializeToUtf8Bytes(releases));
Check(ParseVer("0.10.0").CompareTo(ParseVer("0.9.99"))>0,"numeric semver core ordering");
Check(ParseVer("0.2.16-beta.10").CompareTo(ParseVer("0.2.16-beta.2"))>0,"numeric prerelease ordering");
Check(ParseVer("0.2.16").CompareTo(ParseVer("0.2.16-beta.999"))>0,"stable outranks beta same version");
Check(ParseVer("0.2.16-beta").CompareTo(ParseVer("0.2.16-beta.1"))<0,"prerelease identifier length");
Check(!ReleaseVersion.TryParse("0.02.16",out _)&&!ReleaseVersion.TryParse("0.2.16-beta.01",out _)&&!ReleaseVersion.TryParse("v0.2.16",out _),"reject malformed noncanonical versions");
Check(!ReleaseVersion.TryParse(new string('9',101),out _),"version length bounded");
var newest=Latest(Release("beta-2",false,true,new[]{Asset("0.2.17-beta.1"),Asset("0.2.16-beta.9")}),Release("beta-3",true,true,new[]{Asset("9.9.9","beta-3")}));
Check(newest?.Version.Text=="0.2.17-beta.1"&&newest.Prerelease&&UpdateCheck.IsNewer(newest),"latest eligible beta picked; drafts ignored");
var equal=Latest(Release("beta-2",false,true,new[]{Asset("0.2.16-beta.1")}));Check(equal is not null&&!UpdateCheck.IsNewer(equal),"equal installed beta not update");
var old=Latest(Release("beta-2",false,true,new[]{Asset("0.2.15-beta.9")}));Check(old is not null&&!UpdateCheck.IsNewer(old),"older beta not update");
var stable=Latest(Release("stable",false,false,new[]{Asset("0.2.16","stable")}));Check(stable is not null&&!stable.Prerelease&&UpdateCheck.IsNewer(stable),"stable newer than installed beta");
Check(Latest(Release("beta-2",false,true,new[]{Asset("9.0.0",assetName:"NightPocket-Android-9.0.0.apk"),Asset("9.0.0",assetName:"NightPocket-Windows-9.0.0-arm64.exe"),Asset("9.0.0",assetName:"NightPocket-Windows-9.0.0-x64.exe.bak")})) is null,"reject wrong platform, arch and extension");
Check(Latest(Release("beta-2",false,true,new[]{Asset("9.0.0",url:"http://github.com/Sachin-max-sudo/NightPocket/releases/download/beta-2/NightPocket-Windows-9.0.0-x64.exe"),Asset("9.0.0",url:"https://github.com/other/NightPocket/releases/download/beta-2/NightPocket-Windows-9.0.0-x64.exe"),Asset("9.0.0",url:"https://github.com.evil.test/Sachin-max-sudo/NightPocket/releases/download/beta-2/NightPocket-Windows-9.0.0-x64.exe"),Asset("9.0.0",url:"https://github.com/Sachin-max-sudo/NightPocket/releases/download/other/NightPocket-Windows-9.0.0-x64.exe")})) is null,"reject non-HTTPS, wrong repo, spoof host and mismatched tag");
Check(Latest(Release("beta-2",false,true,new[]{Asset("9.0.0")},page:"https://evil.test/problem")) is null,"untrusted release page rejected");
Check(Latest(Release("../beta-2",false,true,new[]{Asset("9.0.0","../beta-2")})) is null,"unsafe release tag rejected");
Check(newest?.ReleasePage.AbsoluteUri=="https://github.com/Sachin-max-sudo/NightPocket/releases/tag/beta-2","official release page anchored");
Check(Latest(Release("beta-2",false,true,new[]{Asset("0.2.17",url:"https://github.com/Sachin-max-sudo/NightPocket/releases/download/beta-2/NightPocket-Windows-0.2.17-x64.exe?redirect=evil")})) is null,"reject query-bearing download URL");
try{UpdateCheck.ParseLatest(new byte[UpdateCheck.MaxBytes+1]);throw new Exception("oversized response accepted");}catch(InvalidDataException){Check(true,"oversize release response rejected");}
try{UpdateCheck.ParseLatest(System.Text.Encoding.UTF8.GetBytes("{}"));throw new Exception("malformed response accepted");}catch(InvalidDataException){Check(true,"non-array response rejected");}
try{UpdateCheck.ParseLatest(System.Text.Encoding.UTF8.GetBytes("["));throw new Exception("invalid JSON accepted");}catch(System.Text.Json.JsonException){Check(true,"malformed JSON rejected");}
Console.WriteLine($"{n} assertions passed. Native Windows UI/device behavior untested.");
