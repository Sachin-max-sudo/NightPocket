package in.nightpocket.beta;

/** Track the activity and overlay independently so duplicate cleanup is harmless. */
final class QuietSession {
    static final int OVERLAY=1, GUARD=2;
    private int owners;
    boolean active(){return owners!=0;}
    boolean enter(int source,boolean enabled){
        if(!enabled)return false;
        boolean first=!active();
        owners|=source;
        return first;
    }
    boolean leave(int source){
        if((owners&source)==0)return false;
        owners&=~source;
        return !active();
    }
}
