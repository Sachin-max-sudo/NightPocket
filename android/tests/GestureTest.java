package in.nightpocket.beta;
public class GestureTest {
 public static void main(String[] args){
    ExitGesture g=new ExitGesture(32);
    assert ExitGesture.WAIT_MS==2000;
    assert !g.consume();
    g.begin(20,20,40,40);g.move(21,22,43,38);
    assert g.consume();assert !g.consume();
    g.begin(1,2,3,4);g.cancel();assert !g.consume();
    g.begin(1,2,3,4);g.move(50,2,3,4);g.move(1,2,3,4);assert !g.consume();
    g.begin(1,2,3,4);g.move(1,2,27,28);assert !g.consume();
    System.out.println("Gesture state tests passed.");
 }
}
