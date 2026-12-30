package in.nightpocket.beta;
public class PanelGateTest {
    public static void main(String[] args){
        PanelGate g=new PanelGate();
        assert !g.observe(0,true,true);
        g.start(true); // opening via Quick Settings
        assert !g.observe(10,true,true);
        assert !g.observe(12,false,true);
        assert g.observe(15,true,true);
        assert !g.observe(16,true,true);
        assert !g.observe(20,false,true);
        assert !g.observe(100,true,true);
        assert !g.observe(10000,true,true); // never dismiss an already open panel
        assert !g.observe(10100,false,true);
        assert !g.observe(10200,true,false);
        assert !g.observe(10300,true,true);
        assert !g.observe(10400,false,true);
        assert g.observe(10500,true,true);
        g.stop();
        assert !g.observe(10600,false,true);
        assert !g.observe(20800,true,true);
        g.start(false);
        assert g.observe(21000,true,true);
        System.out.println("Panel action, lock, repeat swipe and exit tests passed.");
    }
}
