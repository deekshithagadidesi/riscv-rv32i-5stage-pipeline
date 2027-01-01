.globl _start
_start:
    lui  s0, 0x80001         # s0 = 0x80001000: data memory
    nop
    nop
    li   t0, 7               # t0 = 7
    li   t1, 5               # t1 = 5
    nop
    nop
    add  t2, t0, t1          # t2 = 12
    sub  t3, t0, t1          # t3 = 2
    nop
    nop
    sw   t2, 0(s0)           # memory word 0 = 12
    sw   t3, 4(s0)           # memory word 1 = 2
    nop
    nop
    lw   t4, 0(s0)           # t4 = 12
    lw   t5, 4(s0)           # t5 = 2
    nop
    nop
    add  t6, t4, t5          # t6 = 14
end:
    j    end
