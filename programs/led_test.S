.globl _start
_start:
    lui  s0, 0x50000         # s0 = 0x50000000: the LED register
    li   t0, 1
    sw   t0, 0(s0)           # LEDs = 0x0001
    li   t0, 2
    sw   t0, 0(s0)           # LEDs = 0x0002
    li   t0, 0xA5
    sw   t0, 0(s0)           # LEDs = 0x00A5
    lw   t1, 0(s0)           # read the LED register back: t1 = 0xA5
    addi t2, t1, 1           # t2 = 0xA6
end:
    j    end
