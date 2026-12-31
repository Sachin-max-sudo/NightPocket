package in.nightpocket.beta;
/** Stable persisted values and visible two-mode navigation. Legacy values migrate to Fullscreen. */
final class ModePolicy {
    static final int FULL=0,CLASSIC=2;
    static int normalize(int stored){return stored==CLASSIC?CLASSIC:FULL;}
    static int fromIndex(int index){return index==1?CLASSIC:FULL;}
    static int index(int stored){return normalize(stored)==CLASSIC?1:0;}
    static boolean immersive(int stored){return normalize(stored)==FULL;}
    static boolean panelAssist(int stored){return immersive(stored);}
}
