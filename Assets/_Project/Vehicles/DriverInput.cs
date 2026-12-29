using UnityEngine;
using UnityEngine.InputSystem;
using System.Collections.Generic;

namespace Outrun {
public sealed class DriverInput {
    public readonly InputActionMap map=new("Driver");
    public readonly Dictionary<string,InputAction> actions=new();
    public float steer,gas,brake;
    InputActionRebindingExtensions.RebindingOperation operation;
    public bool Binding=>operation!=null;
    public DriverInput(){
        Add("Gas","w","rightTrigger"); Add("Brake","s","leftTrigger");
        Add("Left","a","leftStick/left"); Add("Right","d","leftStick/right");
        Add("Handbrake","space","buttonSouth"); Add("Up","leftShift","rightShoulder");
        Add("Down","leftCtrl","leftShoulder"); Add("Clutch","leftAlt","buttonWest");
        Add("Mode","m","dpad/up"); Add("Camera","c","buttonNorth");
        Add("Behind","b","rightStickPress"); Add("Recover","r","buttonEast");
        Add("Traction","t","dpad/down"); Add("Telemetry","f1","select");
        Add("Debug","f2","dpad/left"); Add("Locations","f3","dpad/right");
        Add("Pause","escape","start"); Add("Challenge","enter","leftStickPress");
        foreach(var a in actions.Values)for(int i=0;i<2;i++){
            string key="controls."+a.name+i;
            if(PlayerPrefs.HasKey(key))a.ApplyBindingOverride(i,PlayerPrefs.GetString(key));
        }
        map.Enable();
    }
    void Add(string name,string key,string pad){
        var action=map.AddAction(name,InputActionType.Value);
        action.AddBinding("<Keyboard>/"+key); action.AddBinding("<Gamepad>/"+pad);
        actions.Add(name,action);
    }
    public bool Tap(string name)=>actions[name].WasPressedThisFrame();
    public bool Held(string name)=>actions[name].IsPressed();
    public void Read(VehicleConfiguration c){
        float axis=actions["Right"].ReadValue<float>()-actions["Left"].ReadValue<float>();
        bool pad=actions["Right"].activeControl?.device is Gamepad || actions["Left"].activeControl?.device is Gamepad;
        steer=Mathf.MoveTowards(steer,axis,Time.deltaTime*(pad?c.stickRate:axis==0?c.returnRate:c.keyRate));
        gas=Mathf.MoveTowards(gas,actions["Gas"].ReadValue<float>(),Time.deltaTime*6);
        brake=Mathf.MoveTowards(brake,actions["Brake"].ReadValue<float>(),Time.deltaTime*10);
    }
    public void Bind(InputAction action,int index){
        map.Disable();
        operation=action.PerformInteractiveRebinding(index).WithControlsHavingToMatchPath(index==0?"<Keyboard>":"<Gamepad>")
            .WithCancelingThrough("<Keyboard>/escape").OnCancel(_=>Finish()).OnComplete(_=>Finish()).Start();
    }
    void Finish(){
        operation.Dispose(); operation=null;
        foreach(var a in actions.Values)for(int i=0;i<2;i++)
            if(a.bindings[i].overridePath!=null)PlayerPrefs.SetString("controls."+a.name+i,a.bindings[i].overridePath);
        PlayerPrefs.Save();map.Enable();
    }
    public void Defaults(){
        map.RemoveAllBindingOverrides();
        foreach(var a in actions.Values)for(int i=0;i<2;i++)PlayerPrefs.DeleteKey("controls."+a.name+i);
        PlayerPrefs.Save();
    }
    public void Dispose(){operation?.Dispose(); map.Dispose();}
}
}
