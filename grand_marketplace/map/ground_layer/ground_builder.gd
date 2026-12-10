extends TileMapLayer
## Fills the ground from ground_map.json (64x48 tiles, 32 px) using ground_tileset.tres.
## Re-run tools/marketplace_generator to regenerate the JSON, or edit cells in code/editor afterwards.

const MAP_JSON := "res://grand_marketplace/map/ground_layer/ground_map.json"
const TILESET := "res://grand_marketplace/tilesets/ground_tileset.tres"

func _ready() -> void:
    tile_set = load(TILESET)
    var data = JSON.parse_string(FileAccess.get_file_as_string(MAP_JSON))
    if typeof(data) != TYPE_DICTIONARY:
        push_error("ground_map.json missing or invalid")
        return
    var rows: Array = data["tiles"]
    for y in rows.size():
        var row: Array = rows[y]
        for x in row.size():
            set_cell(Vector2i(x, y), 0, Vector2i(int(row[x][0]), int(row[x][1])))
