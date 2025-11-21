# Multi-Channel Digital Clock Divider

## Overview
A configurable, multi-channel clock divider module written in Verilog. This module generates multiple independent clock signals with programmable frequencies and duty cycles from a single input clock source. Ideal for applications where PLLs are unavailable or impractical.

## Features
- **Multi-channel Support**: Generate multiple independent clock outputs
- **Frequency-Based Configuration**: Specify desired output frequencies directly
- **Programmable Duty Cycle**: 1-100% duty cycle per channel
- **Flexible Reset**: Selectable active-high or active-low asynchronous reset
- **Parameter Validation**: Built-in error checking for invalid parameters
- **Fully Synchronous**: All outputs are synchronized to system clock
- **Edge Detection**: Robust input clock edge detection for reliable counting

## Module Hierarchy
```
clk_divider (top)
└── single_channel_divider (per channel)
```

## Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `FREQ` | 32-bit integer | 100000000 | Input clock frequency in Hz |
| `CHANNEL_NUM` | integer | 1 | Number of output channels |
| `DES_FREQ` | packed array | {32'd100_000} | Desired frequency for each channel in Hz |
| `DUTY_RATIO` | packed array | {8'd50} | Duty cycle percentages (1-100) |
| `RESET_ACTIVE_HIGH` | integer | 0 | Reset polarity (0=low, 1=high) |

**Note**: Array parameters are packed with Channel 0 in the LSB position. For multiple channels, ensure all parameters are properly specified.

## Ports

| Port | Direction | Width | Description |
|------|-----------|-------|-------------|
| `clk_sys` | input | 1 | System clock for synchronization |
| `clk_in` | input | 1 | Input clock signal to be divided |
| `rst` | input | 1 | Asynchronous reset (polarity configurable) |
| `clk_out` | output | CHANNEL_NUM | Output clock channels, one bit per channel |

**Important**: Frequency of `clk_sys` must be at least twice the frequency of input `clk_in` for reliable edge detection.

## Usage Examples

### Basic Single Channel
```verilog
// Generate 100kHz from 100MHz input
clk_divider #(
    .FREQ(100_000_000),
    .CHANNEL_NUM(1),
    .DES_FREQ({32'd100_000}),
    .DUTY_RATIO({8'd50}),
    .RESET_ACTIVE_HIGH(0)
) u_clk_div (
    .clk_sys(sys_clk),
    .rst(sys_rst),
    .clk_in(clk_input),
    .clk_out(clk_100khz)
);
```

### Triple Channel with Different Settings
```verilog
// Channel 0: 1MHz, 50% duty
// Channel 1: 2MHz, 20% duty  
// Channel 2: 2.5MHz, 75% duty
clk_divider #(
    .FREQ(10_000_000),
    .CHANNEL_NUM(3),
    .DES_FREQ({32'd2_500_000, 32'd2_000_000, 32'd1_000_000}),
    .DUTY_RATIO({8'd75, 8'd20, 8'd50}),
    .RESET_ACTIVE_HIGH(0)
) u_clk_div (
    .clk_sys(sys_clk),
    .rst(sys_rst),
    .clk_in(clk_input),
    .clk_out({clk_2p5mhz, clk_2mhz, clk_1mhz})
);
```

### Boundary Case Examples
```verilog
// Various special cases in one instance
clk_divider #(
    .FREQ(10_000_000),
    .CHANNEL_NUM(5),
    .DES_FREQ({32'd1_000_000, 32'd1_000_000, 32'd10_000_000, 32'd100_000, 32'd5_000_000}),
    .DUTY_RATIO({8'd0, 8'd100, 8'd50, 8'd50, 8'd50}),
    .RESET_ACTIVE_HIGH(1)
) u_clk_div (
    .clk_sys(sys_clk),
    .rst(sys_rst),
    .clk_in(clk_input),
    .clk_out({const_low, const_high, pass_through, clk_100khz, clk_5mhz})
);
```

## Output Behavior

### Frequency and Division Calculation
- **Division Ratio**: Automatically calculated as `DIV_RATIO = (FREQ * 2 / DES_FREQ + 1) / 2`
- **Output Frequency**: `F_out ≈ F_in / DIV_RATIO` (approximate due to integer division)
- **High Time**: `T_high = (DUTY_RATIO / 100) * DIV_RATIO * T_in`
- **Low Time**: `T_low = ((100 - DUTY_RATIO) / 100) × DIV_RATIO × T_in`

### Special Cases
- **DES_FREQ = F_in**: Pass-through (output = input clock)
- **DUTY_RATIO = 0**: Constant low output
- **DUTY_RATIO = 100**: Constant high output
- **DES_FREQ = 0**: Division ratio defaults to 1 (pass-through)

### Parameter Validation
The module includes built-in checks:
- `DES_FREQ > FREQ` → Error: Desired frequency exceeds input frequency
- `DUTY_RATIO > 100` → Error: Duty cycle exceeds 100%

### Reset Behavior
- **Asynchronous assertion**: Immediate effect on reset
- **Synchronous de-assertion**: Aligned with system clock edges
- **Reset state**: All counters cleared, outputs set to 0 (except boundary cases)

## Architecture Details

### Edge Detection System
- Dual flip-flop synchronizer for robust edge detection
- Rising edge detection for counter advancement
- Synchronized to system clock for reliable operation

### Division Ratio Calculation
```verilog
localparam [31:0] DIV_RATIO_CALC = (DES_FREQ == 32'd0) ? 32'd1 : (FREQ * 2 / DES_FREQ + 1) / 2;
localparam [31:0] DIV_RATIO = (DIV_RATIO_CALC < 32'd1) ? 32'd1 : DIV_RATIO_CALC;
```

## Timing Characteristics
- **Maximum frequency**: Limited by target technology and system clock frequency
- **Setup/hold**: Meets standard register requirements
- **Clock skew**: Minimal between channels

## Synthesis Notes
- Suitable for both FPGA and ASIC implementation
- No combinational loops
- Fully synchronous design
- Resource usage scales with channel count and counter size
- System clock frequency must support edge detection requirements

## Verification
Comprehensive testbench includes:
- Multiple channel configurations
- Reset functionality testing for both polarities
- Frequency and duty cycle measurement
- Boundary case validation (pass-through, constant outputs)
- Automated assertion checks

## Limitations
- Frequency accuracy limited by integer division
- Minimum output frequency: `F_in / (2^32-1)` (constant low not considered)
- System clock frequency requirement: ≥ 2 × clk_in frequency
- Not suitable for high-precision timing applications

## Revision History
| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2025.11.21 | Initial release with multi-channel support |
