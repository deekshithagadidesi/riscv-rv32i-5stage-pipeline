.globl _start
_start:
    lui  s0, 0x80001         # s0 = 0x80001000
    li   t0, 42              # t0 = 42
    sw   t0, 0(s0)           # memory word 0 = 42
    lw   t1, 0(s0)           # t1 = 42
    addi t2, t1, 1           # t2 = 43    STALL 1: uses the load result at once
    lw   t3, 0(s0)           # t3 = 42
    sw   t3, 4(s0)           # memory word 1 = 42    STALL 2: stores the load result at once
    lw   t4, 4(s0)           # t4 = 42
    add  t5, t4, t4          # t5 = 84    STALL 3: both inputs are the load result
    lw   t6, 0(s0)           # t6 = 42
    nop
    addi a0, t6, 2           # a0 = 44    no stall: the load is 2 steps ahead
    lw   a1, 0(s0)           # a1 = 42
    lui  a2, 0x58            # a2 = 0x00058000   no stall: lui does not read a1
    add  a3, a1, a1          # a3 = 84    no stall: the load is 2 steps ahead
end:
    j    end
