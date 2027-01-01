.globl _start
_start:
    lui  s0, 0x80001         # s0 = 0x80001000
    sw   x0, 12(s0)          # memory word 3 = 0
    li   t0, 3               # loop counter
    li   t1, 0               # running sum
loop:
    add  t1, t1, t0          # t1 = t1 + t0
    addi t0, t0, -1          # t0 = t0 - 1
    bne  t0, x0, loop        # taken twice, then falls through (t0 is 1 step old)
    li   a0, 0
    beq  t1, t1, skip1       # always taken
    li   a0, 111             # WRONG PATH: must never run
    sw   t1, 12(s0)          # WRONG PATH: must never write memory
skip1:
    li   a1, 7
    jal  ra, func            # call: ra = address of the next instruction
    addi a3, a2, 1           # runs after the return: a3 = 18
    j    next
func:
    addi a2, a1, 10          # a2 = 17
    ret                      # jalr x0, ra, 0
    li   a4, 333             # WRONG PATH: must never run
next:
    li   t2, 5
    sw   t2, 0(s0)
    lw   t3, 0(s0)           # t3 = 5
    beq  t3, t2, taken2      # uses the loaded value at once: stall, then taken
    li   a5, 444             # WRONG PATH: must never run
taken2:
    li   a6, 1
    bne  t2, t2, never       # never taken: li a7 must run
    li   a7, 8
never:
    lw   t4, 12(s0)          # t4 = 0: the wrong-path store never happened
end:
    j    end
