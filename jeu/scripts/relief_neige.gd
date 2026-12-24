class_name ReliefNeige
extends SnowTerrainHeight
var W: Monde
func height_at(xz: Vector2) -> float: return W.sol(xz.x, xz.y) if W else 0.
