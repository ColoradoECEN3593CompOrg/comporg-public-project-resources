# SystemVerilog Guide

SystemVerilog describes hardware. It looks like a programming language, but a module isn't a list of steps: every block in it is a piece of circuit, and they all work at once. When you get stuck, sketch the circuit first, then describe the sketch.

This page covers the parts the project uses. For a full introduction, see [Tutorials and practice](#tutorials-and-practice).

## Modules and ports

A module is a block with inputs and outputs. You use one by creating an instance and connecting its ports by name:

```systemverilog
module adder (
    input  logic [7:0] a,
    input  logic [7:0] b,
    output logic [7:0] sum
);
    assign sum = a + b;
endmodule

// inside another module:
adder my_adder (
    .a(first_value),        // .port(signal)
    .b(second_value),
    .sum(total)
);
```

Declare every signal before you connect it. If you misspell a name in a port connection, the simulator may quietly create a new 1-bit signal that is connected to nothing.

## Two kinds of logic

| | Combinational | Register |
|---|---|---|
| Changes | As soon as its inputs change | Only on the clock edge |
| Written with | `assign` or `always_comb` | `always_ff @(posedge clk ...)` |
| Assignment | `=` | `<=` |
| Used for | Decoders, multiplexers, an ALU | State, such as a program counter or pipeline register |

Before you write a block, decide which of the two you need. Set each signal in only one block.

### Combinational logic

Use `assign` for something short and `always_comb` when you need `if` or `case`:

```systemverilog
assign is_zero = (value == 0);

always_comb begin
    next_state = state;          // default first
    case (state)
        RED:     next_state = GREEN;
        GREEN:   next_state = YELLOW;
        YELLOW:  next_state = RED;
        default: next_state = RED;
    endcase
end
```

**Give every output a default at the top of the block.** If some path through the block doesn't set a signal, the signal has to remember its old value. That creates an unintended piece of memory, called a latch.

### Registers

```systemverilog
always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
        count <= 0;
    end else begin
        count <= next_count;
    end
end
```

With `<=`, every register reads the old values and then they all change together, as real registers do. So this passes a value along, one step per clock cycle:

```systemverilog
stage1 <= data_in;
stage2 <= stage1;      // gets the OLD stage1
```

With `=`, `data_in` would reach both in a single cycle.

A register's new value is visible *after* the clock edge. Anything that reads it on that same edge gets the old value.

## Bits: slicing, joining, and sign extension

```systemverilog
logic [15:0] word;

word[15:8]                      // slice: the upper 8 bits
word[3]                         // a single bit
{word[7:0], word[15:8]}         // join: swaps the two bytes
{4{word[0]}}                    // repeat: four copies of bit 0
{{24{word[7]}}, word[7:0]}      // sign-extend the low byte to 32 bits
```

Sign extension copies the top bit into the new upper bits, so that a negative number stays negative. For example, `8'hF0` (-16) becomes `32'hFFFFFFF0`.

Constants can state their size and base: `7'b0110011` is 7 bits in binary, `8'hF0` is 8 bits in hex, and `32'd10` is 32 bits in decimal. Without a base, a number is decimal, so `10` is ten, not two.

## Signed and unsigned

`logic` values are unsigned unless you say otherwise. This matters for comparisons and right shifts:

```systemverilog
// a = 32'hFFFFFFFF, b = 1
a < b                       // 0: unsigned, 4294967295 < 1
$signed(a) < $signed(b)     // 1: signed, -1 < 1

a >> 4                      // fills with 0s:       0FFFFFFF
$signed(a) >>> 4            // copies the sign bit: FFFFFFFF
```

If either side of a comparison is unsigned, the whole comparison is unsigned, so convert both sides. Likewise, `>>>` copies the sign bit only when the value is signed.

## Enums and packages

An enum gives names to values. A package lets several files share them:

```systemverilog
package light_pkg;
    typedef enum logic [1:0] { RED, YELLOW, GREEN } light_t;
endpackage

module traffic_light (
    input  logic              clk,
    input  logic              reset,
    output light_pkg::light_t state       // full name in the port list
);
    import light_pkg::*;                  // short names from here on
    ...
```

- List package files first in your file list, before the files that use them.
- Assign a name (`state <= RED`), not a number (`state <= 0`). Some tools reject the number.
- To print the name of the current value, use `$display("%s", state.name())`.

## Common mistakes

| Mistake | What happens |
|---|---|
| `=` in `always_ff`, or `<=` in `always_comb` | Values arrive a cycle early, or results depend on the order the simulator runs things |
| No default in `always_comb` | A latch: the signal holds an old value |
| Two blocks set the same signal | A compile error, or `x` in the waveform |
| A slice off by one, such as `[6:1]` for `[6:0]` | Values that look almost right |
| Forgetting `$signed` on one side | Negative numbers compare as huge positive ones |
| Declaring a signal without a size | `logic value;` is 1 bit, so the rest is dropped |

[Verilator's checks](simulate-and-debug.md#which-messages-matter) catch many of these.

## Tutorials and practice

- [ASIC World SystemVerilog tutorial](https://www.asic-world.com/systemverilog/tutorial.html): **the best place to start.** It looks like a web page from 1995, but it's clear and thorough. Read it through once quickly, then run some of the [examples](https://www.asic-world.com/examples/systemverilog/index.html) and come back to sections as you need them.
- [HDLBits](https://hdlbits.01xz.net/wiki/Main_Page): short exercises checked in your browser. The best way to practice.
- [ChipVerify SystemVerilog tutorial](https://www.chipverify.com/tutorials/systemverilog): a good second explanation. Much of it covers verification features you won't need.
- [Verilog cheat sheet (PDF)](https://courses.cs.washington.edu/courses/cse371/24sp/verilog/Verilog_CheatSheet.pdf): syntax on a few pages.
- [lowRISC style guide](https://github.com/lowRISC/style-guides/blob/master/VerilogCodingStyle.md): how professionals keep SystemVerilog readable.
- [VS Code extension](https://marketplace.visualstudio.com/items?itemName=mshr-h.VerilogHDL): colors your code and can show errors from `verilator` or `iverilog` as you type.
