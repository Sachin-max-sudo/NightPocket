package in.nightpocket.beta;

/** One request per closed-to-open transition. A quick repeat always passes. */
final class PanelGate {
    private boolean active, visible;
    private long passUntil;
    void start(boolean alreadyOpen){
        active=true;visible=alreadyOpen;passUntil=0;
    }
    void stop(){active=false;visible=false;passUntil=0;}
    boolean observe(long now,boolean available,boolean unlocked){
        boolean rising=available&&!visible;
        visible=available;
        if(!active||!unlocked||!rising||now<passUntil)return false;
        passUntil=now+5000;
        return true;
    }
}
