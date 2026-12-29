"""OpenLane Classic flow plus the structured array placement.
usage (in the OpenLane container): flow.py <config> <tag> [--from S] [--to S] [--state F] [-c NAME=value]"""
import argparse, glob, os
from openlane.flows import Flow
from openlane.steps import Step
from openlane.steps.odb import OdbpyStep

HERE = os.path.dirname(os.path.abspath(__file__))


@Step.factory.register()
class PlaceArray(OdbpyStep):
    id = "Ram.PlaceArray"
    name = "Structured Array Placement"

    def get_script_path(self):
        return os.path.join(HERE, "place_array.py")


@Step.factory.register()
class ReleaseArray(OdbpyStep):
    id = "Ram.ReleaseArray"
    name = "Release Array Locks"

    def get_script_path(self):
        return os.path.join(HERE, "release_array.py")


Classic = Flow.factory.get("Classic")
ids = [s.id for s in Classic.Steps]
rep = 1 + next(i for i, s in enumerate(ids) if s.startswith("OpenROAD.RepairDesignPostGPL"))
at = next(i for i, s in enumerate(ids) if s.startswith("OpenROAD.GlobalPlacement"))


class RamBlock(Classic):
    Steps = Classic.Steps[:at] + [PlaceArray] + Classic.Steps[at:rep] + [ReleaseArray] + Classic.Steps[rep:]


p = argparse.ArgumentParser()
p.add_argument("config"); p.add_argument("tag")
p.add_argument("--from", dest="frm"); p.add_argument("--to"); p.add_argument("--state"); p.add_argument("--skip", action="append", default=[])
p.add_argument("-c", action="append", default=[], help="NAME=value override")
a = p.parse_args()
state = None
if a.state:
    from openlane.state import State
    state = State.loads(open(a.state).read())
# Only the 1KB block has a storage array to place; the top uses the stock flow
FlowClass = RamBlock if "/block" in os.path.abspath(a.config) else Classic
flow = FlowClass(a.config, pdk="sky130A", scl="sky130_fd_sc_hd", pdk_root=glob.glob("/pdk/volare/sky130/versions/*/sky130A")[0][:-8], design_dir=os.path.dirname(os.path.abspath(a.config)),
                config_override_strings=a.c)
flow.start(tag=a.tag, frm=a.frm, to=a.to, skip=a.skip, with_initial_state=state, overwrite=True)
