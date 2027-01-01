.globl _start
_start:
    lui  s0, 0x50000         # s0 = 0x50000000: the LED register
    li   s1, 0               # s1 = the counter shown on the LEDs
    li   s2, 5000000         # delay length (2 instructions per count)
loop:
    sw   s1, 0(s0)           # show the counter on the LEDs
    addi s1, s1, 1
    mv   t0, s2
delay:
    addi t0, t0, -1
    bne  t0, x0, delay
    j    loop
