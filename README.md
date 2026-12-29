<div align="center">

# Hierarchical 12KB RAM: RTL to GDSII

**A 3-bank, 12KB memory taken from Verilog to a routed SkyWater 130 nm layout, entirely with open-source tools.**

[![RTL tests](https://github.com/rishivexe-alt/hierarchical-12kb-ram/actions/workflows/rtl-tests.yml/badge.svg)](https://github.com/rishivexe-alt/hierarchical-12kb-ram/actions/workflows/rtl-tests.yml)
![Verilog](https://img.shields.io/badge/HDL-Verilog-blue)
![PDK](https://img.shields.io/badge/PDK-SkyWater%20130nm-purple)
![Flow](https://img.shields.io/badge/flow-OpenLane%202-orange)

<img src="results/screenshots/06_chip_12kb_full.png" width="760" alt="Routed layout of the 12KB RAM">

*The routed chip: 2592 × 1928 µm. Each column is one 4KB bank, built from four 1KB blocks.*

</div>

## Overview

I wanted to understand what really happens between writing `reg [31:0] mem` and having an actual
chip layout. So instead of using a memory compiler, I built a 12KB RAM from standard cells and
followed it through every stage: RTL, verification, synthesis, floorplanning, placement, routing,
timing, DRC and LVS.

| | |
|---|---|
| **Capacity** | 12KB, organised as 3072 words × 32 bits |
| **Hierarchy** | 3 banks × 4KB, each with 4 blocks × 1KB |
| **Technology** | SkyWater 130 nm (`sky130_fd_sc_hd`) |
| **Clock** | 50 MHz |
| **Read latency** | 1 clock cycle |
| **Gate count** | 183,314 cells |
| **Cell area** | 2,778,246 µm² |
| **Die** | 2592 × 1928 µm (5.0 mm²) |
| **Estimated power** | 6.3 mW (typical corner, default switching activity) |

## Architecture

```mermaid
flowchart TB
    IN["clk, rst_n, en, we<br/>addr[11:0], wdata[31:0]"] --> DEC
    subgraph TOP["ram_12kb_top"]
        DEC["Bank decode: addr[11:10]"]
        DEC --> B0["Bank 0 (4KB)"] & B1["Bank 1 (4KB)"] & B2["Bank 2 (4KB)"]
        B0 & B1 & B2 --> MUX["Read mux"]
    end
    B1 -.->|"addr[9:8]"| BLK["4 × 1KB block<br/>256 words × 32 bits"]
    MUX --> OUT["rdata[31:0], rvalid, err"]
```

| Address bits | Selects |
|---|---|
| `addr[11:10]` | Bank 0 to 2 (3 raises `err`) |
| `addr[9:8]` | 1KB block inside the bank |
| `addr[7:0]` | 32-bit word inside the block |

**Design choices**

- **Two-level clock gating.** One gate for each group of 16 words, then one per word. Only the word
  being written sees a clock edge.
- **Gated write data.** Write data stays quiet in the groups that are not being written.
- **One-hot AND-OR read path** in place of a wide multiplexer, which keeps the read wiring local.
- **Safe address decoding.** Addresses beyond 12KB raise `err`, never write, and read back as zero.
- **Lay out once, place twelve times.** The 1KB block is a hardened macro reused across the chip.

## The interesting part: getting it to route

The first layouts failed. The placer scattered each word's 32 flip-flops across the block, so clock
wiring took over and routing reached 94% usage with every layer overflowing. A bigger die did not help,
because the cause was the structure and not the size.

The fix was to place the memory the way a memory wants to be placed: one word per row next to its own
clock gate, bits lined up in columns, and a control channel down the middle
([`place_array.py`](scripts/place_array.py)).

| 1KB block | Tool placement | Structured array |
|---|---|---|
| Block size | 800 × 800 µm | **784 × 382 µm** (53% smaller) |
| Routing usage | 94.4% | **35.6%** |
| Routing overflow | 59,699 | **0** |

<div align="center">
<img src="results/screenshots/03_block_final_routing_full.png" width="760" alt="Routing of the 1KB block">

*The final 1KB block. The control channel runs down the centre, with the array on both sides.*
</div>

## Results

**Verification**

| Test | Result |
|---|---|
| RTL regression: fill and readback, March C-, out-of-range, random traffic | 20 of 20 runs passed |
| 1KB block: routed netlist on Sky130 cell models | 3 of 3 seeds, 0 errors |
| 12KB chip: routed top-level netlist with RTL block models | 4 of 4 runs, 44,918 checks, 0 errors |

**Physical checks**

| Check | 1KB block | 12KB chip |
|---|---|---|
| Detailed-routing violations | 0 | 0 |
| LVS (Netgen) | Match | Match |
| DRC (KLayout) | 0 | 0 |
| DRC (Magic) | 0 | - |
| Setup violations, 9 corners | 0 | 0 |
| Hold violations, 9 corners | 0 | 0 |

Full tool reports are in [`results/`](results).

## Gallery

| | |
|---|---|
| **Write and read-back across all three banks (GTKWave)** | **12KB top-level schematic (Yosys)** |
| <img src="results/screenshots/01_waveform_gtkwave.png" width="430"> | <img src="results/screenshots/10_schematic_top_12kb.png" width="430"> |
| **4KB bank schematic (Yosys)** | **Top-level routing between the 12 blocks (KLayout)** |
| <img src="results/screenshots/11_schematic_bank_4kb.png" width="430"> | <img src="results/screenshots/05_chip_12kb_top_routing_full.png" width="430"> |
| **Block routing close-up (KLayout)** | **Down to the transistors (KLayout)** |
| <img src="results/screenshots/03_block_final_routing_zoom.png" width="430"> | <img src="results/screenshots/04_block_final_all_layers_zoom.png" width="430"> |

All images, including the first iteration of the block, are in [`results/screenshots/`](results/screenshots).

## Repository layout

```
rtl/          Verilog source: top, bank, block and array cells
tb/           Self-checking testbenches
openlane/     Layout configuration for the block and the chip
scripts/      Simulation, structured placement, layout and demo scripts
results/      GDSII, netlists, reports and screenshots
release/      Complete project as a ZIP, including DEF and SPICE files
```

## Try it

On Ubuntu 24.04 or WSL:

```bash
sudo apt install iverilog verilator gtkwave klayout
git clone https://github.com/rishivexe-alt/hierarchical-12kb-ram.git
cd hierarchical-12kb-ram

bash scripts/sim.sh          # lint and the full RTL regression
```

With the Sky130 PDK installed through [volare](https://github.com/efabless/volare):

```bash
bash scripts/demo.sh wave    # open the waveform in GTKWave
bash scripts/demo.sh chip    # open the 12KB layout in KLayout
bash scripts/demo.sh sim     # simulate the routed chip netlist
```

To rebuild the layout, with Docker:

```bash
bash scripts/run_block.sh myblock
bash scripts/run_top.sh mychip myblock --skip Odb.CheckDesignAntennaProperties --skip Magic.WriteLEF
```

## Tools

| Stage | Tools |
|---|---|
| Simulation and lint | Icarus Verilog, Verilator, GTKWave |
| Synthesis and schematics | Yosys, Graphviz |
| Physical design | OpenLane 2, OpenROAD |
| Timing and power | OpenSTA |
| DRC, LVS and layout viewing | KLayout, Magic, Netgen |

## About me

I'm **Rishi**, an Electronics and Communication Engineering student. I like getting to the *why* behind
a design rather than memorising the *what*, and that curiosity has taken me through RTL design, digital
systems, embedded platforms and real-time communication. This project is a good example: the most
useful lesson came from asking why the layout would not route.

If you work on digital design or open-source silicon, I'd be glad to connect:
[github.com/rishivexe-alt](https://github.com/rishivexe-alt)
