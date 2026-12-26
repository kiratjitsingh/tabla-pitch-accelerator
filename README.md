# Tabla Pitch Estimation Accelerator

A SystemVerilog hardware implementation of autocorrelation-based
pitch estimation for tabla recordings.

## Architecture

- 16-bit signed audio samples
- 1024-sample frame buffer
- Configurable lag search range
- Shared multiply-accumulate unit
- 42-bit correlation accumulator
- Ready/valid streaming interface

The design calculates autocorrelation scores for candidate lags
and selects the lag with the highest positive score. The hardware outputs the selected lag. Pitch frequency can be
calculated externally as the sample rate divided by the lag.
A lag of zero indicates that no positive correlation was found.

## Verification

The RTL was tested using synthetic periodic signals and 15 frames
extracted from a personal tabla recording sampled at 16 kHz.

RTL lag and correlation outputs were compared against a Python
reference implementation.

All 45 recording-frame comparisons across three lag ranges passed.

## Results

| Lag range | Computation cycles |
|---|---:|
| 32-160 | 111714 |
| 32-40 | 8874 |
| 64-80 | 16082 |

Restricting the search range to 32-40 reduces computation latency
by 92.1%. The appropriate range depends on the expected pitch.
Cycle counts exclude frame loading. Changing the maximum lag
also changes the number of sample pairs evaluated per lag.

The recording analysis also demonstrates octave ambiguity in
raw autocorrelation-based pitch estimation.

## Synthesis and Timing

The computation core was synthesized using Yosys and the Nangate45
standard-cell library. Timing was evaluated using OpenSTA.

| Metric | Result |
|---|---:|
| Cell area (um2) | 3757.25 |
| Target clock frequency | 50 MHz |
| Setup slack (ns) | 17.6511 |
| Hold slack (ns) | 0.0080 |

These pre-layout timing results apply to the computation core,
excluding the frame buffer. The complete estimator did not meet
timing with the register-based frame buffer.

## Running Tests

Requirements: Icarus Verilog and Python 3.

    mkdir -p build
    python3 scripts/reference.py
    python3 scripts/prepare_vectors.py

    iverilog -g2012 -s mac_tb -o build/mac_sim rtl/*.sv tb/mac_tb.sv
    vvp build/mac_sim

    iverilog -g2012 -s pitch_estimator_tb -o build/pitch_sim rtl/*.sv tb/pitch_estimator_tb.sv
    vvp build/pitch_sim

    iverilog -g2012 -s full_frame_tb -o build/full_frame_sim rtl/*.sv tb/full_frame_tb.sv

    while read -r file lag score; do
        vvp build/full_frame_sim +samples="$file" +lag="$lag" +score="$score"
    done < build/vectors/manifest.txt

Recording tests:

    while read -r file lag score; do
        vvp build/full_frame_sim +samples="$file" +lag="$lag" +score="$score"
    done < recording_vectors/manifest.txt

Alternate lag ranges:

    python3 scripts/evaluate_ranges.py

    iverilog -g2012 -s full_frame_tb -Pfull_frame_tb.MIN_LAG=32 -Pfull_frame_tb.MAX_LAG=40 -o build/range_sim rtl/*.sv tb/full_frame_tb.sv

    while read -r file lag score; do
        vvp build/range_sim +samples="$file" +lag="$lag" +score="$score" || exit 1
    done < recording_vectors/manifest-32-40.txt

    iverilog -g2012 -s full_frame_tb -Pfull_frame_tb.MIN_LAG=64 -Pfull_frame_tb.MAX_LAG=80 -o build/range_sim rtl/*.sv tb/full_frame_tb.sv

    while read -r file lag score; do
        vvp build/range_sim +samples="$file" +lag="$lag" +score="$score" || exit 1
    done < recording_vectors/manifest-64-80.txt

## Synthesis

Requires Yosys, OpenSTA and a local copy of Nangate45.lib
in the technology directory.

    bash scripts/synthesize_core.sh
    PERIOD=20 sta -exit scripts/timing_core.tcl
