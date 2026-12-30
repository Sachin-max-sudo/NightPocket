package in.nightpocket.beta;
import static in.nightpocket.beta.QuietSession.*;
public final class QuietSessionTest {
    public static void main(String[] args){
        QuietSession q=new QuietSession();
        assert !q.enter(OVERLAY,false)&&!q.active();
        assert !q.leave(GUARD);
        for(int owner:new int[]{OVERLAY,GUARD}){
            int other=owner==OVERLAY?GUARD:OVERLAY;
            assert q.enter(owner,true);
            assert q.active();
            assert !q.enter(owner,true);
            assert !q.leave(other);
            assert q.leave(owner)&&!q.active();
            assert !q.leave(owner);
            assert q.enter(owner,true);
            assert !q.enter(other,true);
            assert !q.leave(owner)&&q.active();
            assert q.leave(other)&&!q.active();
        }
        System.out.println("Quiet session tests passed.");
    }
}
