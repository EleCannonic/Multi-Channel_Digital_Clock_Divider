/* ===================================================================
 *
 *  Multi-Channel Clock Divider
 *  File: clk_divider.v
 *  Author: EleCannonic
 *
 *  Description:
 *  Configurable clock divider with multiple independent output channels.
 *  Each channel supports programmable division ratio and duty cycle.
 *  Useful when PLLs are unavailable or impractical.
 *
 *  Features:
 *  - Multiple independent output channels
 *  - 32-bit division ratio per channel  
 *  - Configurable duty cycle (1-100%)
 *  - Selectable reset polarity
 *  - Parameter validation with error checking
 *
 *  Parameters:
 *  FREQ: Input frequency in Hz (default: 100MHz)
 *  CHANNEL_NUM: Number of output channels (default: 1)
 *  DIV_RATIO: Division ratios for each channel
 *  DUTY_RATIO: Duty cycles for each channel (1-100%)
 *  RESET_ACTIVE_HIGH: Reset polarity (0=low active, 1=high active)
 *
 *  Ports:
 *  clk: Input clock
 *  rst: Reset (async, polarity configurable)  
 *  clk_out: Output clock channels
 *
 =================================================================== */

`timescale 1ns / 1ps

module clk_divider #(

    // input frequency
    parameter [31:0] FREQ = 32'd100_000_000, // 100 MHz

    // channel number
    parameter CHANNEL_NUM = 1,

    // desired frequency
    parameter [32*CHANNEL_NUM-1 : 0] DES_FREQ   = {32'd100_000}, // default 100kHz

    // desired duty ratio
    parameter [8*CHANNEL_NUM-1  : 0] DUTY_RATIO = {8'd50},  // 50% duty default

    // reset type
    parameter RESET_ACTIVE_HIGH = 0    // low active

) (

    input clk_sys,  // input  system clock
    input rst,      // reset

    input  clk_in,  
    output [CHANNEL_NUM-1:0] clk_out  // all channels
);

genvar i;

generate

    // instantiating blocks
    for (i = 0; i < CHANNEL_NUM; i = i + 1) begin

        // extract local parameters per channel
        localparam [31:0] CH_FREQ = DES_FREQ  [i*32 + 31 : i*32];
        localparam [7:0]  CH_DUTY = DUTY_RATIO[i*8  + 7  : i*8];

        // input desired frequency check
        if (CH_FREQ > FREQ) $error("Channel %0d: DES_FREQ (%0d) should not exceed input FREQ (%0d)", 
                                   i, CH_FREQ, FREQ);

        // instantiating
        single_channel_divider #(
            .FREQ               (FREQ),
            .DES_FREQ           (CH_FREQ),
            .DUTY_RATIO         (CH_DUTY),
            .RESET_ACTIVE_HIGH  (RESET_ACTIVE_HIGH)
        )  
        u_single_channel_divider (
            .clk_sys    (clk_sys),
            .rst        (rst),
            .clk_in     (clk_in),
            .clk_out    (clk_out[i])
        );

    end

endgenerate


    
endmodule