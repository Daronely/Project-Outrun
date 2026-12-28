using System;
namespace Outrun {
public sealed class Transmission {
    public int Gear {get; private set;}=1;
    public bool Manual, AutoClutch=true;
    public float Rpm {get; private set;}=850;
    public float Torque {get; private set;}
    public float Clutch {get; private set;}
    float shift, hold;
    public void Reset(){Gear=1; Rpm=850; Torque=Clutch=shift=hold=0;}
    public bool Select(int next,float wheel,float speed,float[] ratios,float final,float limit,float duration){
        if(next < -1 || next>6 || next==Gear || shift>0 || (next<0 && speed>1) ||
           (next>0 && speed< -1) || Math.Abs(wheel*ratios[next+1]*final)>limit) return false;
        Gear=next; shift=duration; hold=.52f; return true;
    }
    public float Step(VehicleConfiguration c,float dt,float wheel,float speed,float gas,bool reverse,bool pedal){
        shift=Math.Max(0,shift-dt); hold=Math.Max(0,hold-dt);
        if(!Manual && shift<=0){
            int next=Gear;
            if(reverse && speed<.6f) next=-1;
            else if(Gear<=0 && !reverse && speed>-.6f){
                next=1;
                while(next<6 && Math.Abs(wheel*c.ratios[next+1]*c.finalDrive)>c.limit*.86f)next++;
            }
            else if(Gear>0 && hold<=0){
                if(Rpm>3600+gas*3040 && Gear<6) next++;
                else if(Gear>1 && (Rpm<1550 || (gas>.82f && Rpm<3500))) next--;
            }
            Select(next,wheel,speed,c.ratios,c.finalDrive,c.limit,c.shiftSeconds);
        }
        float ratio=c.ratios[Gear+1]*c.finalDrive;
        float shaft=Math.Abs(wheel*ratio);
        float target=Gear==0 || shift>0 || (Manual && pedal) ? 0 :
            (AutoClutch || !Manual) ? Math.Clamp(shaft/2000+gas*.62f,0,1) : 1;
        Clutch=target==0 ? 0 : Math.Min(target,Clutch+dt*6);
        float input=Rpm>=c.limit || shift>0 ? 0 : gas;
        float power=c.torque.Evaluate(Rpm)*input-c.engineDrag*(1-input)*Math.Clamp((Rpm-c.idle)/1200,0,1);
        float coupled=Math.Clamp((Rpm-shaft)*.48f+power,-540,540)*Clutch;
        Rpm=Math.Clamp(Rpm+(power-coupled)*9.5493f*dt/c.engineInertia,c.idle,c.limit+50);
        Torque=coupled;
        return coupled*ratio*c.efficiency;
    }
}
}
