namespace NightPocket;
internal sealed class Overlay:Form {
    readonly HoldGesture hold=new();
    readonly System.Windows.Forms.Timer timer=new(){Interval=50};
    readonly Action exit;bool cornerVisible;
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
        if(cornerVisible&&Corner.Contains(e.Location)){exit();return;}
        hold.Begin(e.X,e.Y,Environment.TickCount64);Capture=true;timer.Start();
    }
    Rectangle Corner=>new(Math.Max(0,ClientSize.Width-180),Math.Max(0,ClientSize.Height-52),170,42);
    protected override void OnMouseMove(MouseEventArgs e){base.OnMouseMove(e);hold.Move(e.X,e.Y);bool v=Corner.Contains(e.Location);if(v!=cornerVisible){cornerVisible=v;Invalidate(Corner);}}
    protected override void OnMouseLeave(EventArgs e){base.OnMouseLeave(e);if(cornerVisible){cornerVisible=false;Invalidate(Corner);}}
    protected override void OnMouseDoubleClick(MouseEventArgs e){base.OnMouseDoubleClick(e);if(e.Button==MouseButtons.Left)exit();}
    protected override void OnPaint(PaintEventArgs e){base.OnPaint(e);if(cornerVisible){using var b=new SolidBrush(Color.FromArgb(70,70,70));e.Graphics.FillRectangle(b,Corner);TextRenderer.DrawText(e.Graphics,"Exit NightPocket",Font,Corner,Color.White,TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);}}
    protected override void OnMouseUp(MouseEventArgs e){base.OnMouseUp(e);hold.Cancel();timer.Stop();Capture=false;}
    protected override void OnMouseCaptureChanged(EventArgs e){base.OnMouseCaptureChanged(e);if(!Capture){hold.Cancel();timer.Stop();}}
    protected override void Dispose(bool disposing){if(disposing){timer.Dispose();}base.Dispose(disposing);}
}
