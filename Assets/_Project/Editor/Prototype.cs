using System;
using System.IO;
using System.Linq;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditor.Build.Reporting;
using Object=UnityEngine.Object;

namespace Outrun {
public static class Prototype {
    const string Root="Assets/_Project/Generated/";
    public const string Scene="Assets/_Project/Scenes/Drive.unity";
    static T Asset<T>(string file,Func<T> create) where T:Object {
        string path=Root+file;
        var existing=AssetDatabase.LoadAssetAtPath<T>(path);
        if(existing)return existing;
        var asset=create();AssetDatabase.CreateAsset(asset,path);return asset;
    }
    static Material Paint(string name,string hex){
        return Asset(name+".mat",()=>{
            ColorUtility.TryParseHtmlString("#"+hex,out Color color);
            var shader=Shader.Find("Universal Render Pipeline/Lit");
            if(!shader)throw new InvalidOperationException("URP Lit missing. Check Package Manager.");
            var material=new Material(shader){enableInstancing=true};
            material.SetColor("_BaseColor",color);material.SetFloat("_Smoothness",.19f);return material;
        });
    }
    static Material WindowsGlass(){
        return Asset("Glass.mat",()=>{
            var glass=new Material(Shader.Find("Universal Render Pipeline/Lit"));
            glass.SetFloat("_Surface",1);glass.SetFloat("_ZWrite",0);
            glass.SetFloat("_SrcBlend",(float)BlendMode.SrcAlpha);
            glass.SetFloat("_DstBlend",(float)BlendMode.OneMinusSrcAlpha);
            glass.SetOverrideTag("RenderType","Transparent");
            glass.EnableKeyword("_SURFACE_TYPE_TRANSPARENT");
            glass.SetShaderPassEnabled("ShadowCaster",false);glass.renderQueue=(int)RenderQueue.Transparent;
            glass.SetColor("_BaseColor",new Color(.14f,.22f,.28f,.18f));
            return glass;
        });
    }
    static void Pipeline(){
        const string prefix="UnityEngine.Rendering.Universal.";
        Type Get(string type)=>Type.GetType(prefix+type+", Unity.RenderPipelines.Universal.Runtime",true);
        var renderer=Asset("Forward.asset",()=>ScriptableObject.CreateInstance(Get("UniversalRendererData")));
        var pipeline=Asset("Road.asset",()=>{
            var type=Get("UniversalRenderPipelineAsset");
            var factory=type.GetMethod("Create",new[]{Get("ScriptableRendererData")});
            if(factory==null)throw new MissingMethodException("Use Unity 6000.0.62f1 with URP 17.0.4");
            var asset=(RenderPipelineAsset)factory.Invoke(null,new object[]{renderer});
            var settings=new SerializedObject(asset);
            settings.FindProperty("m_ShadowDistance").floatValue=110;
            settings.FindProperty("m_MainLightShadowsSupported").boolValue=true;
            settings.ApplyModifiedPropertiesWithoutUndo();
            return asset;
        });
        GraphicsSettings.defaultRenderPipeline=pipeline;QualitySettings.renderPipeline=pipeline;
    }
    [MenuItem("Tools/Project Outrun/Generate Playable Prototype")]
    public static void Generate(){
        if(EditorApplication.isPlayingOrWillChangePlaymode)throw new InvalidOperationException("Exit Play mode first");
        if(!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo())return;
        Directory.CreateDirectory(Root);Directory.CreateDirectory("Assets/_Project/Scenes");
        AssetDatabase.Refresh(); Pipeline();
        var c=Asset("Kestrel.asset",()=>{
            var config=ScriptableObject.CreateInstance<VehicleConfiguration>();
            config.steering=new AnimationCurve(new Keyframe(0,35),new Keyframe(35,24),new Keyframe(85,10),new Keyframe(155,5.4f),new Keyframe(250,3.4f));
            return config;
        });
        var trim=Paint("Basalt","171D24");var white=Paint("Chalk","F8F9F6");
        var red=Paint("Lens","FC2924");var concrete=Paint("Concrete","ADB4BA");
        var body=Paint("Mandarin","FA5522"); var beacon=Paint("Gate","11F5B0");
        var prefab=AssetDatabase.LoadAssetAtPath<GameObject>(Root+"Kestrel.prefab");
        if(!prefab){
            var temp=CoupeFactory.Make(c,body,trim,concrete,red,white,WindowsGlass());
            prefab=PrefabUtility.SaveAsPrefabAsset(temp.gameObject,Root+"Kestrel.prefab");
            Object.DestroyImmediate(temp.gameObject);
        }
        if(!File.Exists(Scene)){
            var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
            var car=((GameObject)PrefabUtility.InstantiatePrefab(prefab)).GetComponent<VehicleController>();
            car.transform.position=ProvingGround.Starts[0]+Vector3.up*.18f;
            var city=new GameObject("Districts").AddComponent<City>();
            city.driver=car.transform;city.asphalt=Paint("Asphalt","393F46"); city.wet=Paint("Wet","657D89");
            city.white=white;city.concrete=concrete;
            city.walls=new[]{Paint("Shell A","858D97"),Paint("Shell B","9CA5AC"),Paint("Shell C","B7BCC0")};
            var rig=new GameObject("Main Camera"){tag="MainCamera"}.AddComponent<DriverCamera>();
            rig.transform.position=car.transform.position+new Vector3(0,2.4f,-5.5f);
            rig.gameObject.AddComponent<AudioListener>();rig.car=car;
            var lens=rig.GetComponent<Camera>(); lens.clearFlags=CameraClearFlags.SolidColor;
            lens.backgroundColor=new Color(.76f,.81f,.86f);lens.fieldOfView=65;
            var sun=new GameObject("Sun").AddComponent<Light>();sun.type=LightType.Directional;
            sun.shadows=LightShadows.Soft;sun.intensity=1.3f;sun.transform.rotation=Quaternion.Euler(48,-34,0);
            RenderSettings.sun=sun;RenderSettings.ambientMode=AmbientMode.Flat;
            RenderSettings.ambientLight=new Color(.65f,.68f,.73f);
            RenderSettings.fog=true;RenderSettings.fogMode=FogMode.Linear;
            RenderSettings.fogStartDistance=190;RenderSettings.fogEndDistance=590;RenderSettings.fogColor=lens.backgroundColor;
            var session=new GameObject("Drive").AddComponent<Session>();
            session.sound=car.gameObject.AddComponent<EngineSound>();session.sound.car=car;
            session.city=city;session.car=car;session.rig=rig;session.beacon=beacon;
            if(!EditorSceneManager.SaveScene(scene,Scene))throw new IOException(Scene);
        }else EditorSceneManager.OpenScene(Scene);
        var other=EditorBuildSettings.scenes.Where(s=>s.path!=Scene);
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(Scene,true)}.Concat(other).ToArray();
        AssetDatabase.SaveAssets();Validate();
    }
    public static void Validate(){
        var graph=RoadGraph.Generate();graph.Validate();
        var car=Object.FindFirstObjectByType<VehicleController>();
        if(!car || !car.config || car.wheels.Length!=4 || car.wheels.Any(w=>!w) || !car.rack ||
           !Object.FindFirstObjectByType<DriverCamera>() || !Object.FindFirstObjectByType<Session>())
            throw new InvalidOperationException("Incomplete generated scene");
        Debug.Log($"Outrun scene validated. {graph.nodes.Count} nodes, {graph.edges.Count} links.");
    }
    [MenuItem("Tools/Project Outrun/Build Windows x64")]
    public static void Windows(){
        Generate();
        if(!BuildPipeline.IsBuildTargetSupported(BuildTargetGroup.Standalone,BuildTarget.StandaloneWindows64))
            throw new InvalidOperationException("Install Windows Build Support for Unity 6000.0.62f1");
        Directory.CreateDirectory("Build/Windows");
        var report=BuildPipeline.BuildPlayer(new[]{Scene},"Build/Windows/Outrun.exe",BuildTarget.StandaloneWindows64,BuildOptions.None);
        if(report.summary.result!=BuildResult.Succeeded)throw new Exception("Windows build failed: "+report.summary.result);
        Debug.Log("Windows build successful: "+report.summary.totalSize+" bytes");
    }
}
}
