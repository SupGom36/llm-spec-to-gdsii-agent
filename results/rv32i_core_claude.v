module rv32i_core #(parameter [31:0] RESET_PC = 32'h0000_0000) (
    input  wire        clk,
    input  wire        rst_n,
    output reg         mem_valid,
    output reg         mem_instr,
    input  wire        mem_ready,
    output reg  [31:0] mem_addr,
    output reg  [31:0] mem_wdata,
    output reg  [ 3:0] mem_wstrb,
    input  wire [31:0] mem_rdata,
    output reg         trap
);
    localparam S_START = 3'd0, S_FETCH = 3'd1, S_EXEC = 3'd2,
               S_LOAD  = 3'd3, S_STORE = 3'd4, S_TRAP = 3'd5;

    reg [2:0]  state;
    reg [31:0] pc;
    reg [31:0] ir;
    reg [1:0]  ld_off;

    reg [31:0] rf [1:31];

    wire [6:0] opc = ir[6:0];
    wire [2:0] f3  = ir[14:12];
    wire [4:0] rd  = ir[11:7];
    wire [4:0] rs1 = ir[19:15];
    wire [4:0] rs2 = ir[24:20];

    wire [31:0] rs1v = (rs1 == 5'd0) ? 32'd0 : rf[rs1];
    wire [31:0] rs2v = (rs2 == 5'd0) ? 32'd0 : rf[rs2];

    wire [31:0] immI = {{20{ir[31]}}, ir[31:20]};
    wire [31:0] immS = {{20{ir[31]}}, ir[31:25], ir[11:7]};
    wire [31:0] immB = {{19{ir[31]}}, ir[31], ir[7], ir[30:25], ir[11:8], 1'b0};
    wire [31:0] immU = {ir[31:12], 12'b0};
    wire [31:0] immJ = {{11{ir[31]}}, ir[31], ir[19:12], ir[20], ir[30:21], 1'b0};

    wire is_lui   = (opc == 7'b0110111);
    wire is_auipc = (opc == 7'b0010111);
    wire is_jal   = (opc == 7'b1101111);
    wire is_jalr  = (opc == 7'b1100111) && (f3 == 3'b000);
    wire is_br    = (opc == 7'b1100011) && (f3 != 3'b010) && (f3 != 3'b011);
    wire is_ld    = (opc == 7'b0000011) && (f3 == 3'b000 || f3 == 3'b001 || f3 == 3'b010 ||
                                            f3 == 3'b100 || f3 == 3'b101);
    wire is_st    = (opc == 7'b0100011) && (f3 == 3'b000 || f3 == 3'b001 || f3 == 3'b010);
    wire is_opi   = (opc == 7'b0010011);
    wire is_op    = (opc == 7'b0110011);
    wire is_fence = (opc == 7'b0001111);

    // ALU
    wire [31:0] a = rs1v;
    wire [31:0] b = is_op ? rs2v : immI;
    wire [4:0]  sh = b[4:0];
    wire        sub = is_op && ir[30];
    wire [31:0] addsub = sub ? (a - b) : (a + b);
    wire signed [31:0] sa = a;
    wire [31:0] sra_r = sa >>> sh;
    wire [31:0] srl_r = a >> sh;
    wire        lt  = ($signed(a) < $signed(b));
    wire        ltu = (a < b);
    reg  [31:0] alu;
    always @* begin
        case (f3)
            3'b000: alu = addsub;
            3'b001: alu = a << sh;
            3'b010: alu = {31'd0, lt};
            3'b011: alu = {31'd0, ltu};
            3'b100: alu = a ^ b;
            3'b101: alu = ir[30] ? sra_r : srl_r;
            3'b110: alu = a | b;
            default: alu = a & b;
        endcase
    end

    // branch
    wire beq  = (rs1v == rs2v);
    wire blt  = ($signed(rs1v) < $signed(rs2v));
    wire bltu = (rs1v < rs2v);
    reg  taken;
    always @* begin
        case (f3)
            3'b000: taken = beq;
            3'b001: taken = ~beq;
            3'b100: taken = blt;
            3'b101: taken = ~blt;
            3'b110: taken = bltu;
            default: taken = ~bltu;
        endcase
    end

    wire [31:0] pc4 = pc + 32'd4;
    wire [31:0] ld_addr = rs1v + immI;
    wire [31:0] st_addr = rs1v + immS;
    wire [31:0] jalr_t  = (rs1v + immI) & 32'hFFFF_FFFE;

    reg [31:0] npc;
    always @* begin
        if (is_jal)       npc = pc + immJ;
        else if (is_jalr) npc = jalr_t;
        else if (is_br && taken) npc = pc + immB;
        else              npc = pc4;
    end

    // load data extraction
    wire [31:0] lsh = mem_rdata >> {ld_off, 3'b000};
    reg  [31:0] ldv;
    always @* begin
        case (f3)
            3'b000: ldv = {{24{lsh[7]}}, lsh[7:0]};
            3'b001: ldv = {{16{lsh[15]}}, lsh[15:0]};
            3'b100: ldv = {24'd0, lsh[7:0]};
            3'b101: ldv = {16'd0, lsh[15:0]};
            default: ldv = mem_rdata;
        endcase
    end

    // register write
    reg        rf_we;
    reg [31:0] rf_wd;
    always @* begin
        rf_we = 1'b0;
        rf_wd = 32'd0;
        if (state == S_EXEC) begin
            if (is_lui)        begin rf_we = 1'b1; rf_wd = immU; end
            else if (is_auipc) begin rf_we = 1'b1; rf_wd = pc + immU; end
            else if (is_jal || is_jalr) begin rf_we = 1'b1; rf_wd = pc4; end
            else if (is_opi || is_op)   begin rf_we = 1'b1; rf_wd = alu; end
        end else if (state == S_LOAD && mem_ready) begin
            rf_we = 1'b1; rf_wd = ldv;
        end
        if (rd == 5'd0) rf_we = 1'b0;
    end

    always @(posedge clk) begin
        if (rf_we) rf[rd] <= rf_wd;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_START;
            pc        <= RESET_PC;
            ir        <= 32'd0;
            ld_off    <= 2'd0;
            mem_valid <= 1'b0;
            mem_instr <= 1'b0;
            mem_addr  <= 32'd0;
            mem_wdata <= 32'd0;
            mem_wstrb <= 4'd0;
            trap      <= 1'b0;
        end else begin
            case (state)
                S_START: begin
                    mem_valid <= 1'b1;
                    mem_instr <= 1'b1;
                    mem_addr  <= pc;
                    mem_wstrb <= 4'd0;
                    state     <= S_FETCH;
                end
                S_FETCH: begin
                    if (mem_valid && mem_ready) begin
                        ir        <= mem_rdata;
                        mem_valid <= 1'b0;
                        state     <= S_EXEC;
                    end
                end
                S_EXEC: begin
                    if (is_ld) begin
                        mem_valid <= 1'b1;
                        mem_instr <= 1'b0;
                        mem_addr  <= {ld_addr[31:2], 2'b00};
                        mem_wstrb <= 4'd0;
                        ld_off    <= ld_addr[1:0];
                        state     <= S_LOAD;
                    end else if (is_st) begin
                        mem_valid <= 1'b1;
                        mem_instr <= 1'b0;
                        mem_addr  <= {st_addr[31:2], 2'b00};
                        case (f3[1:0])
                            2'b00: begin
                                mem_wdata <= {4{rs2v[7:0]}};
                                mem_wstrb <= 4'b0001 << st_addr[1:0];
                            end
                            2'b01: begin
                                mem_wdata <= {2{rs2v[15:0]}};
                                mem_wstrb <= st_addr[1] ? 4'b1100 : 4'b0011;
                            end
                            default: begin
                                mem_wdata <= rs2v;
                                mem_wstrb <= 4'b1111;
                            end
                        endcase
                        state <= S_STORE;
                    end else if (is_lui || is_auipc || is_jal || is_jalr || is_br ||
                                 is_opi || is_op || is_fence) begin
                        pc        <= npc;
                        mem_valid <= 1'b1;
                        mem_instr <= 1'b1;
                        mem_addr  <= npc;
                        mem_wstrb <= 4'd0;
                        state     <= S_FETCH;
                    end else begin
                        trap  <= 1'b1;
                        state <= S_TRAP;
                    end
                end
                S_LOAD: begin
                    if (mem_valid && mem_ready) begin
                        pc        <= pc4;
                        mem_valid <= 1'b1;
                        mem_instr <= 1'b1;
                        mem_addr  <= pc4;
                        mem_wstrb <= 4'd0;
                        state     <= S_FETCH;
                    end
                end
                S_STORE: begin
                    if (mem_valid && mem_ready) begin
                        pc        <= pc4;
                        mem_valid <= 1'b1;
                        mem_instr <= 1'b1;
                        mem_addr  <= pc4;
                        mem_wstrb <= 4'd0;
                        state     <= S_FETCH;
                    end
                end
                default: begin
                    mem_valid <= 1'b0;
                    trap      <= 1'b1;
                    state     <= S_TRAP;
                end
            endcase
        end
    end
endmodule
