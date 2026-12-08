#!/bin/bash
iverilog -g2012 -s tb_nova_gpu_top -Irtl/include -o build/nova_gpu_top_sim \
  rtl/include/nova_gpu_pkg.sv \
  rtl/arithmetic/nova_alu.sv \
  rtl/arithmetic/nova_mul.sv \
  rtl/regfile/nova_vrf.sv \
  rtl/execution/nova_pe.sv \
  rtl/execution/nova_simd_array.sv \
  rtl/memory/nova_spad.sv \
  rtl/memory/nova_lsu.sv \
  rtl/control/nova_fetch.sv \
  rtl/control/nova_decoder.sv \
  rtl/pipeline/nova_hazard_forward.sv \
  rtl/top/nova_gpu_top.sv \
  tb/system/tb_nova_gpu_top.sv
echo "COMPILE_EXIT=$?"
vvp build/nova_gpu_top_sim
