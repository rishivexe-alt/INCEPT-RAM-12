"""Release the locks set by place_array.py (run by scripts/flow.py after design repair)."""
from reader import click_odb, click


@click.command()
@click_odb
def release(reader):
    n = 0
    for obj in list(reader.block.getInsts()) + list(reader.block.getNets()):
        if obj.isDoNotTouch():
            obj.setDoNotTouch(False)
            n += 1
    print(f"[INFO] released {n} cells and nets")


if __name__ == "__main__":
    release()
