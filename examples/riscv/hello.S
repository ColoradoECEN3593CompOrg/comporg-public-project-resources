    .section .text
    .globl _start

_start:
    li x10, 42          # load a value
loop:
    addi x10, x10, 1    # increment
    j loop              # infinite loop
