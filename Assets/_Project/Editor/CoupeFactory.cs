using UnityEngine;
using UnityEditor;
namespace Outrun {
internal static class CoupeFactory {
    static Transform Shape(Transform parent,string name,Vector3 position,Vector3 size,Material paint,float tilt=0, bool cylinder=false){
        var g=GameObject.CreatePrimitive(cylinder?PrimitiveType.Cylinder:PrimitiveType.Cube);
        Object.DestroyImmediate(g.GetComponent<Collider>());
        g.layer=8; g.name=name; g.transform.SetParent(parent,false);
        g.transform.localPosition=position; g.transform.localScale=size;
        g.transform.localRotation=Quaternion.Euler(tilt,0,cylinder?90:0);
        g.GetComponent<Renderer>().sharedMaterial=paint;
        return g.transform;
    }
    public static VehicleController Make(VehicleConfiguration c,Material paint,Material trim,Material steel,Material red,Material white,Material glass){
        var g=new GameObject("Kestrel R6"){layer=8};
        var v=g.AddComponent<VehicleController>(); v.config=c;
        var hull=g.AddComponent<BoxCollider>(); hull.center=new(0,.52f,0); hull.size=new(1.81f,.5f,4.42f);
        var cabin=g.AddComponent<BoxCollider>(); cabin.center=new(0,1.01f,-.21f); cabin.size=new(1.45f,.59f,1.87f);
        var t=g.transform;
        Shape(t,"Sill",new(0,.49f,0),new(1.84f,.52f,1.86f),paint);
        Shape(t,"Underfloor",new(0,.45f,0),new(1.28f,.42f,4.34f),trim);
        Shape(t,"Bonnet",new(0,.746f,1.25f),new(1.82f,.137f,1.79f),paint,4);
        Shape(t,"Deck",new(0,.8f,-1.56f),new(1.84f,.18f,1.27f),paint);
        Shape(t,"Roof",new(0,1.354f,-.24f),new(1.53f,.077f,1.49f),paint);
        Shape(t,"Windshield",new(0,1.065f,.723f),new(1.47f,.76f,.012f),glass,-42);
        Shape(t,"Rear glass",new(0,1.075f,-1.182f),new(1.47f,.67f,.013f),glass,37);
        Shape(t,"Dashboard",new(0,.773f,.51f),new(1.63f,.255f,.39f),trim);
        Shape(t,"Cluster",new(-.38f,.91f,.38f),new(.43f,.12f,.09f),steel);
        for(int s=-1;s<=1;s+=2){
            Shape(t,"Side glass",new(.75f*s,1.075f,-.2f),new(.012f,.51f,1.58f),glass);
            Shape(t,"Seat",new(.39f*s,.763f,-.65f),new(.52f,.8f,.17f),trim,-10);
            Shape(t,"A pillar",new(.748f*s,1.065f,.723f),new(.066f,.79f,.068f),paint,-42);
            Shape(t,"C pillar",new(.75f*s,1.075f,-1.182f),new(.10f,.71f,.22f),paint,37);
            Shape(t,"Door",new(.865f*s,.72f,-.08f),new(.095f,.27f,1.93f),paint);
            Shape(t,"Mirror",new(.97f*s,.93f,.52f),new(.2f,.115f,.14f),trim);
            Shape(t,"Bumper",new(0,.47f,1.99f*s),new(1.84f,.44f,.50f),paint);
            Shape(t,"Diffuser",new(0,.36f,2.218f*s),new(1.67f,.18f,.064f),trim);
            Shape(t,"Rear LED",new(.534f*s,.727f,-2.221f),new(.69f,.10f,.058f),red);
            Shape(t,"Headlamp",new(.65f*s,.656f,2.226f),new(.45f,.105f,.054f),white);
        }
        Shape(t,"Spoiler",new(0,.926f,-2.12f),new(1.83f,.045f,.149f),trim);
        Shape(t,"Plate",new(0,.595f,-2.25f),new(.45f,.12f,.02f),white);
        v.rack=new GameObject("Steering").transform; v.rack.SetParent(t,false); v.rack.localPosition=new(-.38f,.848f,.194f);
        for(int k=0;k<16;k++){
            float a=k*Mathf.PI/8;
            Shape(v.rack,"Rim",new(-Mathf.Sin(a)*.156f,Mathf.Cos(a)*.156f,0),new(.069f,.025f,.026f),trim).localRotation=Quaternion.Euler(0,0,k*22.5f);
        }
        Shape(v.rack,"Spoke",Vector3.zero,new(.3f,.04f,.035f),steel);
        for(int i=0;i<4;i++){
            int side=i%2==0?-1:1;
            var p=new Vector3(side*c.track/2,c.radius,(i<2?1:-1)*c.wheelbase/2);
            var wheel=new GameObject("Suspension "+i){layer=8};
            wheel.transform.SetParent(t,false); wheel.transform.localPosition=p+Vector3.up*.252f;
            v.wheels[i]=wheel.AddComponent<WheelCollider>();
            var rim=new GameObject("Wheel "+i).transform; rim.SetParent(t,false); rim.localPosition=p; v.rims[i]=rim;
            Shape(rim,"Rubber",Vector3.zero,new(c.radius*2,.124f,c.radius*2),trim,0,true);
            Shape(rim,"Alloy",Vector3.zero,new(.464f,.126f,.464f),steel,0,true);
            for(int j=0;j<3;j++)
                Shape(rim,"Spoke",new(side*.128f,0,0),new(.009f,.41f,.045f),trim,60*j);
            for(int k=-4;k<=4;k++){
                float a=k*.34f;
                Shape(t,"Arch",new(side*.89f,.34f+.409f*Mathf.Cos(a),p.z+.409f*Mathf.Sin(a)),new(.09f,.055f,.15f),paint,a*Mathf.Rad2Deg);
            }
        }
        return v;
    }
}
}
