`timescale 1ns / 1ps
`default_nettype none

module uart_tx #(
    parameter int unsigned CLK_FREQ_HZ = 50_000_000,
    parameter int unsigned BAUD_RATE   = 115_200
) (
    input  logic       clk,
    input  logic       rst_n,

    // Data handshake
    input  logic [7:0] tx_data,
    input  logic       tx_valid,
    output logic       tx_ready,

    // Physical line
    output logic       txd
);

    // TODO:
    // 1. Implement a clock prescaler generating bit clock ticks:
    //    CLKS_PER_BIT = (CLK_FREQ_HZ + BAUD_RATE/2) / BAUD_RATE.
    // 2. Build the state machine (FSM): IDLE, START, DATA, STOP.
    // 3. Transmit data bits in 8N1 format (LSB first).
    // 4. Manage the tx_ready flag to support back-to-back continuous transmission.
    
    // formula of prescaler period
    `define CLKS_PER_BIT (CLK_FREQ_HZ + BAUD_RATE/2) / BAUD_RATE
    
    // declaration of prescaler's register
    reg [$clog2(`CLKS_PER_BIT)-1:0] presc = 0;
    
    // prescaler
    // if equal to CLKS_PER_BIT or rst_n strobed, it's reset to 0, otherwise incremented
    // also, held in 1 if module is inactive to ensure equal bit times
    always_ff @(posedge clk) begin
    	presc <= tx_valid ? 1 : ((rst_n && presc!=`CLKS_PER_BIT) ? presc + 1 : 0);
    end
    
    // state machine
    reg [3:0] state = 4'd8;
    /* 	FSM STATES
    	 0 - data 0
    	 1 - data 1
    	 2 - data 2
    	 3 - data 3
    	 4 - data 4
    	 5 - data 5
    	 6 - data 6
    	 7 - data 7
    	 8 - stop bit + idle
    	 ...
    	 15 - start bit
    */
    
    // implementation of state machine's logic
    // transmission is started immediately, but new bit comes every prescaler period
    always_ff @(posedge clk) begin
		case(state)
			4'd8: state <= tx_valid ? 4'd15 : state;
			default: state <= state + (presc==0 ? 4'b1 : 4'b0);
		endcase
    end
    
    // shift register
    reg [7:0] dataReg = 8'b0;
    
    // every prescaler period, bits are being shifted
    always_ff @(posedge clk) begin
    	// when state machine exits state 8, data is effectively latched
    	if(state == 4'd8) dataReg <= tx_data;
    	if(state>=4'd0 && state < 4'd8 && presc==0) dataReg <= {1'b0, dataReg[7:1]};
    end
   
   	// consider stop and start bits
   	assign txd = (state != 4'd15) & ((state == 4'd8) | dataReg[0]);
    
    // generate flag
    assign tx_ready = state == 4'd8;

endmodule

`resetall
