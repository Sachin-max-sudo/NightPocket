namespace NightPocket;
internal static class Program {
    [STAThread] static void Main(){
        ApplicationConfiguration.Initialize();
        using var guard=new Mutex(true,@"Local\NightPocket.Windows.Beta.1",out bool first);
        if(!first){MessageBox.Show("NightPocket Beta is already running. Open its tray icon.","NightPocket",MessageBoxButtons.OK,MessageBoxIcon.Information);return;}
        Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
        using var app=new Dashboard();
        Application.ThreadException+=(_,e)=>app.EmergencyStop("Unexpected error; shield ended.");
        try{Application.Run(app);}finally{app.EmergencyStop("NightPocket closed.");}
    }
}
