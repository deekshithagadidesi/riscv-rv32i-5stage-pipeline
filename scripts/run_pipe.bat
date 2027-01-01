@echo off
set VIV=C:\Xilinx\Vivado\2023.2\bin
if not exist C:\riscv\sim mkdir C:\riscv\sim
cd /d C:\riscv\sim
for /r C:\riscv\src_pipe %%f in (*.v *.sv) do call %VIV%\xvlog.bat -sv "%%f"
call %VIV%\xelab.bat %1 -s snap
call %VIV%\xsim.bat snap -runall