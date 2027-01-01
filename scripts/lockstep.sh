#!/bin/bash
# usage (run from ~/riscv):  bash /mnt/c/riscv/lockstep.sh <name>     (uses <name>.S)
D=/mnt/c/riscv
N=$1
riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -T $HOME/riscv/link.ld -o $N.elf $N.S || exit 1
riscv64-unknown-elf-objcopy -O binary -j .text $N.elf $N.bin
python3 $D/mkhex.py $N.bin $D/program.hex
timeout 10 spike --isa=rv32i -l --log-commits $N.elf 2>&1 | head -n 20000 > $N.spike.log
rm -f $D/rtl.trace
(cd $D && cmd.exe /c "run_sim.bat lockstep_tb") 2>&1 | grep -E "ERROR|TB:"
python3 $D/compare.py $N
