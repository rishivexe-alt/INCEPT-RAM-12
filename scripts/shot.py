# KLayout screenshots: klayout -z -r shot.py -rd gds=F -rd lyp=F -rd out=PREFIX [-rd zoom=x1,y1,x2,y2] [-rd layers=68/20,69/20] [-rd levels=N]
import pya
v = pya.LayoutView()
v.load_layout(gds, True)
v.load_layer_props(lyp)
v.max_hier()
try:
    v.max_hier_levels = int(levels)
except NameError:
    pass
try:
    keep = set(layers.split(","))
    it = v.begin_layers()
    while not it.at_end():
        n = it.current()
        if not n.has_children():
            n.visible = "%d/%d" % (n.source_layer, n.source_datatype) in keep
        it.next()
except NameError:
    pass
v.set_config("background-color", "#000000")
v.set_config("grid-visible", "false")
box = v.active_cellview().cell.dbbox()
v.zoom_fit()
v.save_image(out + "_full.png", 1800, max(500, int(1800 * box.height() / box.width())))
try:
    x1, y1, x2, y2 = [float(c) for c in zoom.split(",")]
    v.zoom_box(pya.DBox(x1, y1, x2, y2))
    v.save_image(out + "_zoom.png", 1600, int(1600 * (y2 - y1) / (x2 - x1)))
except NameError:
    pass
print("cell", v.active_cellview().cell.name, "size", box.width(), "x", box.height(), "um")
