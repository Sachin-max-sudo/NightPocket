package in.nightpocket.beta;

/** Do not treat requesting screen pinning as success. Never enter managed kiosk mode. */
final class PinSession {
    enum Phase { READY, WAITING, BLACK, FINISHED }
    private Phase phase=Phase.READY;
    boolean request(boolean deviceManagedForThisApp, boolean alreadyLocked) {
        if(phase!=Phase.READY || deviceManagedForThisApp || alreadyLocked)return false;
        phase=Phase.WAITING;
        return true;
    }
    Phase observed(boolean pinned, boolean inForeground) {
        if(phase==Phase.WAITING && pinned && inForeground)phase=Phase.BLACK;
        else if(phase==Phase.BLACK && !pinned)phase=Phase.FINISHED;
        return phase;
    }
    Phase phase(){return phase;}
    boolean finish(){
        boolean release=phase==Phase.BLACK;
        phase=Phase.FINISHED;
        return release;
    }
}
