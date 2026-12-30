namespace NightPocket;
internal sealed class Overlay:Form {
    readonly HoldGesture hold=new();
    readonly System.Windows.Forms.Timer timer=new(){Interval=50};
    readonly Action exit;
    internal Overlay(Screen screen,int opacity,Action exit) {
        this.exit=exit;FormBorderStyle=FormBorderStyle.None;ShowInTaskbar=false;TopMost=true;
        StartPosition=FormStartPosition.Manual;Bounds=screen.Bounds;BackColor=Color.Black;
        Opacity=opacity/100.0;AutoScaleMode=AutoScaleMode.None;KeyPreview=false;
        Text="NightPocket shield";
        timer.Tick+=(_,_)=>{if(hold.Check(Environment.TickCount64)){timer.Stop();Capture=false;exit();}};
    }
    protected override bool ShowWithoutActivation=>true;
    protected override CreateParams CreateParams {
        get{var p=base.CreateParams;p.ExStyle|=0x08000000|0x80;return p;} // WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW
    }
    protected override void WndProc(ref Message m){
        if(m.Msg==0x21){m.Result=3;return;} // MA_NOACTIVATE, still receives pointer click
        base.WndProc(ref m);
    }
    protected override void OnMouseDown(MouseEventArgs e){
        base.OnMouseDown(e);
        if(e.Button!=MouseButtons.Left)return;
        hold.Begin(e.X,e.Y,Environment.TickCount64);Capture=true;timer.Start();
    }
    protected override void OnMouseMove(MouseEventArgs e){base.OnMouseMove(e);hold.Move(e.X,e.Y);}
    protected override void OnMouseUp(MouseEventArgs e){base.OnMouseUp(e);hold.Cancel();timer.Stop();Capture=false;}
    protected override void OnMouseCaptureChanged(EventArgs e){base.OnMouseCaptureChanged(e);if(!Capture){hold.Cancel();timer.Stop();}}
    protected override void Dispose(bool disposing){if(disposing){timer.Dispose();}base.Dispose(disposing);}
}
