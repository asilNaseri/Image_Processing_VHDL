A lightweight FPGA accelerator for spiking neural network inference
I built a fixed-point spiking neural network (SNN) for MNIST and designed a multiplier-free Verilog accelerator targeting the Xilinx Zynq-7020. This was my BSc project in Electrical Engineering at Amirkabir University of Technology, supervised by Dr Zahra Shariatmadar.
What changed when I quantised the weights?
Quantising the hidden-layer weights to two bits removed all incoming weights from many neurons that had never won the competition during training. In a control experiment, I kept the original precision of the surviving weights and applied the same pruning mask. The two versions achieved nearly identical accuracy, suggesting that pruning explained much of the effect.

For the network selected for RTL implementation, I could remove 1,210 of the original 2,000 hidden neurons. The remaining 790 leaky integrate-and-fire neurons operate in parallel. Each memory read supplies one input pixel’s weights to all 790 neurons. A top-40 selector limits firing, and a linear readout accumulates contributions from both input and hidden spikes.
Results
Evaluation	Result
Fixed-point software model	93.99% ± 0.23% MNIST test accuracy across three random seeds
RTL simulation	Bit-exact agreement with the integer reference on 100 MNIST images and 6 synthetic stress cases
Post-route timing in Vivado	100 MHz target met with +0.078 ns worst setup slack
Post-route resources	78.8% LUTs, 14.4% flip-flops, 37.5% block RAM, 0 DSP slices
I evaluated the accelerator through simulation and FPGA place and route. I have yet to test it on a physical board.
Where the design still spends time
The controller scans all 784 pixels at every timestep. In the 100-image sample, only about 12% of those scan cycles delivered a spike. One next step is to skip zero-valued pixels and verify that the faster schedule preserves bit-exact results.
Repository contents
- [SNN_ACC_FPGA.ipynb](./SNN_ACC_FPGA.ipynb) — software notebook
- [Vivado Files](./Vivado%20Files/) — FPGA project files
- [Thesis.pdf](./Thesis.pdf) — project report
Asil Naseri · Amirkabir University of Technology
