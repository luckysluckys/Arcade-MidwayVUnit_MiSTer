`timescale 1ns/1ps
`default_nettype none
// SPDX-License-Identifier: BSD-3-Clause
// gm1_perf_hud.sv -- Ultra-lightweight On-Screen Performance HUD for Midway V-Unit MiSTer core.
// Author: ΠΑΥΛΙΔΗΣ ΑΠΟΣΤΟΛΟΣ
//
// Displays three compact lines at top-left (512x400 native video, 1x scale -> crisp 2x/3x on 1080p HDMI):
//   Line 0: FPS:XX IPS:XX RB:XX
//   Line 1: RW:XX  MP:XX  TX:XX
//   Line 2: M:XX F:XX R:XX S:XX
//
// All metrics are computed over an exact 1.000 s window (50,000,000 clocks @ 50 MHz) using
// sub-counters + direct 2-digit BCD counters (ZERO dividers, ZERO M10K, <300 ALMs).
//   FPS : Game framebuffer page flips per second (display_page toggles; ~29 = full arcade speed)
//   IPS : TMS320C31 retired instructions per second (in millions, MIPS)
//   RB  : % of wall time 3D renderer is busy (renderer_busy || queue_nonempty)
//   RW  : % of wall time CPU is actively spinning in renderer-busy poll (timeout-gated)
//   MP  : % of wall time CPU is paused on memory/SDRAM/bus (guest_pause)
//   TX  : % of wall time 3D renderer is stalled waiting for texels (render_attr 41/42)
//   M/F/R : % of wall time CPU paused in Main RAM / Fast RAM / ROM cache (MP - M - F - R = Ext/IO)
//   S   : % of wall time 3D renderer is in polygon Setup (render_attr[7])
module gm1_perf_hud (
    input  wire        clk,
    input  wire        reset,
    input  wire        enable,        // OSD Perf HUD enable (1 = visible)

    // Live performance event strobes / levels (50 MHz clk domain)
    input  wire        display_page,  // toggles on each game page flip
    input  wire        cpu_retire,    // 1-cycle pulse per retired C31 instruction
    input  wire        rbusy_lvl,     // renderer_busy || queue_nonempty
    input  wire        rwait_lvl,     // CPU actively polling renderer busy
    input  wire        mux_stall_lvl, // CPU memory/bus pause (guest_pause -> MP)
    input  wire        tex_wait_lvl,  // 3D rasterizer waiting for texel
    input  wire        mp_main_lvl,   // CPU paused in Main RAM cache (M)
    input  wire        mp_fast_lvl,   // CPU paused in Fast RAM cache (F)
    input  wire        mp_rom_lvl,    // CPU paused in ROM cache (R)
    input  wire        setup_lvl,     // 3D rasterizer polygon setup active (S)

    // Video stream (512x400 native, clk domain with vga_ce)
    input  wire        ce_i,
    input  wire        de_i,
    input  wire        hs_i,
    input  wire        vs_i,
    input  wire [7:0]  r_i, g_i, b_i,
    output reg         de_o,
    output reg         hs_o,
    output reg         vs_o,
    output reg  [7:0]  r_o, g_o, b_o
);
    // ---- 1.000 s measurement window (50,000,000 clocks @ 50 MHz) ----
    localparam [25:0] SEC_LIMIT = 26'd49_999_999;
    localparam [18:0] PCT_STEP  = 19'd499_999;     // 500,000 clocks = 1% of 1 second
    localparam [19:0] MIPS_STEP = 20'd999_999;     // 1,000,000 instructions = 1 MIPS

    reg [25:0] sec_cnt;
    wire       sec_tick = (sec_cnt == SEC_LIMIT);

    reg        disp_page_q;
    wire       page_flip = (display_page != disp_page_q);

    // Live BCD accumulators (tens [7:4], ones [3:0])
    reg [7:0]  fps_cur, ips_cur, rb_cur, rw_cur, mx_cur, tx_cur;
    reg [7:0]  mm_cur, mf_cur, mr_cur, rs_cur;
    reg [19:0] ips_sub;
    reg [18:0] rb_sub, rw_sub, mx_sub, tx_sub;
    reg [18:0] mm_sub, mf_sub, mr_sub, rs_sub;

    // Latched BCD values displayed for the full second
    reg [7:0]  fps_disp, ips_disp, rb_disp, rw_disp, mx_disp, tx_disp;
    reg [7:0]  mm_disp, mf_disp, mr_disp, rs_disp;

    function automatic [7:0] bcd_inc(input [7:0] v);
        begin
            if (v == 8'h99)           bcd_inc = 8'h99;
            else if (v[3:0] == 4'd9)  bcd_inc = {v[7:4] + 4'd1, 4'd0};
            else                      bcd_inc = {v[7:4], v[3:0] + 4'd1};
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            sec_cnt <= 26'd0; disp_page_q <= 1'b0;
            fps_cur <= 8'd0; ips_cur <= 8'd0; rb_cur <= 8'd0; rw_cur <= 8'd0; mx_cur <= 8'd0; tx_cur <= 8'd0;
            mm_cur  <= 8'd0; mf_cur  <= 8'd0; mr_cur <= 8'd0; rs_cur <= 8'd0;
            ips_sub <= 20'd0; rb_sub <= 19'd0; rw_sub <= 19'd0; mx_sub <= 19'd0; tx_sub <= 19'd0;
            mm_sub  <= 19'd0; mf_sub <= 19'd0; mr_sub <= 19'd0; rs_sub <= 19'd0;
            fps_disp <= 8'd0; ips_disp <= 8'd0; rb_disp <= 8'd0; rw_disp <= 8'd0; mx_disp <= 8'd0; tx_disp <= 8'd0;
            mm_disp  <= 8'd0; mf_disp  <= 8'd0; mr_disp <= 8'd0; rs_disp <= 8'd0;
        end else begin
            disp_page_q <= display_page;
            if (sec_tick) begin
                sec_cnt  <= 26'd0;
                fps_disp <= fps_cur;
                ips_disp <= ips_cur;
                rb_disp  <= rb_cur;
                rw_disp  <= rw_cur;
                mx_disp  <= mx_cur;
                tx_disp  <= tx_cur;
                mm_disp  <= mm_cur;
                mf_disp  <= mf_cur;
                mr_disp  <= mr_cur;
                rs_disp  <= rs_cur;
                fps_cur  <= 8'd0; ips_cur <= 8'd0; rb_cur <= 8'd0; rw_cur <= 8'd0; mx_cur <= 8'd0; tx_cur <= 8'd0;
                mm_cur   <= 8'd0; mf_cur  <= 8'd0; mr_cur <= 8'd0; rs_cur <= 8'd0;
                ips_sub  <= 20'd0; rb_sub <= 19'd0; rw_sub <= 19'd0; mx_sub <= 19'd0; tx_sub <= 19'd0;
                mm_sub   <= 19'd0; mf_sub <= 19'd0; mr_sub <= 19'd0; rs_sub <= 19'd0;
            end else begin
                sec_cnt <= sec_cnt + 26'd1;

                if (page_flip) fps_cur <= bcd_inc(fps_cur);

                if (cpu_retire) begin
                    if (ips_sub == MIPS_STEP) begin ips_sub <= 20'd0; ips_cur <= bcd_inc(ips_cur); end
                    else ips_sub <= ips_sub + 20'd1;
                end
                if (rbusy_lvl) begin
                    if (rb_sub == PCT_STEP) begin rb_sub <= 19'd0; rb_cur <= bcd_inc(rb_cur); end
                    else rb_sub <= rb_sub + 19'd1;
                end
                if (rwait_lvl) begin
                    if (rw_sub == PCT_STEP) begin rw_sub <= 19'd0; rw_cur <= bcd_inc(rw_cur); end
                    else rw_sub <= rw_sub + 19'd1;
                end
                if (mux_stall_lvl) begin
                    if (mx_sub == PCT_STEP) begin mx_sub <= 19'd0; mx_cur <= bcd_inc(mx_cur); end
                    else mx_sub <= mx_sub + 19'd1;
                end
                if (tex_wait_lvl) begin
                    if (tx_sub == PCT_STEP) begin tx_sub <= 19'd0; tx_cur <= bcd_inc(tx_cur); end
                    else tx_sub <= tx_sub + 19'd1;
                end
                if (mp_main_lvl) begin
                    if (mm_sub == PCT_STEP) begin mm_sub <= 19'd0; mm_cur <= bcd_inc(mm_cur); end
                    else mm_sub <= mm_sub + 19'd1;
                end
                if (mp_fast_lvl) begin
                    if (mf_sub == PCT_STEP) begin mf_sub <= 19'd0; mf_cur <= bcd_inc(mf_cur); end
                    else mf_sub <= mf_sub + 19'd1;
                end
                if (mp_rom_lvl) begin
                    if (mr_sub == PCT_STEP) begin mr_sub <= 19'd0; mr_cur <= bcd_inc(mr_cur); end
                    else mr_sub <= mr_sub + 19'd1;
                end
                if (setup_lvl) begin
                    if (rs_sub == PCT_STEP) begin rs_sub <= 19'd0; rs_cur <= bcd_inc(rs_cur); end
                    else rs_sub <= rs_sub + 19'd1;
                end
            end
        end
    end

    // ---- Video coordinate tracker (native 512x400 active pixels) ----
    reg [9:0] vx;
    reg [8:0] vy;
    reg       de_q, vs_q;
    always @(posedge clk) begin
        if (reset) begin
            vx <= 10'd0; vy <= 9'd0; de_q <= 1'b0; vs_q <= 1'b0;
        end else if (ce_i) begin
            de_q <= de_i;
            vs_q <= vs_i;
            if (vs_i && !vs_q) begin
                vy <= 9'd0;
                vx <= 10'd0;
            end else if (de_i) begin
                vx <= vx + 10'd1;
            end else if (de_q && !de_i) begin
                vx <= 10'd0;
                vy <= vy + 9'd1;
            end
        end
    end

    // ---- HUD box: 20 chars x 3 rows, each cell 8x16 px (2x scaled 3x5 font) at (x=8..167, y=8..55) ----
    // Character cell: col = (vx - 8) >> 3 (0..19), row = (vy - 8) >> 4 (0..2)
    // Inside cell: gx = ((vx - 8) & 7) >> 1 (0..3, font is 0..2, 3 is spacing)
    //              gy = ((vy - 8) & 15) >> 1 (0..7, font is 1..5, 0/6/7 are padding)
    wire in_hud_x = (vx >= 10'd8) && (vx < 10'd168);
    wire in_hud_y = (vy >= 9'd8)  && (vy < 9'd56);
    wire in_hud   = enable && de_i && in_hud_x && in_hud_y;

    wire [7:0] hx = vx[7:0] - 8'd8;
    wire [5:0] hy = vy[5:0] - 6'd8;
    wire [4:0] ch_col = hx[7:3];     // 0..19
    wire [1:0] ch_row = hy[5:4];     // 0..2
    wire [1:0] px_x   = hx[2:1];     // 0..3 (glyph uses 0..2)
    wire [2:0] px_y   = hy[3:1];     // 0..7 (glyph uses 1..5)

    // Character codes: 0..9 = digits, 10=F, 11=P, 12=S, 13=I, 14=R, 15=B, 16=W, 17=M, 18=X, 19=T, 20=':', 21=' '
    localparam [4:0] C_F=5'd10, C_P=5'd11, C_S=5'd12, C_I=5'd13, C_R=5'd14, C_B=5'd15,
                     C_W=5'd16, C_M=5'd17, C_X=5'd18, C_T=5'd19, C_CLN=5'd20, C_SPC=5'd21;

    reg [4:0] ch;
    always @* begin
        ch = C_SPC;
        if (ch_row == 2'd0) begin
            // Row 0: "FPS:XX IPS:XX RB:XX "
            case (ch_col)
                5'd0:  ch = C_F;
                5'd1:  ch = C_P;
                5'd2:  ch = C_S;
                5'd3:  ch = C_CLN;
                5'd4:  ch = {1'b0, fps_disp[7:4]};
                5'd5:  ch = {1'b0, fps_disp[3:0]};
                5'd7:  ch = C_I;
                5'd8:  ch = C_P;
                5'd9:  ch = C_S;
                5'd10: ch = C_CLN;
                5'd11: ch = {1'b0, ips_disp[7:4]};
                5'd12: ch = {1'b0, ips_disp[3:0]};
                5'd14: ch = C_R;
                5'd15: ch = C_B;
                5'd16: ch = C_CLN;
                5'd17: ch = {1'b0, rb_disp[7:4]};
                5'd18: ch = {1'b0, rb_disp[3:0]};
                default: ch = C_SPC;
            endcase
        end else if (ch_row == 2'd1) begin
            // Row 1: "RW:XX  MP:XX  TX:XX "
            case (ch_col)
                5'd0:  ch = C_R;
                5'd1:  ch = C_W;
                5'd2:  ch = C_CLN;
                5'd3:  ch = {1'b0, rw_disp[7:4]};
                5'd4:  ch = {1'b0, rw_disp[3:0]};
                5'd7:  ch = C_M;
                5'd8:  ch = C_P;
                5'd9:  ch = C_CLN;
                5'd10: ch = {1'b0, mx_disp[7:4]};
                5'd11: ch = {1'b0, mx_disp[3:0]};
                5'd14: ch = C_T;
                5'd15: ch = C_X;
                5'd16: ch = C_CLN;
                5'd17: ch = {1'b0, tx_disp[7:4]};
                5'd18: ch = {1'b0, tx_disp[3:0]};
                default: ch = C_SPC;
            endcase
        end else if (ch_row == 2'd2) begin
            // Row 2: "M:XX F:XX R:XX S:XX "
            case (ch_col)
                5'd0:  ch = C_M;
                5'd1:  ch = C_CLN;
                5'd2:  ch = {1'b0, mm_disp[7:4]};
                5'd3:  ch = {1'b0, mm_disp[3:0]};
                5'd5:  ch = C_F;
                5'd6:  ch = C_CLN;
                5'd7:  ch = {1'b0, mf_disp[7:4]};
                5'd8:  ch = {1'b0, mf_disp[3:0]};
                5'd10: ch = C_R;
                5'd11: ch = C_CLN;
                5'd12: ch = {1'b0, mr_disp[7:4]};
                5'd13: ch = {1'b0, mr_disp[3:0]};
                5'd15: ch = C_S;
                5'd16: ch = C_CLN;
                5'd17: ch = {1'b0, rs_disp[7:4]};
                5'd18: ch = {1'b0, rs_disp[3:0]};
                default: ch = C_SPC;
            endcase
        end
    end

    // Compact 3x5 bitmap font (15 bits: row 0 = [14:12], ..., row 4 = [2:0])
    reg [14:0] glyph;
    always @* begin
        case (ch)
            5'd0:  glyph = 15'b111_101_101_101_111; // 0
            5'd1:  glyph = 15'b010_110_010_010_111; // 1
            5'd2:  glyph = 15'b111_001_111_100_111; // 2
            5'd3:  glyph = 15'b111_001_111_001_111; // 3
            5'd4:  glyph = 15'b101_101_111_001_001; // 4
            5'd5:  glyph = 15'b111_100_111_001_111; // 5
            5'd6:  glyph = 15'b111_100_111_101_111; // 6
            5'd7:  glyph = 15'b111_001_001_010_010; // 7
            5'd8:  glyph = 15'b111_101_111_101_111; // 8
            5'd9:  glyph = 15'b111_101_111_001_111; // 9
            C_F:   glyph = 15'b111_100_110_100_100; // F
            C_P:   glyph = 15'b111_101_111_100_100; // P
            C_S:   glyph = 15'b111_100_111_001_111; // S
            C_I:   glyph = 15'b111_010_010_010_111; // I
            C_R:   glyph = 15'b110_101_110_101_101; // R
            C_B:   glyph = 15'b110_101_110_101_110; // B
            C_W:   glyph = 15'b101_101_101_111_101; // W
            C_M:   glyph = 15'b101_111_111_101_101; // M
            C_X:   glyph = 15'b101_101_010_101_101; // X
            C_T:   glyph = 15'b111_010_010_010_010; // T
            C_CLN: glyph = 15'b000_010_000_010_000; // :
            default: glyph = 15'b000_000_000_000_000;
        endcase
    end

    wire [2:0] grow = px_y - 3'd1;
    wire       in_glyph = (px_x < 2'd3) && (px_y >= 3'd1) && (px_y <= 3'd5);
    reg [2:0]  gbits;
    always @* begin
        case (grow)
            3'd0: gbits = glyph[14:12];
            3'd1: gbits = glyph[11:9];
            3'd2: gbits = glyph[8:6];
            3'd3: gbits = glyph[5:3];
            3'd4: gbits = glyph[2:0];
            default: gbits = 3'b000;
        endcase
    end
    wire glyph_on = in_glyph && gbits[2'd2 - px_x];

    // Color-code FPS: green (>=28), yellow (20..27), red (<20); other text crisp yellow/white
    wire fps_region = !ch_row && (ch_col <= 5'd5);
    wire fps_good   = (fps_disp >= 8'h28);
    wire fps_warn   = (fps_disp >= 8'h20);

    always @(posedge clk) begin
        if (ce_i) begin
            de_o <= de_i;
            hs_o <= hs_i;
            vs_o <= vs_i;
            if (in_hud) begin
                if (glyph_on) begin
                    if (fps_region) begin
                        r_o <= fps_good ? 8'h30 : 8'hff;
                        g_o <= fps_good ? 8'hff : (fps_warn ? 8'he0 : 8'h38);
                        b_o <= 8'h30;
                    end else begin
                        r_o <= 8'hff; g_o <= 8'hf8; b_o <= 8'hc0;
                    end
                end else begin
                    // Semi-transparent dark backdrop (1/4 brightness of game video)
                    r_o <= {2'b00, r_i[7:2]};
                    g_o <= {2'b00, g_i[7:2]};
                    b_o <= {2'b00, b_i[7:2]};
                end
            end else begin
                r_o <= r_i; g_o <= g_i; b_o <= b_i;
            end
        end
    end
endmodule
`default_nettype wire
