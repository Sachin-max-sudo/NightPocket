package in.nightpocket.beta;
import android.content.Context;
import android.graphics.*;
import android.view.View;
/** Decoration and accessible status only. Never drawn over the black shield. */
final class OrbitView extends View {
    private final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
    private String status="",time="";
    private float fraction=1;
    OrbitView(Context c){super(c);setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_YES);}
    void update(String status,String time,float fraction){
        this.status=status;this.time=time;this.fraction=Math.max(0,Math.min(1,fraction));
        setContentDescription(status+", "+time);invalidate();
    }
    @Override protected void onMeasure(int width,int height){
        int w=MeasureSpec.getSize(width);int h=Math.min(w,Math.round(256*getResources().getDisplayMetrics().density));
        setMeasuredDimension(w,resolveSize(h,height));
    }
    @Override protected void onDraw(Canvas c){
        super.onDraw(c);
        float cx=getWidth()/2f,cy=getHeight()/2f,r=Math.min(getWidth(),getHeight())*.43f;
        if(r<=0)return;
        p.setStyle(Paint.Style.FILL);p.setShader(new RadialGradient(cx,cy,r*1.16f,new int[]{0xff182c45,0xff101a29,0xff101c2b},null,Shader.TileMode.CLAMP));
        c.drawCircle(cx,cy,r*1.14f,p);p.setShader(null);
        p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(r*.007f);p.setColor(0xff55728a);c.drawCircle(cx,cy,r*1.065f,p);
        RectF ring=new RectF(cx-r,cy-r,cx+r,cy+r);
        p.setStrokeWidth(r*.105f);p.setColor(0xff344c64);c.drawOval(ring,p);
        p.setStrokeCap(Paint.Cap.ROUND);p.setShader(new LinearGradient(cx-r,cy-r,cx+r,cy+r,new int[]{0xffd6eaff,0xff6d9dc9,0xffb6dfff},null,Shader.TileMode.CLAMP));
        if(fraction>0)c.drawArc(ring,-90,360*fraction,false,p);
        p.setShader(null);p.setStrokeWidth(r*.008f);p.setColor(0xffbddcf9);c.drawCircle(cx,cy,r*1.055f,p);
        double a=Math.toRadians(-90+360*fraction);
        p.setStyle(Paint.Style.FILL);p.setColor(0xffe7f3ff);c.drawCircle(cx+(float)Math.cos(a)*r,cy+(float)Math.sin(a)*r,r*.058f,p);
        float moonY=cy-r*.36f,moonR=r*.23f;
        Path moon=new Path();moon.addCircle(cx,moonY,moonR,Path.Direction.CW);
        Path cut=new Path();cut.addCircle(cx+moonR*.57f,moonY-moonR*.40f,moonR*.88f,Path.Direction.CW);
        moon.op(cut,Path.Op.DIFFERENCE);p.setShader(new LinearGradient(cx-moonR,moonY-moonR,cx+moonR,moonY+moonR,new int[]{0xfff4faff,0xff7dadd2},null,Shader.TileMode.CLAMP));c.drawPath(moon,p);p.setShader(null);
        p.setTextAlign(Paint.Align.CENTER);p.setTypeface(Typeface.create(Typeface.SANS_SERIF,Typeface.BOLD));p.setColor(0xfff1f6fc);
        p.setTextSize(r*.25f);while(p.measureText(status)>r*1.55f)p.setTextSize(p.getTextSize()*.92f);
        c.drawText(status,cx,cy+r*.11f,p);
        p.setTextSize(r*.22f);p.setTypeface(Typeface.create(Typeface.SANS_SERIF,Typeface.NORMAL));
        float pw=Math.max(r*.88f,p.measureText(time)+r*.32f);
        RectF badge=new RectF(cx-pw/2,cy+r*.25f,cx+pw/2,cy+r*.60f);
        p.setColor(0xff263b51);c.drawRoundRect(badge,r*.16f,r*.16f,p);
        p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(r*.007f);p.setColor(0xff6c8daa);c.drawRoundRect(badge,r*.16f,r*.16f,p);
        p.setStyle(Paint.Style.FILL);p.setColor(0xfff1f6fc);c.drawText(time,cx,badge.centerY()-(p.ascent()+p.descent())/2,p);
    }
}
