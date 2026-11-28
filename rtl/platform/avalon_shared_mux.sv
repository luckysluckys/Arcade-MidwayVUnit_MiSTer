`timescale 1ns/1ps
`default_nettype none
// SPDX-License-Identifier: BSD-3-Clause
// Pipelined multi-client Avalon-MM mux with 8-entry read-order queue and
// 1-stage registered command skid buffer (1 command/clock throughput for
// back-to-back writes and pipelined read bursts, zero combinational loop
// between clients and downstream DDRAM adapter).
// Optimization by: ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ
module avalon_shared_mux #(
    parameter integer CLIENTS = 5
) (
    input  wire                   clk, cold_reset, quiesce_request,
    output wire                   quiesced,
    input  wire [CLIENTS-1:0]     client_read, client_write, client_urgent,
    input  wire [CLIENTS*32-1:0]  client_address,
    input  wire [CLIENTS*64-1:0]  client_writedata,
    input  wire [CLIENTS*8-1:0]   client_byteenable,
    input  wire [CLIENTS*4-1:0]   client_burstcount,
    output reg  [CLIENTS-1:0]     client_waitrequest, client_readdatavalid, client_read_error,
    output wire [CLIENTS*64-1:0]  client_readdata,
    output wire                   avm_read, avm_write,
    output wire [31:0]            avm_address,
    output wire [63:0]            avm_writedata,
    output wire [7:0]             avm_byteenable,
    output wire [3:0]             avm_burstcount,
    input  wire                   avm_waitrequest, avm_readdatavalid, avm_read_error,
    input  wire [63:0]            avm_readdata,
    output reg  [2:0]             fault_code,
    output reg  [9:0]             fault_info
);
    localparam integer OWNER_BITS = (CLIENTS < 2) ? 1 : $clog2(CLIENTS);
    localparam integer RQ_DEPTH   = 8;
    localparam integer RQ_PTR_W   = 3;

    // 1-stage registered command output buffer (breaks client -> avm combinational loop)
    reg                   held_valid;
    reg                   held_read, held_write;
    reg [OWNER_BITS-1:0]  held_owner;
    reg [31:0]            held_address;
    reg [63:0]            held_writedata;
    reg [7:0]             held_byteenable;
    reg [3:0]             held_burstcount;
    reg [OWNER_BITS-1:0]  rotation;

    // 8-entry read-order queue (tracks owner and remaining beats of every accepted read burst)
    reg [OWNER_BITS-1:0]  rq_owner [0:RQ_DEPTH-1];
    reg [3:0]             rq_beats [0:RQ_DEPTH-1];
    reg [RQ_PTR_W-1:0]    rq_head, rq_tail;
    reg [RQ_PTR_W:0]      rq_count;

    // 1-stage registered response publication
    reg [63:0]            response_data;
    reg                   response_error;
    reg                   response_valid;
    reg [OWNER_BITS-1:0]  response_owner;

    // Downstream Avalon outputs (purely registered)
    assign avm_read       = held_valid && held_read  && !cold_reset;
    assign avm_write      = held_valid && held_write && !cold_reset;
    assign avm_address    = held_address;
    assign avm_writedata  = held_writedata;
    assign avm_byteenable = held_byteenable;
    assign avm_burstcount = held_burstcount;

    wire avm_accepted = held_valid && !cold_reset && !avm_waitrequest;
    wire slot_free    = !held_valid || avm_accepted;

    // Client arbitration (urgent clients first, round-robin within priority class)
    wire [CLIENTS-1:0] requests       = client_read | client_write;
    wire               rq_has_room    = (rq_count < RQ_DEPTH[RQ_PTR_W:0]);
    // Gate read clients when read-order queue is full so writes can still proceed
    wire [CLIENTS-1:0] eligible       = rq_has_room ? requests : (client_write & ~client_read);
    wire               urgent_present = |(eligible & client_urgent);
    wire [CLIENTS-1:0] candidates     = urgent_present ? (eligible & client_urgent) : eligible;

    integer selected, index;
    reg     selection_valid;
    always @* begin
        selected = 0; selection_valid = 0; index = 0;
        for (integer offset = 0; offset < CLIENTS; offset = offset + 1) begin
            index = integer'(rotation) + offset;
            if (index >= CLIENTS) index = index - CLIENTS;
            if (!selection_valid && candidates[index]) begin
                selected = index;
                selection_valid = 1'b1;
            end
        end
    end

    wire [3:0] selected_beats = client_burstcount[selected*4 +: 4];
    wire       sel_m_rw       = client_read[selected] && client_write[selected];
    wire       sel_m_align    = client_address[selected*32 +: 3] != 3'd0;
    wire       sel_m_bc0      = (selected_beats == 4'd0);
    wire       sel_m_bc8      = (selected_beats > 4'd8);
    wire       sel_m_wbc      = client_write[selected] && (selected_beats != 4'd1);
    wire       selected_malformed = sel_m_rw || sel_m_align || sel_m_bc0 || sel_m_bc8 || sel_m_wbc;

    wire rq_empty             = (rq_count == 0);
    wire unexpected_response  = avm_readdatavalid && rq_empty;
    wire admit_ok             = !cold_reset && !quiesce_request && (fault_code == 3'd0) &&
                                !unexpected_response && slot_free && selection_valid && !selected_malformed;

    assign client_readdata = {CLIENTS{response_data}};
    assign quiesced        = !cold_reset && quiesce_request && !held_valid && rq_empty &&
                             !avm_readdatavalid && !response_valid;

    always @* begin
        client_waitrequest   = {CLIENTS{1'b1}};
        client_readdatavalid = {CLIENTS{1'b0}};
        client_read_error    = {CLIENTS{1'b0}};
        if (!cold_reset) begin
            if (admit_ok) client_waitrequest[selected] = 1'b0;
            if (response_valid && (fault_code == 3'd0) && !quiesce_request && !unexpected_response) begin
                client_readdatavalid[response_owner] = 1'b1;
                client_read_error[response_owner]    = response_error;
            end
        end
    end

    wire push_rq = admit_ok && client_read[selected];
    wire pop_rq  = avm_readdatavalid && !rq_empty && (rq_beats[rq_head] == 4'd1);

    always @(posedge clk) begin
        if (cold_reset) begin
            held_valid      <= 1'b0;
            held_read       <= 1'b0;
            held_write      <= 1'b0;
            held_owner      <= '0;
            held_address    <= 32'd0;
            held_writedata  <= 64'd0;
            held_byteenable <= 8'd0;
            held_burstcount <= 4'd1;
            rotation        <= '0;
            rq_head         <= '0;
            rq_tail         <= '0;
            rq_count        <= '0;
            response_data   <= 64'd0;
            response_error  <= 1'b0;
            response_valid  <= 1'b0;
            response_owner  <= '0;
            fault_code      <= 3'd0;
            fault_info      <= 10'd0;
        end else begin
            response_valid <= 1'b0;

            // Fault capture
            if (fault_code == 3'd0) begin
                if (unexpected_response) begin
                    fault_code <= 3'd2;
                    fault_info <= {1'b0, 1'b0, 1'b1, 2'd0, 5'd0};
                end else if (!quiesce_request && slot_free && selection_valid && selected_malformed) begin
                    fault_code <= 3'd1;
                    fault_info <= {1'b1, 1'b0, 1'b0, 2'(selected),
                                   sel_m_rw, sel_m_align, sel_m_bc0, sel_m_bc8, sel_m_wbc};
                end
            end

            // Command register update (1 command/clock pipelined acceptance)
            if (admit_ok) begin
                held_valid      <= 1'b1;
                held_owner      <= OWNER_BITS'(selected);
                held_read       <= client_read[selected];
                held_write      <= client_write[selected];
                held_address    <= client_address[selected*32 +: 32];
                held_writedata  <= client_writedata[selected*64 +: 64];
                held_byteenable <= client_byteenable[selected*8 +: 8];
                held_burstcount <= selected_beats;
                rotation        <= (selected == CLIENTS - 1) ? '0 : OWNER_BITS'(selected + 1);
            end else if (avm_accepted) begin
                held_valid      <= 1'b0;
            end

            // Read-order queue push & response routing
            if (push_rq) begin
                rq_owner[rq_tail] <= OWNER_BITS'(selected);
                rq_beats[rq_tail] <= selected_beats;
                rq_tail           <= rq_tail + 1'b1;
            end

            if (avm_readdatavalid && !rq_empty) begin
                if (rq_beats[rq_head] == 4'd1) begin
                    rq_head <= rq_head + 1'b1;
                end else begin
                    rq_beats[rq_head] <= rq_beats[rq_head] - 4'd1;
                end
                if (!quiesce_request && (fault_code == 3'd0)) begin
                    response_data  <= avm_readdata;
                    response_error <= avm_read_error;
                    response_owner <= rq_owner[rq_head];
                    response_valid <= 1'b1;
                end
            end

            rq_count <= rq_count + (push_rq ? 4'd1 : 4'd0) - (pop_rq ? 4'd1 : 4'd0);
        end
    end
endmodule
`default_nettype wire
