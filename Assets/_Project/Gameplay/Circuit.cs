using UnityEngine;
namespace Outrun {
public sealed class Circuit : IObjective {
    public bool Complete=>next==Route.Length;
    public static readonly Vector3[] Route={
        new(0,0,-920),new(0,0,-450),new(-470,0,-450),new(-1280,0,-450),
        new(-1280,0,0),new(-1280,0,700),new(-310,0,700),new(0,0,700),
        new(0,0,1210),new(780,0,1210),new(780,0,350),new(780,0,0),new(0,0,0),
        new(0,0,-710),new(0,0,-920)};
    public int next=-1;
    public float elapsed,best=PlayerPrefs.GetFloat("record");
    public bool Active=>next>=0 && next<Route.Length;
    public Vector3 Target=>Route[next];
    readonly Transform gate;
    public Circuit(Material material){
        gate=new GameObject("Sector").transform;
        var shape=new Geometry();
        foreach(int sign in new[]{-1,1})shape.Solid(gate,new(8*sign,2.7f,0),new(.35f,5.4f,.35f),false);
        shape.Solid(gate,new(0,5.4f,0),new(16.35f,.48f,.42f),false);
        shape.Solid(gate,new(0,.026f,0),new(16,.025f,.44f),false);
        shape.Bake(gate,"Beacon",material); Cancel();
    }
    public void Cancel(){next=-1;elapsed=0;gate.gameObject.SetActive(false);}
    public void Start(){next=0;elapsed=0;gate.gameObject.SetActive(true);Move();}
    void Move()=>gate.SetPositionAndRotation(Target,Quaternion.LookRotation(next==0?Vector3.forward:Target-Route[next-1]));
    public void Tick(Vector3 p){
        if(!Active)return;
        if(next>0)elapsed+=Time.fixedDeltaTime;
        var local=gate.InverseTransformPoint(p);
        if(Mathf.Abs(local.z)>1.8f || Mathf.Abs(local.x)>8 || Mathf.Abs(local.y)>5)return;
        next++;
        if(Active)Move();
        else{
            gate.gameObject.SetActive(false);
            if(best==0 || elapsed<best){best=elapsed;PlayerPrefs.SetFloat("record",best);PlayerPrefs.Save();}
        }
    }
}
}
