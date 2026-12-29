using System;
using System.Collections.Generic;

namespace Outrun {
public sealed class RoadGraph {
    public readonly struct Point : IEquatable<Point> {
        public readonly float x,y,z;
        public Point(float east,float north,float height=0){x=east;z=north;y=height;}
        public bool Equals(Point p)=>x==p.x && y==p.y && z==p.z;
        public override bool Equals(object obj)=>obj is Point p && Equals(p);
        public override int GetHashCode()=>HashCode.Combine(x,y,z);
    }
    public sealed class Edge {
        public Point a,b;
        public int lanes,limit;
        public bool bothWays=true;
        public string district;
        public float Width=>lanes*3.6f;
    }
    public readonly Dictionary<Point,List<Edge>> nodes=new();
    public readonly List<Edge> edges=new();
    public static readonly int[] X={-1520,-1280,-1040,-810,-640,-470,-310,-160,0,180,360,560,780,1080};
    public static readonly int[] Z={-980,-710,-450,-230,0,170,350,510,700,930,1210,1510};
    public static int Lanes(int coordinate)=>coordinate%3==0 || coordinate==-980 || coordinate==-1520?4:2;
    public void Link(Point a,Point b,int lanes,int limit,string district){
        if(a.Equals(b))throw new ArgumentException("Zero length link");
        var e=new Edge{a=a,b=b,lanes=lanes,limit=limit,district=district};
        edges.Add(e);
        if(!nodes.ContainsKey(a))nodes.Add(a,new());
        if(!nodes.ContainsKey(b))nodes.Add(b,new());
        nodes[a].Add(e); nodes[b].Add(e);
    }
    public void Validate(){
        var seen=new HashSet<Point>(); var queue=new Queue<Point>();
        queue.Enqueue(new Point(0,0));
        while(queue.Count>0){
            var n=queue.Dequeue(); if(!seen.Add(n))continue;
            foreach(var e in nodes[n]){
                if(e.a.Equals(n))queue.Enqueue(e.b);
                else if(e.bothWays)queue.Enqueue(e.a);
            }
        }
        if(seen.Count!=nodes.Count)throw new InvalidOperationException("Disconnected roads");
    }
    public static RoadGraph Generate(){
        var g=new RoadGraph();
        for(int i=0;i<X.Length;i++) for(int j=0;j<Z.Length;j++){
            int x=X[i],z=Z[j]; Point p=new(x,z);
            string d=x< -810?"Industrial":z>510?"Residential":"Centre";
            if(i>0)g.Link(new Point(X[i-1],z),p,Lanes(z),Lanes(z)==4?70:40,d);
            if(j>0)g.Link(new Point(x,Z[j-1]),p,Lanes(x),Lanes(x)==4?70:40,d);
        }
        // Rounded beltway. Cardinal nodes are also exit junctions.
        Point prev=new(0,-1880);
        void Highway(Point p){g.Link(prev,p,6,130,"Belt");prev=p;}
        for(int k=0;k<4;k++){
            int cx=k==0||k==1?1500:-1500,cz=k<2?(k==0?-1500:1500):k==2?1500:-1500;
            for(int j=0;j<=32;j++){
                double a=(k-1+j/32.0)*Math.PI/2;
                Highway(new Point(cx+(float)Math.Round(Math.Cos(a)*380,3),cz+(float)Math.Round(Math.Sin(a)*380,3)));
            }
            Highway(k==0?new Point(1880,0):k==1?new Point(0,1880):k==2?new Point(-1880,0):new Point(0,-1880));
        }
        g.Link(new(-1520,0),new(-1880,0),4,90,"Exit");
        g.Link(new(0,1510),new(0,1880),4,90,"Exit");
        g.Link(new(0,-1190),new(0,-1880),4,90,"Exit");
        g.Link(new(1080,0),new(1880,0),4,90,"Exit");
        g.Link(new(0,-980),new(0,-1190),2,60,"Facility");
        g.Link(new(0,-1190),new(-1520,-1190),2,120,"Facility");
        prev=new(1080,-980);
        for(int j=0;j<=240;j++){
            double t=j/240.0;
            Point p=new(1440+(float)(184*Math.Sin(6*Math.PI*t)),(float)(-980+2490*t),
                (float)(27*Math.Pow(Math.Sin(Math.PI*t),2)));
            g.Link(prev,p,2,70,"Ridge"); prev=p;
        }
        g.Link(prev,new(1080,1510),2,70,"Ridge");
        // Curved northern collector with a compact one-way rotary.
        Point Ring(int index){
            double a=index*Math.PI/16;
            return new Point((float)Math.Round(560+32*Math.Cos(a),3),(float)Math.Round(1680+32*Math.Sin(a),3));
        }
        for(int i=0;i<32;i++){
            g.Link(Ring(i),Ring((i+1)%32),2,35,"Rotary");g.edges[g.edges.Count-1].bothWays=false;
        }
        g.Link(new(560,1510),Ring(24),2,40,"Collector");
        foreach(int sign in new[]{-1,1}){
            prev=Ring(sign<0?16:0);
            for(int j=1;j<=48;j++){
                double a=j*Math.PI/96;
                Point p=new((float)(560+sign*32+(sign<0?-168:188)*Math.Sin(a)),(float)(1510+170*Math.Cos(a)));
                g.Link(prev,p,2,45,"Collector");prev=p;
            }
        }
        // Linked pair of 180-degree turns on the southern apron.
        prev=new(1080,-980);
        void Bend(Point p){g.Link(prev,p,2,50,"Switchbacks");prev=p;}
        Bend(new(1080,-1560));
        for(int i=1;i<=40;i++){
            double a=Math.PI*i/40;
            Bend(new((float)(1140-60*Math.Cos(a)),(float)(-1560-60*Math.Sin(a))));
        }
        Bend(new(1200,-1230));
        for(int i=1;i<=40;i++){
            double a=Math.PI*i/40;
            Bend(new((float)(1260-60*Math.Cos(a)),(float)(-1230+60*Math.Sin(a))));
        }
        Bend(new(1320,-1670));Bend(new(780,-1670));Bend(new(780,-980));
        g.Validate(); return g;
    }
}
}
