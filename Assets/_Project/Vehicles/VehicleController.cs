using UnityEngine;
namespace Outrun {
[RequireComponent(typeof(Rigidbody))]
public sealed class VehicleController : MonoBehaviour {
    public VehicleConfiguration config;
    public WheelCollider[] wheels=new WheelCollider[4];
    public Transform[] rims=new Transform[4];
    public Transform rack;
    public bool traction=true,abs=true,counter,steeringAssist=true;
    public readonly Transmission gearbox=new();
    public DriverInput input {get; private set;}
    public readonly WheelHit[] hits=new WheelHit[4];
    public readonly float[] loads=new float[4],compression=new float[4];
    public Rigidbody Body {get; private set;}
    public float Kmh=>Body.linearVelocity.magnitude*3.6f;
    public float Forward=>Vector3.Dot(Body.linearVelocity,transform.forward);
    public float WheelRpm=0, angle, throttle, braking, impact;
    public Vector3 acceleration;
    Vector3 previous;
    [System.NonSerialized] public bool testMode,testHand;
    public bool Hand=>testMode?testHand:input.Held("Handbrake");
    void Awake(){
        input=new DriverInput();
        Body=GetComponent<Rigidbody>();
        config=Instantiate(config);
        var c=config;
        Body.mass=c.mass; Body.centerOfMass=c.centre; Body.inertiaTensorRotation=Quaternion.identity;
        Body.inertiaTensor=c.inertia; Body.interpolation=RigidbodyInterpolation.Interpolate;
        Body.collisionDetectionMode=CollisionDetectionMode.ContinuousDynamic;
        Body.linearDamping=0; Body.angularDamping=.08f;
        wheels[0].ConfigureVehicleSubsteps(10,6,3);
        for(int i=0;i<4;i++){
            var w=wheels[i];
            w.transform.localPosition=new((i%2==0?-1:1)*c.track/2,c.radius+c.travel*.5f+.092f,(i<2?1:-1)*c.wheelbase/2);
            w.radius=c.radius; w.mass=23; w.suspensionDistance=c.travel;
            w.suspensionSpring=new JointSpring{spring=c.spring,damper=c.damper,targetPosition=.5f};
            w.forceAppPointDistance=.17f; w.wheelDampingRate=.23f;
            w.forwardFriction=Grip(.29f,.95f,.8f,c.longitudinal);
            w.sidewaysFriction=Grip(.22f,.62f,.76f,c.lateral);
        }
        wheels[0].ResetSprungMasses();
    }
    static WheelFrictionCurve Grip(float peak,float end,float tail,float scale)=>new(){
        extremumSlip=peak,extremumValue=1,asymptoteSlip=end,asymptoteValue=tail,stiffness=scale};
    void Update(){
        if(testMode || Time.timeScale==0 || input.Binding)return;
        input.Read(config);
        if(input.Tap("Traction")) traction=!traction;
        if(input.Tap("Mode")) gearbox.Manual=!gearbox.Manual;
        int delta=(input.Tap("Up")?1:0)-(input.Tap("Down")?1:0);
        if(gearbox.Manual && delta!=0)
            gearbox.Select(gearbox.Gear+delta,WheelRpm,Forward,config.ratios,config.finalDrive,config.limit,config.shiftSeconds);
    }
    void FixedUpdate(){
        var c=config;
        var v=Body.linearVelocity;
        acceleration=Vector3.Lerp(acceleration,transform.InverseTransformDirection((v-previous)/Time.fixedDeltaTime),.15f);
        previous=v; impact=Mathf.MoveTowards(impact,0,Time.fixedDeltaTime*3);
        float speed=Forward;
        bool reverse=!gearbox.Manual && (input.brake>.1f && input.gas<.05f && speed<.5f ||
            gearbox.Gear<0 && (input.gas<.1f || speed<-.5f));
        bool backing=gearbox.Manual?gearbox.Gear<0:reverse;
        throttle=gearbox.Manual?input.gas:backing?input.brake:input.gas;
        braking=gearbox.Manual?input.brake:backing?input.gas:input.brake;
        float side=Vector3.Dot(v,transform.right);
        float correction=counter && speed>5 ? Mathf.Atan2(side,speed)*Mathf.Rad2Deg*c.counterGain:0;
        float max=steeringAssist?c.steering.Evaluate(Kmh):35;
        angle=Mathf.Clamp(input.steer*max+correction,-35,35);
        WheelRpm=(wheels[2].rpm+wheels[3].rpm)*.5f;
        for(int i=0;i<4;i++){
            var w=wheels[i]; bool contact=w.GetGroundHit(out hits[i]);
            loads[i]=contact?hits[i].force:0;
            compression[i]=contact?Mathf.Clamp01(1+(w.transform.InverseTransformPoint(hits[i].point).y+c.radius)/c.travel):0;
            if(traction && contact && i>=2 && Mathf.Abs(hits[i].forwardSlip)>.32f)
                throttle=Mathf.Min(throttle,.32f/Mathf.Abs(hits[i].forwardSlip));
        }
        float drive=gearbox.Step(c,Time.fixedDeltaTime,WheelRpm,speed,throttle,reverse,input.Held("Clutch"));
        float diff=Mathf.Clamp((wheels[2].rpm-wheels[3].rpm)*c.differential,-Mathf.Abs(drive)*.32f,Mathf.Abs(drive)*.32f);
        for(int i=0;i<4;i++){
            var w=wheels[i]; bool front=i<2;
            if(front) w.steerAngle=angle;
            w.motorTorque=front || Hand?0:drive*.5f+(i==2?-diff:diff);
            float brake=braking*c.brake*(front?c.bias:1-c.bias)*.5f;
            if(abs && loads[i]>0 && Mathf.Abs(hits[i].forwardSlip)>.35f && Kmh>9) brake*=.25f;
            w.brakeTorque=!front && Hand?c.parking:brake;
            float grip=loads[i]>0 && hits[i].collider.gameObject.layer==9?.36f:1;
            var lat=w.sidewaysFriction; var lon=w.forwardFriction;
            lat.stiffness=c.lateral*grip*(front?1:Hand?.38f:1.04f)*(1-.32f*Mathf.Clamp01(Mathf.Abs(hits[i].forwardSlip)));
            lon.stiffness=c.longitudinal*grip*(1-.23f*Mathf.Clamp01(Mathf.Abs(hits[i].sidewaysSlip)));
            w.sidewaysFriction=lat; w.forwardFriction=lon;
        }
        for(int i=0;i<4;i+=2){
            float lift=(compression[i]-compression[i+1])*c.rollBar;
            if(loads[i]>0) Body.AddForceAtPosition(transform.up*lift,wheels[i].transform.position);
            if(loads[i+1]>0) Body.AddForceAtPosition(-transform.up*lift,wheels[i+1].transform.position);
        }
        Body.AddForce(-v*v.magnitude*c.drag-transform.up*(speed*speed*c.downforce));
        if(loads[0]+loads[1]+loads[2]+loads[3]>0)
            Body.AddForce(-transform.forward*(c.mass*9.81f*c.rolling*Mathf.Clamp(speed,-1,1)));
    }
    void LateUpdate(){
        for(int i=0;i<4;i++){
            wheels[i].GetWorldPose(out var p,out var q);
            rims[i].SetPositionAndRotation(p,q);
        }
        rack.localRotation=Quaternion.Euler(12,0,-angle*9);
    }
    void OnCollisionEnter(Collision hit){impact=Mathf.Clamp01(hit.relativeVelocity.magnitude/13);}
    public void Spawn(Vector3 p,float yaw){
        Body.position=p+Vector3.up*.18f; Body.rotation=Quaternion.Euler(0,yaw,0);
        Body.linearVelocity=Body.angularVelocity=previous=acceleration=Vector3.zero;
        gearbox.Reset(); input.gas=input.brake=input.steer=0;
        foreach(var w in wheels){w.motorTorque=0; w.brakeTorque=8000; w.rotationSpeed=0;}
        Physics.SyncTransforms();
    }
    void OnDestroy()=>input?.Dispose();
}
}
