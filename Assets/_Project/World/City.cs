using System.Collections.Generic;
using UnityEngine;
using static Outrun.RoadGraph;
namespace Outrun {
public sealed class City : MonoBehaviour {
    public Material asphalt,concrete,white,wet;
    public Material[] walls;
    public Transform driver;
    public int seed=72419;
    public float range=630;
    public RoadGraph graph {get; private set;}
    public bool debug;
    sealed class Block {public int i,j; public Vector3 centre; public GameObject root; public bool near;}
    readonly List<Block> blocks=new();
    Vector3 last=new(9999,0,0);
    public static Vector3 V(Point p)=>new(p.x,p.y,p.z);
    void Awake(){
        var ground=new Geometry();
        ground.Solid(transform,new(0,-1,0),new(4100,2,4100));
        ground.Bake(transform,"Continuous base",asphalt);
        ProvingGround.Build(transform,white,concrete,asphalt,wet);
        graph=Generate();
        BuildRoutes();
        for(int i=1;i<X.Length;i++)for(int j=1;j<Z.Length;j++)
            blocks.Add(new Block{i=i,j=j,centre=new((X[i-1]+X[i])*.5f,0,(Z[j-1]+Z[j])*.5f)});
    }
    public void Stream(Vector3 pos,bool immediate=false){
        float Dist(Block b)=>(pos-b.centre).sqrMagnitude;
        if(immediate || (pos-last).sqrMagnitude>900){
            last=pos;
            blocks.Sort((a,b)=>Dist(a).CompareTo(Dist(b)));
            foreach(var b in blocks){
                b.near=Dist(b)<range*range;
                if(b.root && b.root.activeSelf!=b.near)b.root.SetActive(b.near);
            }
        }
        int budget=2;
        foreach(var b in blocks)if(b.near && !b.root){
            if(Dist(b)>340*340 && --budget<0)break;
            BuildBlock(b);
        }
    }
    void Update()=>Stream(driver.position);
    void BuildBlock(Block b){
        int i=b.i,j=b.j;
        var rng=new System.Random(seed+i*137+j);
        b.root=new GameObject($"Block {i}.{j}");var t=b.root.transform;t.SetParent(transform,false);
        float x0=X[i-1]+1.8f*Lanes(X[i-1])+1,x1=X[i]-1.8f*Lanes(X[i])-1;
        float z0=Z[j-1]+1.8f*Lanes(Z[j-1])+1,z1=Z[j]-1.8f*Lanes(Z[j])-1;
        bool industrial=i<=3,homes=j>=9;
        Geometry curb=new(),buildings=new(),details=new();
        float w=x1-x0,d=z1-z0;
        // A central service alley cuts through each block.
        int rows=industrial?1:homes?4:2;
        for(int s=0;s<2;s++){
            float x=x0+w*(.25f+.5f*s);
            curb.Solid(t,new(x,.067f,(z0+z1)/2),new(w*.5f-4,.134f,d));
            for(int k=0;k<rows;k++){
                if(industrial && s==1 || rng.Next(11)==0)continue;
                float z=z0+d*(k+.5f)/rows;
                float h=industrial?rng.Next(9,19):homes?rng.Next(5,13):rng.Next(23,119);
                float width=w*.5f-(industrial?22:homes?29:11), depth=d/rows-(industrial?38:9);
                buildings.Solid(t,new(x,h/2,z),new(width,h,depth));
                details.Solid(t,new(x,h+1,z),new(width*.55f,2,depth*.62f),false);
                details.Solid(t,new(x,3.4f,z),new(width+1,.53f,depth+1),false);
            }
        }
        curb.Bake(t,"Sidewalk",concrete); buildings.Bake(t,"Shell",walls[rng.Next(walls.Length)]);
        var trim=details.Bake(t,"Near details",concrete);
        if(trim){
            var lod=trim.AddComponent<LODGroup>();
            lod.SetLODs(new[]{new LOD(.28f,new Renderer[]{trim.GetComponent<Renderer>()})});lod.RecalculateBounds();
        }
    }
    void BuildRoutes(){
        Geometry lines=new(),bridge=new(),guard=new(),urban=new();
        var ridge=new List<Vector3>();
        foreach(var e in graph.edges){
            var a=V(e.a);var b=V(e.b);
            if(e.district=="Ridge"){
                if(ridge.Count==0)ridge.Add(a); ridge.Add(b); continue;
            }
            if(e.district=="Facility")continue;
            if(e.district=="Rotary" || e.district=="Collector" || e.district=="Switchbacks"){
                if(e.district!="Rotary")lines.Stripe(a,b);
                lines.Stripe(a,b,.2f,-4.5f);lines.Stripe(a,b,.2f,4.5f);
                continue;
            }
            Vector3 dir=(b-a).normalized;
            float margin=e.district=="Belt"?0:9;
            a+=dir*margin;b-=dir*margin;
            float length=(b-a).magnitude;
            lines.Stripe(a,b,.18f);
            for(int n=1;n<e.lanes/2;n++)for(float u=0;u<length;u+=10){
                var end=a+dir*Mathf.Min(length,u+4);
                lines.Stripe(a+dir*u,end,.13f,n*3.6f); lines.Stripe(a+dir*u,end,.13f,-n*3.6f);
            }
            if(e.district=="Belt" || e.district=="Exit"){
                lines.Stripe(a,b,.23f,e.Width/2); lines.Stripe(a,b,.23f,-e.Width/2);
            }
            if(e.district=="Belt"){
                var side=Vector3.Cross(Vector3.up,dir)*13;
                var p=a+side; var q=b+side;
                var box=new GameObject("Outer rail");box.transform.SetParent(transform,false);
                box.transform.SetPositionAndRotation((p+q)/2+Vector3.up*.53f,Quaternion.LookRotation(dir));
                box.AddComponent<BoxCollider>().size=new(.44f,1.06f,length);
                guard.Quad(p,q,q+Vector3.up,p+Vector3.up); guard.Quad(q,p,p+Vector3.up,q+Vector3.up);
            }
        }
        Vector3 left=default,right=default;
        for(int i=0;i<ridge.Count;i++){
            Vector3 p=ridge[i],dir=ridge[Mathf.Min(i+1,ridge.Count-1)]-ridge[Mathf.Max(0,i-1)];
            Vector3 cross=Vector3.Cross(Vector3.up,dir).normalized*5;
            if(i>0){
                if(i==1 || i==ridge.Count-1){
                    lines.Stripe(ridge[i-1],p);lines.Stripe(left,p-cross);lines.Stripe(right,p+cross);
                }else{
                    bridge.Quad(left,p-cross,p+cross,right);
                    lines.Stripe(ridge[i-1],p);lines.Stripe(left,p-cross);lines.Stripe(right,p+cross);
                    if(i>3 && i<ridge.Count-2){
                        bridge.Quad(left,left+Vector3.up,p-cross+Vector3.up,p-cross);
                        bridge.Quad(right,p+cross,p+cross+Vector3.up,right+Vector3.up);
                    }
                }
            }
            if(i%5==0 && p.y>1 && Mathf.Abs(p.z)>14)urban.Solid(transform,new(p.x,p.y/2-.2f,p.z),new(3,p.y-.4f,3));
            left=p-cross;right=p+cross;
        }
        var island=new Geometry();
        for(int k=0;k<64;k++){
            Vector3 Ring(int n)=>new(560+24*Mathf.Cos(n*Mathf.PI/32),.34f,1680+24*Mathf.Sin(n*Mathf.PI/32));
            Vector3 a=Ring(k),b=Ring(k+1),mid=new(560,.34f,1680);
            island.Quad(mid,b,a,mid);
            island.Quad(a,b,b-Vector3.up*.34f,a-Vector3.up*.34f);
        }
        island.Bake(transform,"Rotary centre",concrete,true);
        // Covered industrial cut with open ends and clearance for the centre road.
        urban.Solid(transform,new(-1700,7,0),new(164,1,25));
        for(int k=-1;k<=1;k+=2)urban.Solid(transform,new(-1700,3.25f,k*11),new(164,6.5f,.8f));
        bridge.Bake(transform,"Ridge deck",concrete,true); guard.Bake(transform,"Belt rails",concrete);
        urban.Bake(transform,"Viaduct",concrete);lines.Bake(transform,"Lane paint",white);
    }
}
}
