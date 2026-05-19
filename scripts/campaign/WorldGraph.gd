extends Resource
class_name WorldGraph

# The world map's data: a small graph of WorldNodes connected by WorldEdges.
# One WorldGraph .tres lives at resources/world/main_continent.tres and is
# referenced by WorldMap.tscn.

@export var nodes: Array[WorldNode] = []
@export var edges: Array[WorldEdge] = []


func get_node(node_id: StringName) -> WorldNode:
	for node in nodes:
		if node != null and node.id == node_id:
			return node
	return null


func get_edge(from_id: StringName, to_id: StringName) -> WorldEdge:
	for edge in edges:
		if edge == null:
			continue
		if (edge.from_id == from_id and edge.to_id == to_id) \
				or (edge.from_id == to_id and edge.to_id == from_id):
			return edge
	return null
