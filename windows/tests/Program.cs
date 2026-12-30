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
long c=s.Begin(new(999,999,true,true,true),6000,true);
Check(s.Options.Minutes==120&&s.Options.Opacity==100,"bounded maximum duration and opacity");
Check(s.End(c,EndReason.SessionLocked),"session lock ends state");
var g=new HoldGesture();g.Begin(100,100,0);
Check(!g.Check(1999)&&g.Check(2000)&&!g.Check(2001),"two-second stationary hold once");
g.Begin(100,100,3000);g.Move(119,100);
Check(!g.Check(5500),"movement cancels hold");
g.Begin(100,100,6000);g.Cancel();Check(!g.Check(9000),"mouse release/capture loss cancels");
Console.WriteLine($"{n} assertions passed. Native Windows UI/device behavior untested.");
