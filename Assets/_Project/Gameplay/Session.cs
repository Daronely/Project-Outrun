using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.Profiling;
namespace Outrun {
public sealed class Session : MonoBehaviour {
    public VehicleController car;
    public City city;
    public DriverCamera rig;
    public EngineSound sound;
    public Material beacon;
    Circuit circuit;
    DriverInput keys;
    bool stats,debug;
    int page;
    float frame=.016f;
    Vector3 safe;
    float yaw;
    Vector2 scroll;
    Recorder physics;
    GUIStyle text,title,small;
    Texture2D map;
    BoxCollider[] hull;
    void MakeMap(){
        const int size=512;
        map=new Texture2D(size,size,TextureFormat.RGBA32,false);
        var pixels=new Color32[size*size];
        for(int i=0;i<pixels.Length;i++)pixels[i]=ink;
        foreach(var edge in city.graph.edges){
            var a=City.V(edge.a);var b=City.V(edge.b);
            int steps=Mathf.CeilToInt((a-b).magnitude/4);
            for(int j=0;j<=steps;j++){
                var p=Vector3.Lerp(a,b,(float)j/steps);
                int x=256+Mathf.RoundToInt(p.x/8),y=256+Mathf.RoundToInt(p.z/8);
                var color=edge.lanes>2?new Color32(165,183,199,255):new Color32(90,112,134,255);
                int k=x+y*size;
                pixels[k]=pixels[k+1]=pixels[k+size]=pixels[k+size+1]=color;
            }
        }
        map.SetPixels32(pixels);map.Apply(false,true);
    }
    void DrawMap(){
        const float scale=196f/4096;
        GUI.DrawTexture(new Rect(1056,22,196,196),map);
        Vector2 Pixel(Vector3 p)=>new(1154+p.x*scale,120-p.z*scale);
        var pos=Pixel(car.transform.position);
        if(circuit.Active){
            var goal=Pixel(circuit.Target);
            RectFill(goal.x-4,goal.y-4,8,8,mint);
        }
        var matrix=GUI.matrix;GUIUtility.RotateAroundPivot(car.transform.eulerAngles.y,pos);
        RectFill(pos.x-4,pos.y-4,8,8,new Color(1,.37f,.1f));
        RectFill(pos.x-1,pos.y-11,2,9,Color.white);GUI.matrix=matrix;
    }
    readonly Color ink=new(.035f,.055f,.075f,.92f),mint=new(.32f,1,.8f);
    void Awake(){Time.fixedDeltaTime=.01f;Time.maximumDeltaTime=.12f; Application.targetFrameRate=120;}
    void Start(){
        MakeMap();hull=car.GetComponents<BoxCollider>();keys=car.input; circuit=new Circuit(beacon);
        physics=Recorder.Get("Physics.Simulate"); if(physics.isValid)physics.enabled=true;
        Travel(0);
    }
    void OnDestroy(){
        if(physics!=null && physics.isValid)physics.enabled=false;
        Time.timeScale=1;Cursor.lockState=CursorLockMode.None;Cursor.visible=true;
    }
    void Menu(int n){
        page=n;Time.timeScale=n==0?1:0;Cursor.visible=n!=0;
        Cursor.lockState=n==0?CursorLockMode.Locked:CursorLockMode.None;
    }
    void Travel(int n){
        circuit.Cancel(); safe=ProvingGround.Starts[n];yaw=ProvingGround.Heading(n);Recover();Menu(0);
    }
    void Recover(){
        city.Stream(safe,true);car.Spawn(safe,yaw);rig.Cut();
    }
    void Update(){
        frame=Mathf.Lerp(frame,Time.unscaledDeltaTime,.07f);
        if(car.testMode || keys.Binding)return;
        if(keys.Tap("Pause"))Menu(page==0?1:0);
        if(keys.Tap("Locations"))Menu(page==2?0:2);
        if(page!=0)return;
        if(keys.Tap("Recover"))Recover();
        if(keys.Tap("Challenge")){Travel(0);circuit.Start();}
        if(keys.Tap("Telemetry"))stats=!stats;
        if(keys.Tap("Debug"))debug=!debug;
    }
    void FixedUpdate(){
        if(circuit==null)return;
        var t=car.transform; circuit.Tick(t.position);
        if(t.position.y< -4)Recover();
        if((safe-t.position).sqrMagnitude>144 && t.up.y>.94f && car.loads[0]>0 && car.loads[1]>0 &&
            car.loads[2]>0 && car.loads[3]>0 && car.impact==0){
            safe=t.position;yaw=t.eulerAngles.y;
        }
    }
    void RectFill(float x,float y,float w,float h,Color c){
        GUI.color=c;GUI.DrawTexture(new Rect(x,y,w,h),Texture2D.whiteTexture);GUI.color=Color.white;
    }
    void Label(float x,float y,string s,GUIStyle style=null,float w=820)=>GUI.Label(new Rect(x,y,w,54),s,style??text);
    void OnGUI(){
        if(circuit==null)return;
        GUI.matrix=Matrix4x4.Scale(new Vector3(Screen.width/1280f,Screen.height/720f,1));
        if(text==null){
            text=new GUIStyle(GUI.skin.label){fontSize=18,fontStyle=FontStyle.Bold};
            text.normal.textColor=Color.white; title=new GUIStyle(text){fontSize=36};
            small=new GUIStyle(text){fontSize=14,fontStyle=FontStyle.Normal};
        }
        if(page!=0){DrawMenu();return;}
        if(Event.current.type!=EventType.Repaint)return;
        var g=car.gearbox;
        string gear=g.Gear<0?"R":g.Gear==0?"N":g.Gear.ToString();
        int x=rig.cockpit?496:950;
        RectFill(x,565,301,126,ink);
        Label(x+16,569,$"{car.Kmh:000}   {gear}   {(g.Manual?"MT":"AT")}",title);
        Label(x+18,618,$"KM/H       {g.Rpm:0000} RPM    {(car.Hand?"PARK":"")}",small);
        RectFill(x+19,644,260,5,Color.gray);RectFill(x+19,644,260*Mathf.Clamp01(g.Rpm/car.config.limit),5,g.Rpm>6300?Color.red:mint);
        Label(x+18,655,$"{(car.traction?"TCS   ":"")}{(car.abs?"ABS   ":"")}{(car.counter?"COUNTER   ":"")}{(car.steeringAssist?"STEER":"")}",small);
        RectFill(22,22,510,66,ink);RectFill(22,22,4,66,mint);
        if(circuit.Active){
            var v=car.transform.InverseTransformPoint(circuit.Target);
            Label(38,28,$"SECTOR  {circuit.next+1:00} / {Circuit.Route.Length}       {circuit.elapsed:0.00} s      {v.magnitude:0} m");
            Label(38,56,$"BEARING  {Mathf.Atan2(v.x,v.z)*Mathf.Rad2Deg:+0;-0;0}°     ENTER   restart",small);
            var p=rig.Lens.WorldToViewportPoint(circuit.Target+Vector3.up*6);
            if(p.z>0)Label(Mathf.Clamp(1280*p.x-22,8,1210),Mathf.Clamp(720*(1-p.y)-30,5,520),"▼ "+(circuit.next+1));
        }else{
            Label(38,28,circuit.next<0?"OUTRUN    /    FREE DRIVE":$"FINISH   {circuit.elapsed:0.00} s    BEST   {circuit.best:0.00} s");
            Label(38,56,"ENTER   timed route       F3   travel       ESC   settings",small);
        }
        DrawMap();
        if(stats)Telemetry();
        if(debug)DrawPhysics();
    }
    void Telemetry(){
        RectFill(22,102,732,230,ink);
        var b=car.Body;var a=car.acceleration;
        string sim=physics.isValid?$"{physics.elapsedNanoseconds*.000001:0.00} ms":"n/a";
        Label(36,111,$"{1/frame:0} FPS     {frame*1000:0.00} ms     PhysX {sim}     {car.gearbox.Torque:0} Nm      rack {car.angle:0.0}°",small);
        Label(36,136,$"v {b.linearVelocity:F1} m/s     ω {b.angularVelocity:F2} rad/s     lateral {a.x:0.0}   forward {a.z:0.0} m/s²",small);
        Label(36,161,$"gas {car.throttle:0%}    brake {car.braking:0%}    clutch {car.gearbox.Clutch:0%}    world {b.position:F0}",small);
        for(int i=0;i<4;i++){
            var h=car.hits[i];var w=car.wheels[i];var v=b.GetPointVelocity(w.transform.position);
            float slip=Mathf.Atan2(Vector3.Dot(v,h.sidewaysDir),Mathf.Max(.3f,Mathf.Abs(Vector3.Dot(v,h.forwardDir))))*Mathf.Rad2Deg;
            float u=Vector3.Dot(v,h.forwardDir);
            float ratio=(w.rpm*car.config.radius*Mathf.PI/30-u)/Mathf.Max(1,Mathf.Abs(u));
            Label(36,192+i*30,$"{(i<2?"F":"R")}{(i%2==0?"L":"R")}   {(car.loads[i]>0?"ROAD":"AIR")}    {w.rpm:0} rpm     {car.loads[i]:0} N     travel {car.compression[i]:0%}     angle {slip:0.0}°     slip {ratio:0.00}",small);
        }
    }
    void Line(Vector3 a,Vector3 b,Color color){
        var p=rig.Lens.WorldToViewportPoint(a);var q=rig.Lens.WorldToViewportPoint(b);
        if(p.z<=0 || q.z<=0)return;
        Vector2 start=new(p.x*1280,(1-p.y)*720),end=new(q.x*1280,(1-q.y)*720);
        var old=GUI.matrix;GUIUtility.RotateAroundPivot(Vector2.SignedAngle(Vector2.right,end-start),start);
        RectFill(start.x,start.y,(end-start).magnitude,2,color);GUI.matrix=old;
    }
    void DrawPhysics(){
        var p=car.Body.worldCenterOfMass;Line(p,p+car.Body.linearVelocity*.35f,mint);
        Line(p-Vector3.up*.2f,p+Vector3.up*.2f,Color.magenta);
        for(int i=0;i<4;i++){
            var w=car.wheels[i];var h=car.hits[i];
            var end=car.loads[i]>0?h.point:w.transform.position-car.transform.up*.7f;
            Line(w.transform.position,end,Color.yellow);Line(end,end+h.normal*car.loads[i]/3500,Color.red);
            Line(end,end-h.sidewaysDir*h.sidewaysSlip*3,Color.cyan);
        }
        foreach(var e in city.graph.edges){
            var a=City.V(e.a);var b=City.V(e.b);
            if((a-p).sqrMagnitude<90000)Line(a+Vector3.up*.3f,b+Vector3.up*.3f,mint);
        }
        foreach(var box in hull){
            for(int i=0;i<8;i++){
                Vector3 Corner(int n)=>car.transform.TransformPoint(box.center+Vector3.Scale(box.size,new((n&1)-.5f,((n>>1)&1)-.5f,((n>>2)&1)-.5f)));
                for(int k=1;k<=4;k*=2)if((i&k)==0)Line(Corner(i),Corner(i+k),Color.white);
            }
        }
    }
    void DrawMenu(){
        RectFill(0,0,1280,720,new Color(0,0,0,.62f));RectFill(372,36,536,648,ink);
        GUILayout.BeginArea(new Rect(396,52,488,610));
        GUILayout.Label(page==1?"PAUSED":page==2?"FAST TRAVEL":"CONTROLS",title);
        bool Button(string s)=>GUILayout.Button(s,GUILayout.Height(32));
        if(page==1){
            if(Button("Resume"))Menu(0);
            if(Button("Start / restart timed route")){Travel(0);circuit.Start();}
            if(Button("Free drive")){circuit.Cancel();Menu(0);}
            if(Button("Travel to test lane or district"))Menu(2);
            if(Button("Remap controls"))Menu(3);
            car.abs=GUILayout.Toggle(car.abs,"Anti-lock brakes");
            car.traction=GUILayout.Toggle(car.traction,"Traction control");
            car.counter=GUILayout.Toggle(car.counter,"Countersteer");
            car.steeringAssist=GUILayout.Toggle(car.steeringAssist,"Speed-sensitive steering");
            car.gearbox.AutoClutch=GUILayout.Toggle(car.gearbox.AutoClutch,"Auto clutch in manual");
            GUILayout.Label("Engine volume");sound.volume=GUILayout.HorizontalSlider(sound.volume,0,.85f);
            GUILayout.Label("Cockpit field of view");car.config.insideFov=GUILayout.HorizontalSlider(car.config.insideFov,55,95);
            if(Button("Exit game"))Application.Quit();
        }else if(page==2){
            for(int i=0;i<ProvingGround.Names.Length;i++)if(Button(ProvingGround.Names[i]))Travel(i);
        }else{
            GUILayout.Label(keys.Binding?"Press a control • Escape cancels":"Keyboard                                      Gamepad");
            scroll=GUILayout.BeginScrollView(scroll,GUILayout.Height(434));
            foreach(var pair in keys.actions){
                GUILayout.BeginHorizontal();GUILayout.Label(pair.Key,GUILayout.Width(102));
                for(int i=0;i<2;i++)if(GUILayout.Button(pair.Value.GetBindingDisplayString(i),GUILayout.Width(160),GUILayout.Height(28)) && !keys.Binding)keys.Bind(pair.Value,i);
                GUILayout.EndHorizontal();
            }
            GUILayout.EndScrollView();
            if(Button("Restore defaults") && !keys.Binding){keys.Defaults();}
        }
        if(page!=1 && Button("Back") && !keys.Binding)Menu(1);
        GUILayout.EndArea();
    }
}
}
