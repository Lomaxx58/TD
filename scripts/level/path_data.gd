class_name PathData
extends RefCounted
## Camino suavizado (Catmull-Rom) muestreado, con longitud acumulada.

var pts := PackedVector2Array()
var cum := PackedFloat32Array()
var length := 0.0


static func from_waypoints(wp: PackedVector2Array) -> PathData:
	var p := PathData.new()
	var n := wp.size()
	for i in n - 1:
		var p0: Vector2 = wp[max(i - 1, 0)]
		var p1: Vector2 = wp[i]
		var p2: Vector2 = wp[i + 1]
		var p3: Vector2 = wp[min(i + 2, n - 1)]
		var steps: int = max(3, int(p1.distance_to(p2) / 7.0))
		for s in steps:
			var t := float(s) / steps
			var t2 := t * t
			var t3 := t2 * t
			p.pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	p.pts.append(wp[n - 1])
	p.cum.resize(p.pts.size())
	p.cum[0] = 0.0
	for i in range(1, p.pts.size()):
		p.cum[i] = p.cum[i - 1] + p.pts[i - 1].distance_to(p.pts[i])
	p.length = p.cum[p.pts.size() - 1]
	return p


func _index(d: float) -> int:
	var lo := 0
	var hi := cum.size() - 1
	while lo < hi - 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= d:
			lo = mid
		else:
			hi = mid
	return lo


func sample(d: float) -> Vector2:
	d = clamp(d, 0.0, length)
	var i := _index(d)
	if i >= pts.size() - 1:
		return pts[pts.size() - 1]
	var seg := cum[i + 1] - cum[i]
	var k := 0.0 if seg <= 0.0 else (d - cum[i]) / seg
	return pts[i].lerp(pts[i + 1], k)


func dir_at(d: float) -> Vector2:
	var i := _index(clamp(d, 0.0, length))
	i = min(i, pts.size() - 2)
	return (pts[i + 1] - pts[i]).normalized()


## Distancia mínima de un punto al camino y la distancia recorrida en ese punto.
func closest(p: Vector2) -> Vector2:
	var best := INF
	var best_d := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var ab := b - a
		var l2 := ab.length_squared()
		var k: float = 0.0 if l2 == 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		var q := a + ab * k
		var dd := p.distance_squared_to(q)
		if dd < best:
			best = dd
			best_d = cum[i] + sqrt(l2) * k
	return Vector2(sqrt(best), best_d)


func dist_to(p: Vector2) -> float:
	return closest(p).x
