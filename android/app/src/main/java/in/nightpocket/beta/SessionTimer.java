package in.nightpocket.beta;
import android.os.Handler;
import android.os.SystemClock;
/** Owns one timer on the existing main looper, with no new alarms or wake locks. */
final class SessionTimer {
    private final Handler handler;
    private final Runnable expiration;
    private Runnable callback;
    private SessionTiming current;
    private static SessionTimer visible;
    SessionTimer(Handler handler,Runnable expiration){this.handler=handler;this.expiration=expiration;}
    void start(int minutes){
        stop();
        final SessionTiming next=new SessionTiming(minutes,SystemClock.elapsedRealtime());
        current=next; visible=this;
        if(!next.timed())return;
        callback=new Runnable(){public void run(){
            if(current!=next)return;
            long now=SystemClock.elapsedRealtime();
            if(next.expired(now)){expiration.run();return;}
            handler.postDelayed(this,Math.max(1,next.remaining(now)));
        }};
        handler.postDelayed(callback,Math.max(1,next.remaining(SystemClock.elapsedRealtime())));
    }
    void stop(){
        if(callback!=null){handler.removeCallbacks(callback);callback=null;}
        current=null;if(visible==this)visible=null;
    }
    static SessionTiming active(){return visible==null?null:visible.current;}
}
