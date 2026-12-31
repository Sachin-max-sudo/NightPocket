package in.nightpocket.beta;
import android.os.Handler;
import android.os.SystemClock;
public final class SessionTimerTest {
 static void test(boolean condition){if(!condition)throw new AssertionError();}
 public static void main(String[] args){
   Handler h=new Handler();int[] ends={0};
   final SessionTimer[] owner={null};
   owner[0]=new SessionTimer(h,()->{ends[0]++;owner[0].stop();});
   SessionTimer timer=owner[0];
   SystemClock.now=100;
   timer.start(0);test(h.queued==null);test(!SessionTimer.active().timed());test(ends[0]==0);
   timer.stop();test(SessionTimer.active()==null);
   timer.start(1);Runnable stale=h.queued;
   test(h.delay==60000);test(SessionTimer.active().seconds(100)==60);
   SystemClock.now=30100;h.queued.run();test(h.delay==30000);test(ends[0]==0);
   test(SessionTimer.active().fraction(SystemClock.now)==0.5f);
   SystemClock.now=60100;h.queued.run();test(ends[0]==1);test(SessionTimer.active()==null);
   timer.start(120);test(h.delay==7200000);test(SessionTimer.active().minutes==120);
   stale.run();test(ends[0]==1);test(SessionTimer.active().minutes==120);
   Runnable previous=h.queued;timer.stop();test(h.queued==null);
   previous.run();test(ends[0]==1);test(SessionTimer.active()==null);
   timer.start(1);SystemClock.now+=60001;h.queued.run();test(ends[0]==2);test(SessionTimer.active()==null);
   test(SessionTiming.valid(-1)==0&&SessionTiming.valid(121)==0);
   test(SessionTiming.format(7200).equals("120:00"));test(SessionTiming.format(59).equals("0:59"));
   System.out.println("Session timer: manual, deadline, early/delayed callbacks, stale callback cancellation, max range, readable countdown PASS");
 }
}
