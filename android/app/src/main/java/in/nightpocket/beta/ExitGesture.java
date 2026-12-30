package in.nightpocket.beta;

/** Tracks a single two-finger hold, without retaining touch history. */
final class ExitGesture {
    static final long WAIT_MS=2000L;
    private final float range;
    private float x1,y1,x2,y2;
    private boolean armed;
    ExitGesture(float tolerance){range=tolerance;}
    void begin(float a,float b,float c,float d){x1=a;y1=b;x2=c;y2=d;armed=true;}
    void move(float a,float b,float c,float d){
        if(Math.hypot(a-x1,b-y1)>range||Math.hypot(c-x2,d-y2)>range)cancel();
    }
    void cancel(){armed=false;}
    boolean armed(){return armed;}
    boolean consume(){boolean fire=armed;cancel();return fire;}
}
