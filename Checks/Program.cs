using System;
using System.Linq;
using Outrun;
// Portable drivetrain fixture only. It does not emulate a tyre or Unity PhysX.
namespace Outrun {
public sealed class VehicleConfiguration {
    public float[] ratios={-3.1f,0,3.54f,2.18f,1.56f,1.22f,1,.84f};
    public float finalDrive=3.85f,efficiency=.9f,shiftSeconds=.21f,idle=850,limit=7000,engineInertia=.24f,engineDrag=46;
    public VehicleConfiguration torque=>this;
    public float Evaluate(float rpm)=>380;
}
}
class Program {
    static int checks;
    static void Check(bool ok,string name){
        if(!ok)throw new Exception(name);
        Console.WriteLine("PASS  "+name);checks++;
    }
    static void Main(){
        var graph=RoadGraph.Generate();graph.Validate();
        Console.WriteLine($"{graph.nodes.Count} nodes, {graph.edges.Count} links");
        Check(graph.nodes.Count>500,"reachable graph");
        Check(graph.edges.All(e=>e.lanes>=2 && e.limit>=30 && e.bothWays==(e.district!="Rotary")),"lane and direction metadata");
        Check(graph.edges.Where(e=>e.district=="Belt").All(e=>graph.nodes[e.a].Count(x=>x.district=="Belt")==2),"closed highway loop");
        Check(graph.edges.Select(e=>(e.a,e.b)).Distinct().Count()==graph.edges.Count,"unique links");
        Check(graph.edges.All(e=>Math.Abs(e.a.y-e.b.y)<.08*Math.Sqrt(Math.Pow(e.a.x-e.b.x,2)+Math.Pow(e.a.z-e.b.z,2))),"grade below 8 percent");
        bool bad=false;
        graph.Link(new(9900,9900),new(9901,9901),2,30,"Test");
        try{graph.Validate();}catch(InvalidOperationException){bad=true;}
        Check(bad,"disconnected graph rejected");
        var c=new VehicleConfiguration();var t=new Transmission();
        bool Select(int i,float wheel=0,float speed=0)=>t.Select(i,wheel,speed,c.ratios,c.finalDrive,c.limit,c.shiftSeconds);
        float Step(float rpm=0,float v=0,float gas=0,bool reverse=false,bool pedal=false)=>t.Step(c,.01f,rpm,v,gas,reverse,pedal);
        Check(!Select(-1,500,18),"unsafe reverse refused");
        Check(!Select(2,1200,43),"over-rev refused");
        Check(Select(0) && !Select(1),"shift lock");
        t.Manual=true;
        for(int i=0;i<100;i++)if(Step(0,0,1)!=0)throw new Exception("Neutral");
        Check(t.Rpm<=7050,"neutral and limiter");
        t.Reset();Check(Step(0,0,1,false,true)==0,"manual clutch disengaged");
        t.Manual=false;t.Reset();
        for(int i=0;i<60;i++)Step(0,0,1,true);
        Check(t.Gear==-1 && Step(0,0,1,true)<0,"automatic reverse torque");
        t.Reset();int max=0;
        for(int i=0;i<4000;i++){
            float wheel=i*.56f;
            Step(wheel,wheel*.0356f,1);
            max=Math.Max(max,t.Gear);
            if(!float.IsFinite(t.Rpm) || t.Rpm<850 || t.Rpm>7050)throw new Exception("Invalid RPM");
        }
        Check(max==6,"six forward gears on imposed wheel-speed sweep");
        t.Reset();Check(Select(0),"neutral selected");
        t.Manual=true;
        for(int i=0;i<30;i++)Step(1650,59);
        t.Manual=false;Step(1650,59);
        Check(t.Gear>=5,"safe return from manual neutral at speed");
        Check(!Select(7) && !Select(-2),"gear range");
        Console.WriteLine($"{checks} checks passed");
    }
}
