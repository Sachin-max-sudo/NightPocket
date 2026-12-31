package in.nightpocket.beta;
/** Pure monotonic time model: 0 means manual, minutes 1–120 otherwise. */
final class SessionTiming {
    static final int MAX_MINUTES=120;
    static int valid(int value){return value>=0&&value<=MAX_MINUTES?value:0;}
    final int minutes;
    final long started,deadline;
    SessionTiming(int minutes,long started){
        this.minutes=valid(minutes);this.started=started;
        deadline=this.minutes==0?Long.MAX_VALUE:started+this.minutes*60_000L;
    }
    boolean timed(){return minutes>0;}
    long remaining(long now){return timed()?Math.max(0,Math.min(minutes*60_000L,deadline-now)):0;}
    boolean expired(long now){return timed()&&now>=deadline;}
    long seconds(long now){return (remaining(now)+999L)/1000L;}
    float fraction(long now){return timed()?(float)remaining(now)/(minutes*60_000L):1f;}
    static String format(long seconds){
        long m=seconds/60,s=seconds%60;
        return m+":"+(s<10?"0":"")+s;
    }
}
