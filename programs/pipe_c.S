.globl _start
_start:
    li   t0, 5               # t0 = 5
    li   t1, 3               # t1 = 3
    add  t2, t0, t1          # t2 = 8    (t1 is 1 step old, t0 is 2 steps old)
    add  t3, t2, t2          # t3 = 16   (both inputs are 1 step old)
    sub  t4, t3, t0          # t4 = 11   (t3 is 1 step old, t0 is 4 steps old)
    add  t5, t4, t2          # t5 = 19   (t4 is 1 step old, t2 is 3 steps old)
    addi t6, t5, 1           # t6 = 20
    add  x0, t6, t6          # a write to x0 must be ignored
    add  a0, x0, t6          # a0 = 20   (x0 must still read as 0)
    lui  s0, 0x80001         # s0 = 0x80001000
    addi a1, t6, 5           # a1 = 25
    sw   a1, 0(s0)           # store a1 (1 step old) at address s0 (2 steps old)
    lw   a2, 0(s0)           # a2 = 25
    nop
    add  a3, a2, a2          # a3 = 50   (the loaded value is 2 steps old)
end:
    j    end
