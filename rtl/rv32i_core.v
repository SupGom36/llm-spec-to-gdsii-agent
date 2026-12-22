// rv32i_core.v - compact multi-cycle RV32I core for RTL-to-GDSII practice
//
// * Implements all 37 RV32I base instructions used by user code
//   (LUI AUIPC JAL JALR BEQ..BGEU LB..LHU SB..SW ALU-imm ALU-reg) plus
//   FENCE (treated as NOP). ECALL / EBREAK / illegal opcodes raise `trap`
//   and halt the core.
// * 3-state FSM: FETCH -> EXEC -> (MEM) -> FETCH.  CPI = 2 (ALU/branch) or
//   3 (load/store) plus memory wait states.
// * One unified memory port with a valid/ready handshake (picorv32-like).
// * Register file = 31 x 32 flip-flops (x0 hard-wired to zero).

`timescale 1ns/1ps
`default_nettype none

module rv32i_core #(
    parameter [31:0] RESET_PC = 32'h0000_0000
) (
    input  wire        clk,
    input  wire        rst_n,

    // memory bus
    output reg         mem_valid,
    output reg         mem_instr,   // 1 = instruction fetch
    input  wire        mem_ready,
    output reg  [31:0] mem_addr,
    output reg  [31:0] mem_wdata,
    output reg  [ 3:0] mem_wstrb,   // 0 = read
    input  wire [31:0] mem_rdata,

    output reg         trap
);

    // ------------------------------------------------------------------
    // State
    // ------------------------------------------------------------------
    localparam [1:0] S_FETCH = 2'd0,
                     S_EXEC  = 2'd1,
                     S_MEM   = 2'd2,
                     S_TRAP  = 2'd3;

    reg [1:0]  state;
    reg [31:0] pc;
    reg [31:0] ir;
    reg [31:0] rf [1:31];

    // ------------------------------------------------------------------
    // Decode
    // ------------------------------------------------------------------
    wire [6:0] opcode = ir[6:0];
    wire [4:0] rd     = ir[11:7];
    wire [2:0] funct3 = ir[14:12];
    wire [4:0] rs1    = ir[19:15];
    wire [4:0] rs2    = ir[24:20];
    wire       f7b5   = ir[30];          // SUB / SRA selector

    localparam [6:0] OP_LUI    = 7'b0110111,
                     OP_AUIPC  = 7'b0010111,
                     OP_JAL    = 7'b1101111,
                     OP_JALR   = 7'b1100111,
                     OP_BRANCH = 7'b1100011,
                     OP_LOAD   = 7'b0000011,
                     OP_STORE  = 7'b0100011,
                     OP_IMM    = 7'b0010011,
                     OP_REG    = 7'b0110011,
                     OP_FENCE  = 7'b0001111,
                     OP_SYSTEM = 7'b1110011;

    wire [31:0] imm_i = {{20{ir[31]}}, ir[31:20]};
    wire [31:0] imm_s = {{20{ir[31]}}, ir[31:25], ir[11:7]};
    wire [31:0] imm_b = {{19{ir[31]}}, ir[31], ir[7], ir[30:25], ir[11:8], 1'b0};
    wire [31:0] imm_u = {ir[31:12], 12'b0};
    wire [31:0] imm_j = {{11{ir[31]}}, ir[31], ir[19:12], ir[20], ir[30:21], 1'b0};

    wire [31:0] rs1_val = (rs1 == 5'd0) ? 32'd0 : rf[rs1];
    wire [31:0] rs2_val = (rs2 == 5'd0) ? 32'd0 : rf[rs2];

    // ------------------------------------------------------------------
    // ALU (shared by OP-IMM and OP)
    // ------------------------------------------------------------------
    wire        is_reg  = (opcode == OP_REG);
    wire [31:0] alu_b   = is_reg ? rs2_val : imm_i;
    wire [4:0]  shamt   = alu_b[4:0];
    wire        alt_op  = is_reg ? f7b5 : (funct3 == 3'b101 && f7b5); // SUB only for reg, SRA/SRAI for both

    wire [32:0] sub_res = {1'b0, rs1_val} - {1'b0, alu_b};
    wire        lt_s    = (rs1_val[31] ^ alu_b[31]) ? rs1_val[31] : sub_res[31];
    wire        lt_u    = sub_res[32];

    // NOTE: kept in its own signed wire. Inside a ?: with an unsigned
    // branch, `$signed(x) >>> n` silently becomes a logical shift.
    wire signed [31:0] sra_res = $signed(rs1_val) >>> shamt;

    reg [31:0] alu_res;
    always @* begin
        case (funct3)
            3'b000: alu_res = (is_reg && alt_op) ? sub_res[31:0] : (rs1_val + alu_b);
            3'b001: alu_res = rs1_val << shamt;
            3'b010: alu_res = {31'd0, lt_s};
            3'b011: alu_res = {31'd0, lt_u};
            3'b100: alu_res = rs1_val ^ alu_b;
            3'b101: alu_res = alt_op ? sra_res : (rs1_val >> shamt);
            3'b110: alu_res = rs1_val | alu_b;
            default: alu_res = rs1_val & alu_b;
        endcase
    end

    // ------------------------------------------------------------------
    // Branch compare (uses rs2, independent of ALU operand mux)
    // ------------------------------------------------------------------
    wire [32:0] br_sub = {1'b0, rs1_val} - {1'b0, rs2_val};
    wire        br_eq  = (rs1_val == rs2_val);
    wire        br_lts = (rs1_val[31] ^ rs2_val[31]) ? rs1_val[31] : br_sub[31];
    wire        br_ltu = br_sub[32];
    reg         br_take;
    always @* begin
        case (funct3)
            3'b000:  br_take =  br_eq;
            3'b001:  br_take = ~br_eq;
            3'b100:  br_take =  br_lts;
            3'b101:  br_take = ~br_lts;
            3'b110:  br_take =  br_ltu;
            3'b111:  br_take = ~br_ltu;
            default: br_take = 1'b0;
        endcase
    end

    // ------------------------------------------------------------------
    // Load / store helpers
    // ------------------------------------------------------------------
    wire [31:0] ls_addr = rs1_val + (opcode == OP_STORE ? imm_s : imm_i);
    reg  [1:0]  ls_off;        // byte offset latched for the load
    reg  [2:0]  ls_f3;
    reg  [4:0]  ls_rd;

    wire [31:0] ld_shift = mem_rdata >> {ls_off, 3'b000};
    reg  [31:0] ld_val;
    always @* begin
        case (ls_f3)
            3'b000:  ld_val = {{24{ld_shift[7]}},  ld_shift[7:0]};   // LB
            3'b001:  ld_val = {{16{ld_shift[15]}}, ld_shift[15:0]};  // LH
            3'b100:  ld_val = {24'd0, ld_shift[7:0]};                // LBU
            3'b101:  ld_val = {16'd0, ld_shift[15:0]};               // LHU
            default: ld_val = mem_rdata;                             // LW
        endcase
    end

    // ------------------------------------------------------------------
    // Register-file write port (single port, kept out of the reset block)
    // ------------------------------------------------------------------
    reg [31:0] exec_wd;
    reg        exec_we;
    always @* begin
        exec_we = 1'b1;
        case (opcode)
            OP_LUI:          exec_wd = imm_u;
            OP_AUIPC:        exec_wd = pc + imm_u;
            OP_JAL, OP_JALR: exec_wd = pc + 32'd4;
            OP_IMM, OP_REG:  exec_wd = alu_res;
            default: begin   exec_wd = alu_res; exec_we = 1'b0; end
        endcase
    end

    wire        wb_exec = (state == S_EXEC) && exec_we && (rd != 5'd0);
    wire        wb_mem  = (state == S_MEM)  && mem_ready && (ls_rd != 5'd0);
    wire        rf_we   = wb_exec | wb_mem;
    wire [4:0]  rf_wa   = wb_mem ? ls_rd  : rd;
    wire [31:0] rf_wd   = wb_mem ? ld_val : exec_wd;

    always @(posedge clk) begin
        if (rf_we) rf[rf_wa] <= rf_wd;
    end

    // ------------------------------------------------------------------
    // Main FSM
    // ------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_FETCH;
            pc        <= RESET_PC;
            ir        <= 32'h0000_0013;   // NOP
            mem_valid <= 1'b0;
            mem_instr <= 1'b0;
            mem_addr  <= 32'd0;
            mem_wdata <= 32'd0;
            mem_wstrb <= 4'd0;
            trap      <= 1'b0;
            ls_off    <= 2'd0;
            ls_f3     <= 3'd0;
            ls_rd     <= 5'd0;
        end else begin
            case (state)
            // ---------------------------------------------------------
            S_FETCH: begin
                if (!mem_valid) begin
                    mem_valid <= 1'b1;
                    mem_instr <= 1'b1;
                    mem_addr  <= pc;
                    mem_wstrb <= 4'd0;
                end else if (mem_ready) begin
                    mem_valid <= 1'b0;
                    mem_instr <= 1'b0;
                    ir        <= mem_rdata;
                    state     <= S_EXEC;
                end
            end
            // ---------------------------------------------------------
            S_EXEC: begin
                state <= S_FETCH;
                pc    <= pc + 32'd4;
                case (opcode)
                    OP_LUI, OP_AUIPC, OP_IMM, OP_REG: ;  // written via rf port
                    OP_JAL:    pc <= pc + imm_j;
                    OP_JALR:   pc <= (rs1_val + imm_i) & ~32'd1;
                    OP_BRANCH: if (br_take) pc <= pc + imm_b;
                    OP_LOAD: begin
                        mem_valid <= 1'b1;
                        mem_addr  <= {ls_addr[31:2], 2'b00};
                        mem_wstrb <= 4'd0;
                        ls_off    <= ls_addr[1:0];
                        ls_f3     <= funct3;
                        ls_rd     <= rd;
                        state     <= S_MEM;
                    end
                    OP_STORE: begin
                        mem_valid <= 1'b1;
                        mem_addr  <= {ls_addr[31:2], 2'b00};
                        case (funct3[1:0])
                            2'b00: begin
                                mem_wdata <= {4{rs2_val[7:0]}};
                                mem_wstrb <= 4'b0001 << ls_addr[1:0];
                            end
                            2'b01: begin
                                mem_wdata <= {2{rs2_val[15:0]}};
                                mem_wstrb <= ls_addr[1] ? 4'b1100 : 4'b0011;
                            end
                            default: begin
                                mem_wdata <= rs2_val;
                                mem_wstrb <= 4'b1111;
                            end
                        endcase
                        ls_rd <= 5'd0;
                        state <= S_MEM;
                    end
                    OP_FENCE: ;  // no-op
                    default: begin  // SYSTEM (ECALL/EBREAK) or illegal
                        trap  <= 1'b1;
                        pc    <= pc;
                        state <= S_TRAP;
                    end
                endcase
            end
            // ---------------------------------------------------------
            S_MEM: begin
                if (mem_ready) begin
                    mem_valid <= 1'b0;
                    mem_wstrb <= 4'd0;
                    state <= S_FETCH;
                end
            end
            // ---------------------------------------------------------
            default: ;  // S_TRAP: halt
            endcase
        end
    end

endmodule

`default_nettype wire
