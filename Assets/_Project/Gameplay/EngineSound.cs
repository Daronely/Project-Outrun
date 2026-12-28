using UnityEngine;
namespace Outrun {
[RequireComponent(typeof(AudioSource))]
public sealed class EngineSound : MonoBehaviour {
    public VehicleController car;
    public float volume=.28f;
    volatile float hz=45,load,skid,gain;
    int sampleRate;
    double phase;
    uint rng=21;
    float low;
    void Start(){
        sampleRate=AudioSettings.outputSampleRate;
        var s=GetComponent<AudioSource>(); s.loop=true;s.spatialBlend=0;
        s.clip=AudioClip.Create("Engine bus",sampleRate,1,sampleRate,false);s.Play();
    }
    void Update(){
        hz=car.gearbox.Rpm/20; load=car.throttle;gain=Time.timeScale>0?volume:0;
        float slip=0;
        for(int i=0;i<4;i++)if(car.loads[i]>0)slip=Mathf.Max(slip,Mathf.Max(Mathf.Abs(car.hits[i].sidewaysSlip),Mathf.Abs(car.hits[i].forwardSlip)));
        skid=Mathf.InverseLerp(.25f,.9f,slip)*Mathf.Clamp01(car.Kmh/32);
    }
    void OnAudioFilterRead(float[] data,int channels){
        if(sampleRate<=0)return;
        double step=hz*6.283185307/sampleRate;
        for(int i=0;i<data.Length;i+=channels){
            phase+=step; if(phase>12.566370614)phase-=12.566370614;
            rng=unchecked(rng*1664525u+1013904223u);
            float noise=rng/2147483648f-1;low+=(noise-low)*.22f;
            float tone=(float)(System.Math.Sin(phase)+.36*System.Math.Sin(phase*2)+.18*System.Math.Sin(phase*.5));
            float output=gain*((.19f+.35f*load)*tone+skid*low);
            for(int j=0;j<channels;j++)data[i+j]=output;
        }
    }
}
}
