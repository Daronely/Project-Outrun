using UnityEngine;
using System;
using System.Collections;
using System.Globalization;
using System.IO;
using System.Text;
namespace Outrun {
// Opt-in standalone instrumented run. Uses live PhysX, no position changes within a measurement.
public sealed class TrackRun : MonoBehaviour {
    VehicleController car;
    Session session;
    readonly WaitForFixedUpdate tick=new();
    readonly StringBuilder log=new();
    int frames,failures;
    double start;
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Boot(){
        if(Array.IndexOf(Environment.GetCommandLineArgs(),"-outrunTest")>=0)
            new GameObject("Instrumented run").AddComponent<TrackRun>();
    }
    void Update(){frames++;}
    void Record(string name,float value,bool ok){
        if(!ok)failures++;
        log.AppendLine(name+","+value.ToString("0.000",CultureInfo.InvariantCulture)+","+(ok?"PASS":"CHECK"));
        Debug.Log(name+" "+value);
    }
    IEnumerator ResetLane(int lane){
        var p=ProvingGround.Starts[lane];
        session.city.Stream(p,true);car.Spawn(p,ProvingGround.Heading(lane));session.rig.Cut();
        car.testHand=false;car.gearbox.Manual=false;
        for(int i=0;i<100;i++)yield return tick;
    }
    IEnumerator Start(){
        yield return null;
        session=FindFirstObjectByType<Session>();car=session.car;car.testMode=true;
        log.AppendLine("metric,value,result");
        yield return ResetLane(1);start=Time.realtimeSinceStartupAsDouble;frames=0;
        car.input.gas=1;int count=0;
        while(car.Kmh<100 && count<1600){count++;yield return tick;}
        Record("0-100_seconds",count*.01f,car.Kmh>=100 && count>=550 && count<=650);
        car.input.gas=0; car.input.brake=1;
        float x=car.transform.position.x; count=0;
        while(car.Kmh>1 && count++<700)yield return tick;
        float distance=car.transform.position.x-x;
        Record("braking_m",distance,distance>15 && distance<65 && car.Kmh<=1);
        car.input.brake=0;
        yield return ResetLane(3);
        float maxYaw=0;car.input.gas=.58f;
        for(int i=0;i<750;i++){
            car.input.steer=i<200?0:.48f;
            car.testHand=i>=360 && i<421;
            if(i>=460)car.input.steer=-.15f;
            maxYaw=Mathf.Max(maxYaw,Mathf.Abs(car.Body.angularVelocity.y));
            yield return tick;
        }
        Record("handbrake_peak_yaw_rad_s",maxYaw,maxYaw>.3f && car.transform.up.y>.7f);
        foreach(int lane in new[]{4,5,6,7}){
            yield return ResetLane(lane);
            car.input.gas=.85f; float peak=0;int air=0;
            for(int i=0;i<(lane==7?1400:810);i++){
                peak=Mathf.Max(peak,car.transform.position.y);
                if(car.loads[0]+car.loads[1]+car.loads[2]+car.loads[3]==0)air++;
                yield return tick;
            }
            Record("lane_"+lane+"_peak_height_m",peak,car.transform.up.y>.7f && (lane!=7 || peak>22) && (lane!=5 || air>10));
            if(lane==5)Record("jump_air_seconds",air*.01f,air>10 && car.loads[0]+car.loads[1]+car.loads[2]+car.loads[3]>0);
        }
        yield return ResetLane(0);car.input.gas=.75f;
        for(int i=0;i<2600;i++)yield return tick;
        Record("city_displacement_m",car.transform.position.z+960,car.transform.position.z>0 && car.transform.position.y>-.5f);
        float fps=(float)(frames/(Time.realtimeSinceStartupAsDouble-start));Record("fps_average",fps,fps>=60);
        string file=Path.Combine(Application.persistentDataPath,"TrackRun.csv");
        File.WriteAllText(file,log.ToString());
        Debug.Log("Track report "+file);
        Application.Quit(failures==0?0:2);
    }
}
}
