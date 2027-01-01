.globl _start
_start:
    li   a1, 0xFFFF          # CRC starts at 0xFFFF
    li   a0, 0x09            # first byte of the packet (the length)
    jal  ra, crc_step
    mv   s0, a1              # s0 (x8)  should be 0x9246
    li   a0, 0x00            # second byte
    jal  ra, crc_step
    mv   s1, a1              # s1 (x9)  should be 0x27a0
    li   a0, 0x00            # third byte
    jal  ra, crc_step
    mv   s2, a1              # s2 (x18) should be 0xa52d
end: j end

# crc_step: a0 = new byte, a1 = current CRC  ->  a1 = updated CRC
crc_step:
    andi t0, a1, 0xFF        # low half of the CRC
    xor  t0, a0, t0          # tmp = byte ^ low half
    slli t1, t0, 4
    xor  t0, t0, t1
    andi t0, t0, 0xFF        # tmp = (tmp ^ (tmp << 4)) & 0xFF
    srli t1, a1, 8           # crc >> 8
    slli t2, t0, 8
    xor  t1, t1, t2          # ^ (tmp << 8)
    slli t2, t0, 3
    xor  t1, t1, t2          # ^ (tmp << 3)
    srli t2, t0, 4
    xor  t1, t1, t2          # ^ (tmp >> 4)
    mv   a1, t1              # new CRC
    ret
