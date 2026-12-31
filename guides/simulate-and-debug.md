# Simulate and Debug Hardware

Hardware code usually comes in two parts: the design, and a testbench that drives it. Think of the design as a library and the testbench as the `main` function that calls it. By convention, the testbench for `counter.sv` is `counter_tb.sv`.

This guide uses the small counter in [`examples/counter`](../examples/counter). Your project works the same way, with these names:

| | Counter example | Your project |
|---|---|---|
| List of source files | `file_list.txt` | `file_list.txt` (Phase 1: `file_list.cmd`) |
| Compiled simulation | `counter_tb.out` | `system_tb.out` |
| Waveforms | `counter_tb.vcd` | `simulation_results.vcd` |

## Check, compile, run

```bash
cd examples/counter
verilator --lint-only -Wall --timing -f file_list.txt    # 1. look for mistakes
iverilog -g2012 -o counter_tb.out -c file_list.txt       # 2. compile
vvp -n counter_tb.out                                    # 3. run
```

```
VCD info: dumpfile counter_tb.vcd opened for output.
(90) count = 5
PASS
counter_tb.sv:40: $finish called at 90 (1s)
```

1. **Verilator** only checks the code here. It gives much better error messages than Icarus and finds mistakes that Icarus accepts.
2. **Icarus Verilog** compiles it. `-g2012` turns on SystemVerilog, and `-c` names the file that lists your source files. When you add a source file, add it to that list.
3. **`vvp`** runs the simulation. With `-n`, Ctrl-C ends it. Without `-n`, Ctrl-C gives you a prompt, where you type `finish` to leave.

In your project repo, one script does all of this. It builds `init.mem` from the program you name, runs the three steps, and shows the lines of the log that matter most:

```bash
./run_sim.sh mytest
```

### Which messages matter?

Verilator with `-Wall` is strict, and working project code can still produce warnings. Fix every `%Error-...`, then look for these:

| Message | What it usually means |
|---|---|
| `IMPLICIT` | A signal name is misspelled or not declared |
| `LATCH` | A signal isn't given a value on every path through an `always_comb` block |
| `WIDTHEXPAND`, `WIDTHTRUNC` | Two sides of a connection have different sizes |
| `UNDRIVEN` | Nothing sets this signal |
| `UNUSEDSIGNAL` | Nothing reads this signal. Often harmless, but it can reveal a missed connection |
| `ENUMVALUE` | A plain number is assigned to an enum. Use one of its names |

`%Error: Exiting due to N warning(s)` only means that there were warnings.

From Icarus:

| Message | What it means |
|---|---|
| `Unknown module type: counter` | That module's file isn't in your file list, or its name is misspelled |
| `This assignment requires an explicit cast` | The same problem as `ENUMVALUE` |
| `Unable to open init.mem for reading` | The file doesn't exist in the folder you're running from |
| `Port 1 (x) ... expects 8 bit(s), given 1` | A connection has the wrong size, often because of a misspelled name |
| `$display cannot be synthesized` | You can ignore this. It only matters when building a real chip |
| `constant selects in always_* processes are not currently supported` | Usually harmless in simulation. Moving the slice to an `assign` avoids it |

## Read the log

Save the output, then search it:

```bash
vvp -n system_tb.out > out.log
grep "Register" out.log
```

- The number in parentheses, such as `(65)`, is the simulation time. The project's clock has a period of 10.
- Within one time step, lines from different stages can appear in any order, because the stages all run at once. Use the times and the PC to follow an instruction, not the order of the lines.
- After your program ends, the processor keeps fetching empty memory (`00000000`). You can ignore those lines.

To print a value of your own, use `$display`. `%h` is hex, `%0d` is decimal, `%b` is binary, and `%0t` is for `$time`:

```systemverilog
always_ff @(posedge clk) begin
    $display("(%0t) count=%h next_count=%h", $time, count, next_count);
end
```

## Look at waveforms

A waveform shows every signal at every moment, including the internal ones that the log doesn't print. These lines in the testbench record it:

```systemverilog
initial begin
    $dumpfile("counter_tb.vcd");    // file to write
    $dumpvars(0, counter_tb);       // this module and everything inside it
end
```

Open the file with the name given to `$dumpfile`:

```bash
gtkwave counter_tb.vcd
```

**To show every signal,** right-click the top module, choose **Recurse Import**, then **Append**, and confirm with **Yes**. On a Mac trackpad, right-click with two fingers.

![GTKWave menu: right-click the top module, then Recurse Import, then Append](../images/gtkwave-append.png)

**To fit the whole run on screen,** click the Zoom Fit button, the fifth button from the left in the toolbar.

![GTKWave showing the counter's signals](../images/gtkwave-waves.png)

Try reading this one. `next_count` is combinational, so it changes as soon as `enable` does, at time 10. `count` is a register, so it waits for the next rising clock edge, at time 15. The same signal can appear twice, once in the testbench and once inside the module.

For the project, a few well-chosen signals are easier to read than all of them:

- Click a module on the left, then double-click a signal below it to add it. Drag the names to reorder them.
- Click in the waveform to place the marker. Each signal's value at that time appears beside its name.
- Right-click a signal name and use **Data Format** to switch between hex, decimal, and binary.
- Save your selection with **File > Write Save File** (on Linux, the menus are under the ☰ button), then reopen it with `gtkwave simulation_results.vcd mysignals.gtkw`.
- After you run the simulation again, use **File > Reload Waveform** to keep your layout.

`surfer counter_tb.vcd` is a more modern viewer, and it also [runs in your browser](https://app.surfer-project.org/).

## A debugging routine

When a result is wrong, work backward from it:

1. **Make the test small.** Cut the program down to the fewest instructions that still go wrong.
2. **Say what should happen.** Write down the value you expect, and in which clock cycle.
3. **Find the first wrong value.** Look at the earliest one, because later errors are often caused by it.
4. **Go to that cycle in the waveform,** and look at the logic that produced the value. Are its inputs correct?
   - If the inputs are correct, the mistake is in that logic.
   - If an input is wrong, repeat this step for the logic that produced the input.
5. **Fix one thing, then run your earlier tests again.**

What you see in the waveform is often a clue:

| You see | Look for |
|---|---|
| `x` (red) after reset | A signal that is never set, or a register missing from the reset branch |
| `z` | An output or wire that isn't connected |
| The right value, one cycle early or late | A missing or extra register, or `always_ff` where you meant `always_comb` |
| A value that never changes | A control signal stuck at its default, or a missing connection |
| The wrong instruction | An old `init.mem` |

## Learn more

- [Icarus Verilog documentation](https://steveicarus.github.io/iverilog/)
- [Verilator guide](https://verilator.org/guide/latest/), including an explanation of [every warning](https://verilator.org/guide/latest/warnings.html)
