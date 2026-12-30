using System.Runtime.InteropServices;
using System.Text;
namespace NightPocket;
internal static class Native {
    internal const int WM_HOTKEY=0x0312, WM_QUERYENDSESSION=0x0011, WM_ENDSESSION=0x0016;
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
    internal static bool AcquireAwake()=>SetThreadExecutionState(ES_CONTINUOUS|ES_SYSTEM_REQUIRED|ES_DISPLAY_REQUIRED)!=0;
    internal static void ReleaseAwake()=>SetThreadExecutionState(ES_CONTINUOUS);
    internal static bool OnDefaultDesktop(){
        // Read-only. Access denial or any non-default active desktop is an emergency stop.
        nint d=OpenInputDesktop(0,false,1); // DESKTOP_READOBJECTS only
        if(d==0)return false;
        try{var b=new StringBuilder(256);return GetUserObjectInformationW(d,2,b,b.Capacity*2,out _)&&string.Equals(b.ToString(),"Default",StringComparison.OrdinalIgnoreCase);}
        finally{CloseDesktop(d);}
    }
}
