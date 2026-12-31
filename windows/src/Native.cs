using System.Runtime.InteropServices;
using System.Text;
namespace NightPocket;
internal static class Native {
    internal const int WM_POWERBROADCAST=0x0218, PBT_POWERSETTINGCHANGE=0x8013, WM_HOTKEY=0x0312, WM_QUERYENDSESSION=0x0011, WM_ENDSESSION=0x0016;
    internal const uint MOD_ALT=1,MOD_CONTROL=2,MOD_SHIFT=4,MOD_NOREPEAT=0x4000;
    const uint ES_CONTINUOUS=0x80000000, ES_SYSTEM_REQUIRED=1, ES_DISPLAY_REQUIRED=2;
    [DllImport("user32.dll",SetLastError=true)]internal static extern bool RegisterHotKey(nint hwnd,int id,uint modifiers,uint key);
    [DllImport("user32.dll",SetLastError=true)]internal static extern bool UnregisterHotKey(nint hwnd,int id);
    [DllImport("user32.dll")]internal static extern nint GetForegroundWindow();
    [DllImport("user32.dll")]static extern uint GetWindowThreadProcessId(nint window,out uint processId);
    internal static bool OrdinaryForeground(nint window){
        if(window==0||GetWindowThreadProcessId(window,out uint pid)==0||pid==0)return false;
        try{using var p=System.Diagnostics.Process.GetProcessById((int)pid);
            // Respect common security surfaces even if a machine uses non-secure prompting.
            return !new[]{"consent","CredentialUIBroker","LogonUI","LockApp","winlogon","Taskmgr","SecurityHealthHost","WindowsSecurity"}.Contains(p.ProcessName,StringComparer.OrdinalIgnoreCase);
        }catch{return false;}
    }
    [DllImport("kernel32.dll")]static extern uint SetThreadExecutionState(uint flags);
    [DllImport("user32.dll",SetLastError=true)]static extern nint OpenInputDesktop(uint flags,bool inherit,uint access);
    [DllImport("user32.dll",SetLastError=true)]static extern bool CloseDesktop(nint desktop);
    [DllImport("user32.dll",CharSet=CharSet.Unicode,SetLastError=true)]static extern bool GetUserObjectInformationW(nint obj,int index,StringBuilder info,int len,out int needed);
    // Request wake on the UI thread only; releasing or terminating the thread restores OS policy.
    internal static bool SetAwake(WakeRequest request)=>SetThreadExecutionState(ES_CONTINUOUS|(request.System?ES_SYSTEM_REQUIRED:0)|(request.Display?ES_DISPLAY_REQUIRED:0))!=0;
    internal static void ReleaseAwake()=>SetThreadExecutionState(ES_CONTINUOUS);
    static readonly Guid LidSetting=new("5ca83367-6e45-459f-a27b-476b1d01c936"),ButtonGroup=new("4f971e89-eebd-4455-a8de-9e59040e7347");
    static readonly Guid LidNotification=new("BA3E0F4D-B817-4094-A2D1-D56379E6A0F3");
    [DllImport("powrprof.dll")] static extern uint PowerGetActiveScheme(nint root,out nint guid);
    [DllImport("powrprof.dll")] static extern uint PowerReadACValueIndex(nint root,ref Guid scheme,ref Guid subgroup,ref Guid setting,out uint value);
    [DllImport("powrprof.dll")] static extern uint PowerReadDCValueIndex(nint root,ref Guid scheme,ref Guid subgroup,ref Guid setting,out uint value);
    [DllImport("kernel32.dll")] static extern nint LocalFree(nint mem);
    [DllImport("user32.dll",SetLastError=true)] static extern nint RegisterPowerSettingNotification(nint recipient,ref Guid setting,uint flags);
    [DllImport("user32.dll",SetLastError=true)] internal static extern bool UnregisterPowerSettingNotification(nint handle);
    internal static nint RegisterLid(nint hwnd){var id=LidNotification;return RegisterPowerSettingNotification(hwnd,ref id,0);}
    internal static bool TryLidEvent(nint data,out bool closed){closed=false;if(data==0)return false;var id=Marshal.PtrToStructure<Guid>(data);if(id!=LidNotification||Marshal.ReadInt32(data,16)!=4)return false;int state=Marshal.ReadInt32(data,20);if(state!=0&&state!=1)return false;closed=state==0;return true;}
    internal static LidPowerSnapshot ReadLidPower(){
        try{
            var p=SystemInformation.PowerStatus;var source=p.PowerLineStatus switch{PowerLineStatus.Online=>PowerSource.AC,PowerLineStatus.Offline=>PowerSource.Battery,_=>PowerSource.Unknown};
            bool battery=p.BatteryChargeStatus!=BatteryChargeStatus.Unknown&&(p.BatteryChargeStatus&BatteryChargeStatus.NoSystemBattery)==0;
            int percent=(int)Math.Floor(p.BatteryLifePercent*100);if(source==PowerSource.Unknown||!battery)return new(source,percent,false,false,Guid.Empty);
            if(PowerGetActiveScheme(0,out nint ptr)!=0||ptr==0)return new(source,percent,battery,false,Guid.Empty);
            Guid scheme;try{scheme=Marshal.PtrToStructure<Guid>(ptr);}finally{LocalFree(ptr);}var group=ButtonGroup;var setting=LidSetting;uint action;
            uint result=source==PowerSource.AC?PowerReadACValueIndex(0,ref scheme,ref group,ref setting,out action):PowerReadDCValueIndex(0,ref scheme,ref group,ref setting,out action);
            return new(source,percent,battery,result==0&&action==0,scheme);
        }catch{return new(PowerSource.Unknown,-1,false,false,Guid.Empty);}
    }
    internal static bool OnDefaultDesktop(){
        // Read-only. Access denial or any non-default active desktop is an emergency stop.
        nint d=OpenInputDesktop(0,false,1); // DESKTOP_READOBJECTS only
        if(d==0)return false;
        try{var b=new StringBuilder(256);return GetUserObjectInformationW(d,2,b,b.Capacity*2,out _)&&string.Equals(b.ToString(),"Default",StringComparison.OrdinalIgnoreCase);}
        finally{CloseDesktop(d);}
    }
}
