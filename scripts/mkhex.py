import sys, struct
d = open(sys.argv[1], 'rb').read()
d += b'\0' * (-len(d) % 4)
with open(sys.argv[2], 'w') as f:
    for i in range(0, len(d), 4):
        f.write('%08x\n' % struct.unpack('<I', d[i:i+4])[0])
