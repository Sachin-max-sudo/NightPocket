package android.os;
public final class Handler {
 public Runnable queued;
 public long delay;
 public boolean postDelayed(Runnable r,long delay){this.queued=r;this.delay=delay;return true;}
 public void removeCallbacks(Runnable r){if(queued==r)queued=null;}
}
