package in.nightpocket.beta;
import static in.nightpocket.beta.PinSession.Phase.*;
public final class PinSessionTest {
    public static void main(String[] args){
        PinSession p=new PinSession();
        assert !p.request(true,false);
        assert !p.request(false,true);
        assert p.observed(true,true)==READY;
        assert p.request(false,false);
        assert !p.request(false,false);
        assert p.observed(false,true)==WAITING;
        assert p.observed(true,false)==WAITING;
        assert !p.finish();
        assert p.observed(true,true)==FINISHED;
        for(boolean systemExit:new boolean[]{false,true}){
            p=new PinSession();assert p.request(false,false);
            assert p.observed(true,true)==BLACK;
            assert p.observed(true,false)==BLACK;
            if(systemExit)assert p.observed(false,true)==FINISHED;
            assert p.finish()!=systemExit;
            assert !p.finish();
            assert !p.request(false,false);
        }
        System.out.println("Pin session tests passed.");
    }
}
