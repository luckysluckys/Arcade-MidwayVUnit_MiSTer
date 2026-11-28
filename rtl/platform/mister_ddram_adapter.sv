`timescale 1ns/1ps
`default_nettype none
// SPDX-License-Identifier: BSD-3-Clause
// Pipelined byte-addressed Avalon client to the stock MiSTer DDRAM port.
// Supports multiple outstanding read bursts (up to 56 pending beats) and
// back-to-back single-beat writes concurrently with in-flight reads, matching
// the Cyclone V HPS f2h_sdram0 Avalon-MM pipelined contract with zero dead
// cycles between transactions.
// Optimization by: ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ
module mister_ddram_adapter (
    input wire clk,reset,quiesce_request,
    output wire backend_quiesced,
    input wire avm_read,avm_write,
    input wire [31:0] avm_address,
    input wire [63:0] avm_writedata,
    input wire [7:0] avm_byteenable,
    input wire [3:0] avm_burstcount,
    output wire avm_waitrequest,avm_readdatavalid,
    output wire [63:0] avm_readdata,
    output wire avm_read_error,
    input wire DDRAM_BUSY,DDRAM_DOUT_READY,
    input wire [63:0] DDRAM_DOUT,
    output wire [28:0] DDRAM_ADDR,
    output wire [7:0] DDRAM_BURSTCNT,
    output wire [63:0] DDRAM_DIN,
    output wire [7:0] DDRAM_BE,
    output wire DDRAM_RD,DDRAM_WE,
    output reg [2:0] fault_code
);
    localparam [6:0] MAX_PENDING_BEATS = 7'd56; // allows 56 + max_burst(8) = 64 beats in flight

    reg        fence_pending;
    reg        dirty_write;
    reg [28:0] last_write_address;
    reg [63:0] response_data;
    reg        response_valid;
    reg [6:0]  beats_pending;

    wire requested = avm_read || avm_write;
    wire malformed = (avm_read && avm_write) || avm_address[2:0] != 0 ||
                     avm_burstcount == 0 || avm_burstcount > 8 || (avm_write && avm_burstcount != 1);

    wire read_room     = (beats_pending <= MAX_PENDING_BEATS);
    wire can_accept    = !reset && fault_code == 0 && !quiesce_request && !fence_pending &&
                         (!avm_read || read_room);
    wire normal_offer  = can_accept && requested && !malformed;
    wire fence_offer   = !reset && fault_code == 0 && quiesce_request && !fence_pending &&
                         dirty_write && (beats_pending == 7'd0);

    wire offered_read        = (fence_offer || (normal_offer && avm_read)) && !DDRAM_BUSY;
    wire response_expected   = (beats_pending != 7'd0) || fence_pending || offered_read;
    wire unexpected_response = DDRAM_DOUT_READY && !response_expected;
    wire owned_unexpected    = DDRAM_DOUT_READY && (beats_pending == 7'd0) && !fence_pending;

    wire normal_command = normal_offer && !unexpected_response;
    wire fence_command  = fence_offer  && !unexpected_response;

    assign DDRAM_ADDR     = fence_command ? last_write_address : avm_address[31:3];
    assign DDRAM_BURSTCNT = fence_command ? 8'd1 : {4'b0, avm_burstcount};
    assign DDRAM_DIN      = avm_writedata;
    assign DDRAM_BE       = fence_command ? 8'hff : avm_byteenable;
    assign DDRAM_RD       = fence_command || (normal_command && avm_read);
    assign DDRAM_WE       = normal_command && avm_write;

    assign avm_waitrequest = !can_accept || DDRAM_BUSY || unexpected_response || (requested && malformed);

    wire read_accepted   = (normal_command && avm_read) && !DDRAM_BUSY;
    wire fence_accepted  = fence_command && !DDRAM_BUSY;
    wire write_accepted  = (normal_command && avm_write) && !DDRAM_BUSY;
    wire data_beat_in    = DDRAM_DOUT_READY && response_expected && !fence_pending && !fence_accepted;
    wire fence_beat_in   = DDRAM_DOUT_READY && (fence_pending || fence_accepted);

    assign avm_readdatavalid = !reset && !quiesce_request && fault_code == 0 && !owned_unexpected && response_valid;
    assign avm_readdata      = response_data;
    assign avm_read_error    = 1'b0;
    assign backend_quiesced  = !reset && quiesce_request && fault_code == 0 &&
                               (beats_pending == 7'd0) && !fence_pending && !dirty_write &&
                               !DDRAM_DOUT_READY && !response_valid;

    wire [6:0] beats_add = read_accepted ? {3'b0, avm_burstcount} : 7'd0;
    wire [6:0] beats_sub = data_beat_in  ? 7'd1 : 7'd0;

    always @(posedge clk) begin
        if (reset) begin
            fence_pending      <= 1'b0;
            dirty_write        <= 1'b0;
            last_write_address <= 29'd0;
            response_data      <= 64'd0;
            response_valid     <= 1'b0;
            beats_pending      <= 7'd0;
            fault_code         <= 3'd0;
        end else begin
            response_valid <= 1'b0;
            if (fault_code == 3'd0) begin
                if (can_accept && requested && malformed) fault_code <= 3'd1;
                else if (unexpected_response)             fault_code <= 3'd2;
            end

            if (write_accepted) begin
                dirty_write        <= 1'b1;
                last_write_address <= avm_address[31:3];
            end

            beats_pending <= beats_pending + beats_add - beats_sub;

            if (fence_accepted && !DDRAM_DOUT_READY) begin
                fence_pending <= 1'b1;
            end else if (fence_beat_in) begin
                fence_pending <= 1'b0;
                dirty_write   <= 1'b0;
            end

            if (data_beat_in && !quiesce_request && fault_code == 3'd0 && !unexpected_response) begin
                response_data  <= DDRAM_DOUT;
                response_valid <= 1'b1;
                if (beats_pending + beats_add == 7'd1) dirty_write <= 1'b0;
            end
        end
    end
endmodule
`default_nettype wire
