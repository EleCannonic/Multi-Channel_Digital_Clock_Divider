// =======================================================================
// Single channel divider, deal with different channels independedntly
// =======================================================================

module single_channel_divider #(

    parameter [31:0] FREQ               = 32'd100_000_000,     // 100MHz
    parameter [31:0] DES_FREQ           = 32'd100_100,      
    parameter [7:0]  DUTY_RATIO         = 8'd50,     
             
    parameter        RESET_ACTIVE_HIGH  = 0
)(
    // system
    input  clk_sys,
    input  rst,

    // data
    input  clk_in,
    output clk_out
);

// division ratio calculation
localparam [31:0] DIV_RATIO_CALC = (DES_FREQ == 32'd0) ? 32'd1 : (FREQ * 2 / DES_FREQ + 1) / 2;
localparam [31:0] DIV_RATIO = (DIV_RATIO_CALC < 32'd1) ? 32'd1 : DIV_RATIO_CALC; // at least 1

// counter threshold calculation
localparam [31:0] MAX_CNT        = DIV_RATIO - 1'b1;                // max, new cycle start
localparam [31:0] DUTY_THRESHOLD = (DIV_RATIO * DUTY_RATIO) / 100;  // toggle point

reg [31:0] cnt;

reg clk_buf; // buffer to store division result

// edge detection for clk_in
reg prev_clk_in;
reg curr_clk_in;
wire clk_in_r;
wire clk_in_f;

generate

    // check parameter validity
    if (DIV_RATIO == 32'd0)   $error("Division ratio cannot be zero.");
    if (DUTY_RATIO > 8'd100)  $error("Duty ratio cannot exceed 100.");

    // warn on boundary values
    if (DIV_RATIO == 32'd1)   $warning("Duty ratio configuration is invalid when division ratio is 1.");
    if (DUTY_RATIO == 8'd100) $warning("Division ratio is invalid when duty ratio is 100%% (DC).");

    if (RESET_ACTIVE_HIGH) begin    // high asynchronous reset

        // edge detection
        always @(posedge clk_sys or posedge rst) 
        begin
            if (rst) begin
                prev_clk_in <= 1'b0;
                curr_clk_in <= 1'b0;
            end

            else begin
                prev_clk_in <= curr_clk_in;
                curr_clk_in <= clk_in;
            end
        end

        assign clk_in_r = (prev_clk_in == 1'b0 && curr_clk_in == 1'b1);
        assign clk_in_f = (prev_clk_in == 1'b1 && curr_clk_in == 1'b0);
    
        // clk buffer update logic
        always @(posedge clk_sys or posedge rst) 
        begin
            if      (rst)                  clk_buf <= 1'b0;    
            // boundaries
            else if (DIV_RATIO == 32'd1)   clk_buf <= clk_in;
            else if (DUTY_RATIO == 8'd100) clk_buf <= 1'd1;
            else if (DUTY_RATIO == 8'd0)   clk_buf <= 1'd0;
            else                           clk_buf <= (cnt < DUTY_THRESHOLD) ? 1'b1 : 1'b0;
        end

        // counter update logic
        always @(posedge clk_sys or posedge rst) 
        begin
            if (rst || DIV_RATIO == 32'd1 || DUTY_RATIO == 8'd100 || DUTY_RATIO == 8'd0) 
                 cnt <= 32'b0;
            else cnt <= clk_in_r ? ((cnt >= MAX_CNT) ? 32'd0 : cnt + 1'b1) : cnt;
        end
    end 

    else begin                      // low asynchronous reset

        // edge detection
        always @(posedge clk_sys or negedge rst) 
        begin
            if (~rst) begin
                prev_clk_in <= 1'b0;
                curr_clk_in <= 1'b0;
            end

            else begin
                prev_clk_in <= curr_clk_in;
                curr_clk_in <= clk_in;
            end
        end

        assign clk_in_r = (prev_clk_in == 1'b0 && curr_clk_in == 1'b1);
        assign clk_in_f = (prev_clk_in == 1'b1 && curr_clk_in == 1'b0);
    
        // clk buffer update logic
        always @(posedge clk_sys or negedge rst) 
        begin
            if      (~rst)                 clk_buf <= 1'b0;    
            // boundaries
            else if (DIV_RATIO == 32'd1)   clk_buf <= clk_in;
            else if (DUTY_RATIO == 8'd100) clk_buf <= 1'd1;
            else if (DUTY_RATIO == 8'd0)   clk_buf <= 1'd0;
            else                           clk_buf <= (cnt < DUTY_THRESHOLD) ? 1'b1 : 1'b0;
        end

        // counter update logic
        always @(posedge clk_sys or negedge rst) 
        begin
            if (~rst || DIV_RATIO == 32'd1 || DUTY_RATIO == 8'd100 || DUTY_RATIO == 8'd0) 
                 cnt <= 32'b0;
            else cnt <= clk_in_r ? ((cnt >= MAX_CNT) ? 32'd0 : cnt + 1'b1) : cnt;
        end
    end

endgenerate

// register output for clock to avoid glitches
reg clk_in_dir;
always @(*) clk_in_dir <= clk_in;

assign clk_out = (DIV_RATIO == 32'd1) ? clk_in_dir : clk_buf;

endmodule