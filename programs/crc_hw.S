.globl _start
_start:
    lui  s0, 0x80001         # s0 = 0x80001000: the packet lives in data memory
    lui  s3, 0x40000         # s3 = 0x40000000: the CRC hardware
    # ---- setup: write the packet into memory (stands in for the radio) ----
    li   t0, 0x09
    sb   t0, 0(s0)
    sb   x0, 1(s0)
    sb   x0, 2(s0)
    li   t0, 0x07
    sb   t0, 3(s0)
    li   t0, 0x01
    sb   t0, 4(s0)
    li   t0, 0x01
    sb   t0, 5(s0)
    sb   x0, 6(s0)
    sb   x0, 7(s0)
    sb   x0, 8(s0)
    sb   x0, 9(s0)
    sb   x0, 10(s0)
    sb   x0, 11(s0)
    sb   x0, 12(s0)
    li   t0, 0x02
    sb   t0, 13(s0)
    li   t0, 0x03
    sb   t0, 14(s0)
    li   t0, 0x51
    sb   t0, 15(s0)
    li   t0, 0x04
    sb   t0, 16(s0)
    li   t0, 0x03
    sb   t0, 17(s0)
    li   t0, 0xa4
    sb   t0, 18(s0)
    li   t0, 0xac
    sb   t0, 19(s0)
    # ---- parser using the hardware ----
    li   t0, 1
    sw   t0, 0(s3)           # start a new packet in the hardware
    mv   s1, s0
    addi s2, s0, 18
loop:
    lbu  a0, 0(s1)           # next byte
    sw   a0, 4(s3)           # hand it to the hardware CRC
    addi s1, s1, 1
    bne  s1, s2, loop
    li   a0, 50              # hidden CRC_EXTRA byte
    sw   a0, 4(s3)
    lw   a1, 8(s3)           # read the finished CRC
    lbu  t0, 18(s0)          # checksum that arrived, low byte
    lbu  t1, 19(s0)          # high byte
    slli t1, t1, 8
    or   t0, t0, t1
    li   a2, 0               # a2 = 0: bad checksum
    bne  a1, t0, done
    li   a2, 1               # a2 = 1: checksum OK
done: j done
