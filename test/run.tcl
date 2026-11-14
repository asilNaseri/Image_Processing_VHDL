quit -sim
.main clear

set PrefMain(saveLines) 100000000000

cd ../sim
cmd /c "if exist work rmdir /S /Q work"
vlib work
vmap work
vmap unisim

vcom -2008 ../source/MyPackage.vhd
vcom -2008 ../source/*.vhd
vcom -2008 ../test/TopModule_tb.vhd

vsim -t 100ps -vopt TopModule_tb -voptargs=+acc -GpictureWidth=256 -GpictureHeight=256 -GcoefWidth=8

config wave -signalnamewidth 1

add wave -format Logic -radix decimal sim:/TopModule_tb/bbb/*

run 3000 us
