package in.nightpocket.beta;
import android.app.*;
import android.content.*;
import android.graphics.*;
import android.os.*;
import android.provider.Settings;
import android.view.*;
import android.widget.*;
import static android.view.WindowManager.LayoutParams.*;
public class Shade extends Service {
    static volatile boolean active;
    private static final String STOP="in.nightpocket.beta.STOP";
    WindowManager windows;
    View layer;
    boolean registered;
    PowerManager.WakeLock near;
    final Handler main=new Handler(Looper.getMainLooper());
    final SessionTimer timer=new SessionTimer(main,this::stopSelf);
    final BroadcastReceiver sleep=new BroadcastReceiver(){
        public void onReceive(Context c,Intent i){stopSelf();}
    };
    static boolean begin(Context c){
        try{c.startForegroundService(new Intent(c,Shade.class));return true;}
        catch(RuntimeException e){error(c);return false;}
    }
    static void error(Context c){
        Toast.makeText(c,Main.hindi(c)?"परत शुरू नहीं हुई। KeepMoon की अनुमति जाँचें।":"Could not start. Check KeepMoon overlay permission.",Toast.LENGTH_LONG).show();
    }
    public IBinder onBind(Intent i){return null;}
    private Notification notice(){
        String ch="shield";
        NotificationManager nm=getSystemService(NotificationManager.class);
        nm.createNotificationChannel(new NotificationChannel(ch,"KeepMoon",NotificationManager.IMPORTANCE_LOW));
        PendingIntent stop=PendingIntent.getService(this,1,new Intent(this,Shade.class).setAction(STOP),PendingIntent.FLAG_IMMUTABLE);
        return new Notification.Builder(this,ch).setSmallIcon(R.drawable.moon).setOngoing(true)
          .setContentTitle(Main.hindi(this)?"काली स्क्रीन चालू है":"Black screen on")
          .setContentText(Main.hindi(this)?"हटाने के लिए दो उँगलियाँ 2 सेकंड रखें।":"Hold two fingers for 2 seconds to exit.")
          .setVisibility(Notification.VISIBILITY_PRIVATE)
          .addAction(new Notification.Action.Builder((android.graphics.drawable.Icon)null,"Stop",stop).build()).build();
    }
    public int onStartCommand(Intent intent,int flags,int id){
        if(intent==null||STOP.equals(intent.getAction())){stopSelf();return START_NOT_STICKY;}
        if(active)return START_NOT_STICKY;
        try{
            startForeground(16,notice());
            if(!Settings.canDrawOverlays(this)||getSystemService(KeyguardManager.class).isKeyguardLocked()){
                error(this);stopSelf();return START_NOT_STICKY;
            }
            Context overlay=createDisplayContext(getSystemService(android.hardware.display.DisplayManager.class).getDisplay(Display.DEFAULT_DISPLAY)).createWindowContext(TYPE_APPLICATION_OVERLAY,null);
            windows=overlay.getSystemService(WindowManager.class);
            int mode=Modes.get(this);
            boolean focus=ModePolicy.immersive(mode);
            int inputFlags=focus ? FLAG_ALT_FOCUSABLE_IM|FLAG_FULLSCREEN : FLAG_NOT_FOCUSABLE;
            WindowManager.LayoutParams params=new WindowManager.LayoutParams(MATCH_PARENT,MATCH_PARENT,
                TYPE_APPLICATION_OVERLAY,inputFlags|FLAG_KEEP_SCREEN_ON|(focus?(FLAG_LAYOUT_IN_SCREEN|FLAG_LAYOUT_NO_LIMITS):0),PixelFormat.OPAQUE);
            // Classic leaves normal system bars/cutouts alone; Fullscreen can request immersive hiding.
            params.setFitInsetsTypes(focus?0:WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());
            params.layoutInDisplayCutoutMode=focus?LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS:LAYOUT_IN_DISPLAY_CUTOUT_MODE_NEVER;
            ScreenLight.minimum(params);
            layer=new View(overlay){
                @Override public void onWindowFocusChanged(boolean hasFocus){
                    super.onWindowFocusChanged(hasFocus);
                    if(focus && hasFocus) Immersive.apply(this);
                }
            };
            layer.setBackgroundColor(Color.BLACK);
            if(focus) Immersive.prepare(layer);
            layer.setOnTouchListener(new Hold());
            windows.addView(layer,params);
            if(focus) Immersive.onAttach(layer);
            IntentFilter f=new IntentFilter(Intent.ACTION_SCREEN_OFF);
            if(Build.VERSION.SDK_INT>=33)registerReceiver(sleep,f,Context.RECEIVER_NOT_EXPORTED);else registerReceiver(sleep,f);
            registered=true;active=true;timer.start(Main.duration(this));refresh();
            if(ModePolicy.panelAssist(mode))PanelAssist.start(QuietSession.OVERLAY);
            Quiet.start(this,QuietSession.OVERLAY);
            if(Main.prefs(this).getBoolean("near",false)&&Main.supported(this)){
                try{
                    near=getSystemService(PowerManager.class).newWakeLock(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK,"KeepMoon:near");
                    near.acquire();
                }catch(RuntimeException badSensor){
                    Toast.makeText(this,Main.hindi(this)?"सेंसर उपलब्ध नहीं है। काली परत चालू है।":"Sensor unavailable. Black shield active.",Toast.LENGTH_SHORT).show();
                }
            }
        }catch(RuntimeException failure){error(this);stopSelf();}
        return START_NOT_STICKY;
    }
    void refresh(){
        try{android.service.quicksettings.TileService.requestListeningState(this,new ComponentName(this,Quick.class));}catch(RuntimeException ignored){}
    }
    private final class Hold implements View.OnTouchListener {
        final float slop=32*getResources().getDisplayMetrics().density;
        final ExitGesture gesture=new ExitGesture(slop);

        final Runnable exit=()->{
            if(!active||!gesture.consume())return;
            layer.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS);
            if(Main.prefs(Shade.this).getBoolean("pin",false)&&Main.secure(Shade.this)){
                try{startActivity(new Intent(Shade.this,Confirm.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));}
                catch(RuntimeException blocked){Toast.makeText(Shade.this,"KeepMoon → Stop",Toast.LENGTH_LONG).show();}
            }else stopSelf();
        };
        public boolean onTouch(View v,MotionEvent e){
            int a=e.getActionMasked();
            if(a==MotionEvent.ACTION_POINTER_DOWN&&e.getPointerCount()==2){
                gesture.begin(e.getX(0),e.getY(0),e.getX(1),e.getY(1));
                main.removeCallbacks(exit);main.postDelayed(exit,ExitGesture.WAIT_MS);
            }else if(a==MotionEvent.ACTION_MOVE&&gesture.armed()&&e.getPointerCount()==2){
                gesture.move(e.getX(0),e.getY(0),e.getX(1),e.getY(1));
            }else gesture.cancel();
            if(!gesture.armed())main.removeCallbacks(exit);
            return true;
        }
    }
    public void onDestroy(){
        timer.stop();        PanelAssist.end(QuietSession.OVERLAY);
        Quiet.end(this,QuietSession.OVERLAY);
        active=false;main.removeCallbacksAndMessages(null);Trigger.endSession();
        if(registered)unregisterReceiver(sleep);
        if(near!=null&&near.isHeld())near.release();
        if(layer!=null&&layer.isAttachedToWindow())try{windows.removeViewImmediate(layer);}catch(IllegalArgumentException ignored){}
        stopForeground(STOP_FOREGROUND_REMOVE);refresh();super.onDestroy();
    }
}
