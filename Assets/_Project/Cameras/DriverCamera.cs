using UnityEngine;
using UnityEngine.InputSystem;
namespace Outrun {
[RequireComponent(typeof(Camera))]
public sealed class DriverCamera : MonoBehaviour {
    public VehicleController car;
    public bool cockpit;
    public Camera Lens {get; private set;}
    Vector3 velocity,head;
    float yaw,orbit,pitch,delay;
    bool snap=true;
    public void Cut(){snap=true; orbit=pitch=0; velocity=Vector3.zero;}
    void Awake(){Lens=GetComponent<Camera>(); Lens.nearClipPlane=.045f; Lens.farClipPlane=1050;}
    void LateUpdate(){
        if(Time.timeScale==0)return;
        var c=car.config; var t=car.transform; float dt=Time.deltaTime;
        if(car.input.Tap("Camera")){cockpit=!cockpit;Cut();}
        var mouse=Mouse.current?.delta.ReadValue()??Vector2.zero;
        var stick=Gamepad.current?.rightStick.ReadValue()??Vector2.zero;
        var look=mouse*.12f+stick*(130*dt);
        if(look.sqrMagnitude>.002f){
            delay=1.2f; orbit+=look.x; pitch=Mathf.Clamp(pitch-look.y,-28,34);
            if(cockpit)orbit=Mathf.Clamp(orbit,-101,101);
        }else if((delay-=dt)<0){
            float r=1-Mathf.Exp(-dt*c.recenter);
            orbit=Mathf.LerpAngle(orbit,0,r); pitch=Mathf.Lerp(pitch,0,r);
        }
        float speed=Mathf.Clamp01(car.Kmh/230);
        Vector3 a=Vector3.ClampMagnitude(car.acceleration,16);
        bool behind=car.input.Held("Behind");
        var jolt=Vector3.up*(Mathf.Sin(Time.time*57)*c.shake*(speed*.09f+car.impact+Mathf.Abs(a.y)*.026f));
        if(cockpit && !behind){
            head=Vector3.Lerp(head,-a*.003f,1-Mathf.Exp(-9*dt));
            transform.position=t.TransformPoint(new Vector3(-.38f,1.151f,-.322f)+head+jolt*.35f);
            var horizon=Quaternion.LookRotation(t.forward,Vector3.up);
            transform.rotation=Quaternion.Slerp(t.rotation,horizon,.42f)*Quaternion.Euler(pitch+3,orbit,0);
            Lens.fieldOfView=c.insideFov; snap=true; return;
        }
        Vector3 flat=Vector3.ProjectOnPlane(car.Body.linearVelocity,Vector3.up);
        var dir=Vector3.Lerp(t.forward,flat.normalized,Mathf.InverseLerp(3,18,car.Forward)*.39f);
        float goal=Mathf.Atan2(dir.x,dir.z)*Mathf.Rad2Deg;
        yaw=snap?goal:Mathf.LerpAngle(yaw,goal,1-Mathf.Exp(-dt*c.yawDamping));
        var rot=Quaternion.Euler(pitch,yaw+orbit+(behind?180:0),0);
        var anchor=t.position+Vector3.up*1.03f;
        var target=anchor+rot*new Vector3(-a.x*.033f,c.height-1.03f,c.distance*-1-speed*c.extra-a.z*.034f);
        Vector3 p=snap||behind?target:Vector3.SmoothDamp(transform.position,target,ref velocity,c.follow);
        Vector3 ray=p-anchor;
        if(Physics.SphereCast(anchor,.24f,ray.normalized,out var hit,ray.magnitude,~(1<<8),QueryTriggerInteraction.Ignore)){
            p=anchor+ray.normalized*Mathf.Max(.24f,hit.distance-.12f); velocity=Vector3.zero;
        }
        transform.position=p+jolt;
        var aim=anchor+rot*Vector3.forward*1.8f+t.right*(car.input.steer*c.anticipation)-Vector3.up*.24f;
        transform.rotation=Quaternion.LookRotation(aim-transform.position);
        Lens.fieldOfView=Mathf.Lerp(c.fov,c.fastFov,speed);
        snap=behind;
    }
}
}
