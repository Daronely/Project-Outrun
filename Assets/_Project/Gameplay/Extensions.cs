using UnityEngine;
namespace Outrun {
public interface ITrafficAgent {void SetRoute(RoadGraph graph,RoadGraph.Point destination);}
public interface IPursuitAgent : ITrafficAgent {void Pursue(VehicleController suspect,int wantedLevel);}
public interface ISight {bool Visible(Vector3 from,Vector3 to);}
public interface IEscapeZone {bool Contains(Vector3 location);}
public interface IRoadblock {void Deploy(RoadGraph.Edge link);}
public interface IObjective {bool Complete {get;} void Tick(Vector3 vehiclePosition);}
public interface IDamage {void Apply(Vector3 impulse,Vector3 point);}
public interface IUpgrade {void Apply(VehicleConfiguration runtimeConfig);}
public interface IGarage {VehicleController Spawn(string model,Pose pose);}
}
