using UnityEngine;

namespace Outrun {
[CreateAssetMenu(menuName="Outrun/Coupe")]
public sealed class VehicleConfiguration : ScriptableObject {
    [Header("Chassis • SI")]
    public float mass=1450, radius=.34f, wheelbase=2.7f, track=1.57f;
    public Vector3 centre=new(0,.485f,.08f), inertia=new(2250,2520,620);
    public float travel=.32f, spring=38000, damper=4200, rollBar=5400;
    [Header("Driveline • R N 1 … 6")]
    public float[] ratios={-3.1f,0,3.54f,2.18f,1.56f,1.22f,1,.84f};
    public float finalDrive=3.85f, efficiency=.9f, shiftSeconds=.21f, idle=850, limit=7000;
    public float engineInertia=.24f, engineDrag=46, differential=2.4f;
    public AnimationCurve torque=new(new Keyframe(850,200),new Keyframe(2500,355),
        new Keyframe(4100,420),new Keyframe(5300,409),new Keyframe(6200,365),new Keyframe(7000,298));
    [Header("Contact")]
    public float brake=5400, bias=.63f, parking=3000, longitudinal=1.14f, lateral=1.11f;
    public float drag=.57f, downforce=.29f, rolling=.014f;
    [Header("Steering • km/h")]
    public AnimationCurve steering=AnimationCurve.Linear(0,35,250,3);
    public float keyRate=3, returnRate=5, stickRate=8, counterGain=.32f;
    [Header("Camera")]
    public float distance=5.5f,height=2.2f,extra=1.5f,fov=65,fastFov=78,insideFov=74;
    public float yawDamping=6, follow=.08f, anticipation=.48f, recenter=4, shake=.045f;
}
}
