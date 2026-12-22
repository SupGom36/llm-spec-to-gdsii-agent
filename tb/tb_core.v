// tb_core.v - self-checking testbench for rv32i_core
//  * 16 KiB RAM loaded from +hex=<file> (default sw/tests.hex)
//  * random 0-3 cycle memory latency (+nowait to disable) to stress the handshake
//  * a store to TOHOST (0x4000) reports pass (1) or the failing test number
//  * works for RTL and for the gate-level netlist (define GL + sky130 models)
`timescale 1ns/1ps
`default_nettype none

module tb_core;
    reg clk = 1'b0, rst_n = 1'b0;
    always #5 clk = ~clk;

    wire        mem_valid, mem_instr;
    reg         mem_ready = 1'b0;
    wire [31:0] mem_addr, mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata = 32'd0;
    wire        trap;

`ifdef GL
    rv32i_core dut (
`ifdef USE_POWER_PINS
        .VPWR(1'b1), .VGND(1'b0),
`endif
        .clk(clk), .rst_n(rst_n),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .trap(trap));
`else
    rv32i_core dut (
        .clk(clk), .rst_n(rst_n),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .trap(trap));
`endif

    localparam WORDS = 4096;
    localparam [31:0] TOHOST = 32'h0000_4000;
    reg [31:0] ram [0:WORDS-1];

    reg [1023:0] hexfile;
    integer k, wait_cnt, cycles, instrs, result, nowait;
    initial begin
        for (k = 0; k < WORDS; k = k + 1) ram[k] = 32'd0;
        if (!$value$plusargs("hex=%s", hexfile)) hexfile = "sw/tests.hex";
        $readmemh(hexfile, ram);
        nowait = $test$plusargs("nowait");
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_core.vcd");
            $dumpvars(0, tb_core);
        end
        result = -1; cycles = 0; instrs = 0; wait_cnt = 0;
        repeat (3) @(posedge clk);
        rst_n = 1'b1;
    end

    // memory model
    always @(posedge clk) begin
        mem_ready <= 1'b0;
        if (rst_n) cycles <= cycles + 1;
        if (mem_valid && !mem_ready) begin
            if (wait_cnt == 0) begin
                mem_ready <= 1'b1;
                wait_cnt  <= nowait ? 0 : ($random & 3);
                if (mem_instr) instrs <= instrs + 1;
                if (mem_wstrb != 4'd0) begin
                    if (mem_addr == TOHOST) result <= mem_wdata;
                    else if (mem_addr[31:2] < WORDS) begin
                        if (mem_wstrb[0]) ram[mem_addr[31:2]][ 7: 0] <= mem_wdata[ 7: 0];
                        if (mem_wstrb[1]) ram[mem_addr[31:2]][15: 8] <= mem_wdata[15: 8];
                        if (mem_wstrb[2]) ram[mem_addr[31:2]][23:16] <= mem_wdata[23:16];
                        if (mem_wstrb[3]) ram[mem_addr[31:2]][31:24] <= mem_wdata[31:24];
                    end
                end else begin
                    mem_rdata <= (mem_addr[31:2] < WORDS) ? ram[mem_addr[31:2]] : 32'hxxxx_xxxx;
                end
            end else begin
                wait_cnt <= wait_cnt - 1;
            end
        end
    end

    // end of test
    always @(posedge clk) begin
        if (trap) begin
            repeat (2) @(posedge clk);
            if (result == 1)
                $display("PASS: all tests passed (%0d instructions, %0d cycles)", instrs, cycles);
            else if (result == -1)
                $display("FAIL: trap without TOHOST write (pc stuck?)");
            else
                $display("FAIL: test %0d failed", result >>> 1);
            $finish;
        end
        if (cycles > 2_000_000) begin
            $display("FAIL: timeout after %0d cycles", cycles);
            $finish;
        end
    end
endmodule
`default_nettype wire
