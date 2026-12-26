extends RefCounted
## Route a simulated joystick around existing trees and rocks. No teleports.
static func route(g:RefCounted,to:Vector2,margin:int=10,partial:bool=false)->PackedVector2Array:
	var a:=Vector2i((g.position*2).round())
	var b:=Vector2i((to*2).round())
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(a,Vector2i.ONE).expand(b).grow(margin)
	grid.cell_size=Vector2.ONE*0.5
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for y in range(grid.region.position.y,grid.region.end.y):
			var p:=Vector2(x,y)/2
			if not g.island.clear_at(p,g.RADIUS+0.12) or g.site.blocked(p,g.RADIUS+0.12):grid.set_point_solid(Vector2i(x,y))
	grid.set_point_solid(a,false)
	grid.set_point_solid(b,false)
	var list:=grid.get_id_path(a,b,partial)
	var result:=PackedVector2Array()
	for i in range(1,list.size()):
		if i==list.size()-1 or list[i]-list[i-1]!=list[i+1]-list[i]:result.append(Vector2(list[i])/2)
	return result
