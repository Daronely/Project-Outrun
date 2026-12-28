using UnityEngine;
namespace Outrun {
public static class ProvingGround {
    public static readonly string[] Names={"City • South","1000 m / brakes","Slalom","Skidpad / drift","Bumps","Launch ramp","Low grip","Steep grade","Beltway","Ridge","Freight yard","North homes","Hairpins","Roundabout"};
    public static readonly Vector3[] Starts={new(1.8f,0,-960),new(-1490,0,-1190),new(-1480,0,-1290),new(-930,0,-1510),
        new(-770,0,-1370),new(-770,0,-1480),new(-770,0,-1610),new(170,0,-1440),new(0,0,-1884),new(1110,0,-980),new(-1278,0,-450),new(2,0,930),new(1080,0,-1030),new(560,0,1520)};
    public static float Heading(int i)=>i==12?180:i==0 || i>=10?0:90;
    public static void Build(Transform root,Material lane,Material cement,Material surface,Material slick){
        Geometry paint=new(),blocks=new(),hills=new();
        for(int i=-1;i<=1;i+=2){
            paint.Stripe(new(-1530,0,-1190+7*i),new(-180,0,-1190+7*i),.28f);
            blocks.Solid(root,new(-860,.42f,-1190+10*i),new(1300,.84f,.43f));
            for(int j=0;j<20;j++)paint.Stripe(new(-490+j*12,0,-1190+3*i),new(-490+j*12,0,-1190+6*i),.65f);
        }
        for(int i=0;i<=10;i++)paint.Stripe(new(-1490+100*i,0,-1197),new(-1490+100*i,0,-1183),i==10?.9f:.26f);
        for(int i=0;i<16;i++)blocks.Solid(root,new(-1410+22*i,.55f,-1290+2*(i%2)),new(.54f,1.1f,.54f));
        for(int radius=30;radius<=90;radius+=20){
            Vector3 Arc(float a)=>new(-1020+radius*Mathf.Cos(a),0,-1510+radius*Mathf.Sin(a));
            for(int j=0;j<128;j++)paint.Stripe(Arc(j*Mathf.PI/64),Arc((j+1)*Mathf.PI/64),.25f);
        }
        void Profile(float x,float z,int steps,float length,System.Func<float,float> height){
            Vector3 Point(int i,int s)=>new(x+i*length/steps,height((float)i/steps),z+s*6);
            for(int i=0;i<steps;i++){
                hills.Quad(Point(i,-1),Point(i,1),Point(i+1,1),Point(i+1,-1));
                foreach(int s in new[]{-1,1})paint.Stripe(Point(i,s),Point(i+1,s),.22f);
            }
        }
        for(int i=0;i<11;i++)Profile(-720+9*i,-1370,18,3.8f,t=>(.1f+.012f*i)*Mathf.Pow(Mathf.Sin(Mathf.PI*t),2));
        Profile(-696,-1480,40,29,t=>4*t*t);
        Profile(240,-1440,160,260,t=>24*Mathf.Pow(Mathf.Sin(Mathf.PI*t),2));
        Geometry ice=new();
        ice.Solid(root,new(-542,.009f,-1610),new(340,.018f,38),false);
        var pad=ice.Bake(root,"Wet pad",slick);pad.layer=9;
        var col=pad.AddComponent<BoxCollider>();col.center=new(-542,.009f,-1610);col.size=new(340,.018f,38);
        hills.Bake(root,"Suspension lanes",surface,true);
        paint.Bake(root,"Calibration marks",lane); blocks.Bake(root,"Barriers",cement);
    }
}
}
