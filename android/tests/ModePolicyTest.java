package in.nightpocket.beta;
final class ModePolicyTest {
    static int checks=0;
    static void expect(boolean condition){checks++;if(!condition)throw new AssertionError("case "+checks);}
    public static void main(String[] args){
        expect(ModePolicy.normalize(0)==0);
        expect(ModePolicy.normalize(1)==0);
        expect(ModePolicy.normalize(2)==2);
        expect(ModePolicy.normalize(3)==0);
        expect(ModePolicy.normalize(-1)==0);
        expect(ModePolicy.normalize(999)==0);
        expect(ModePolicy.fromIndex(0)==0);
        expect(ModePolicy.fromIndex(1)==2);
        expect(ModePolicy.index(0)==0);
        expect(ModePolicy.index(1)==0);
        expect(ModePolicy.index(2)==1);
        expect(ModePolicy.index(3)==0);
        expect(ModePolicy.immersive(0));
        expect(!ModePolicy.immersive(2));
        expect(ModePolicy.panelAssist(0));
        expect(!ModePolicy.panelAssist(2));
        System.out.println("Mode policy: "+checks+" cases passed");
    }
}
