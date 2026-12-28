using UnityEngine;
using System.Collections.Generic;
namespace Outrun {
// Single material, indexed quads. Each static city block owns a small batch.
public sealed class Geometry {
    readonly List<Vector3> verts=new();
    readonly List<int> tris=new();
    public void Quad(Vector3 a,Vector3 b,Vector3 c,Vector3 d){
        int n=verts.Count;
        verts.Add(a);verts.Add(b);verts.Add(c);verts.Add(d);
        tris.Add(n);tris.Add(n+1);tris.Add(n+2);tris.Add(n);tris.Add(n+2);tris.Add(n+3);
    }
    public void Stripe(Vector3 a,Vector3 b,float width=.14f,float offset=0){
        var right=Vector3.Cross(Vector3.up,b-a).normalized;
        a+=right*offset+Vector3.up*.016f; b+=right*offset+Vector3.up*.016f;
        right*=width*.5f;
        Quad(a-right,b-right,b+right,a+right);
    }
    public void Solid(Transform root,Vector3 centre,Vector3 size,bool collision=true){
        var x=Vector3.right*size.x*.5f; var z=Vector3.forward*size.z*.5f;
        var y=Vector3.up*size.y*.5f;
        Vector3 a=centre-x-z,b=centre-x+z,c=centre+x+z,d=centre+x-z;
        Quad(a+y,b+y,c+y,d+y); Quad(a-y,d-y,c-y,b-y);
        Quad(a-y,a+y,d+y,d-y); Quad(d-y,d+y,c+y,c-y);
        Quad(c-y,c+y,b+y,b-y); Quad(b-y,b+y,a+y,a-y);
        if(collision){
            var box=root.gameObject.AddComponent<BoxCollider>(); box.center=centre; box.size=size;
        }
    }
    public GameObject Bake(Transform root,string label,Material mat,bool collider=false){
        if(verts.Count==0)return null;
        var go=new GameObject(label); go.transform.SetParent(root,false);
        var mesh=new Mesh{name=label,indexFormat=verts.Count>65535?UnityEngine.Rendering.IndexFormat.UInt32:UnityEngine.Rendering.IndexFormat.UInt16};
        mesh.SetVertices(verts); mesh.SetTriangles(tris,0); mesh.RecalculateNormals();
        go.AddComponent<MeshFilter>().sharedMesh=mesh;
        go.AddComponent<MeshRenderer>().sharedMaterial=mat;
        if(collider)go.AddComponent<MeshCollider>().sharedMesh=mesh;
        return go;
    }
}
}
