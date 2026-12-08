module nova_hazard_forward (
    // Hazard inputs
    input  logic       id_ex_mem_read,
    input  logic [4:0] id_ex_rd,
    input  logic [4:0] if_id_rs1,
    input  logic [4:0] if_id_rs2,
    input  logic       id_ex_is_mul,
    input  logic       mul_valid_out,

    // Forwarding inputs
    input  logic [4:0] id_ex_rs1,
    input  logic [4:0] id_ex_rs2,
    input  logic       ex_mem_vrf_we,
    input  logic [4:0] ex_mem_rd,
    input  logic       mem_wb_vrf_we,
    input  logic [4:0] mem_wb_rd,

    // Stall / Flush outputs
    output logic       pc_stall,
    output logic       if_id_stall,
    output logic       id_ex_stall,
    output logic       id_ex_flush,

    // Forwarding mux selects: 2'b00=VRF, 2'b01=EX/MEM, 2'b10=MEM/WB
    output logic [1:0] fwd_a,
    output logic [1:0] fwd_b
);

    logic load_use_hazard;
    logic mul_stall;

    assign load_use_hazard = id_ex_mem_read && (id_ex_rd != 5'd0) &&
                             ((id_ex_rd == if_id_rs1) || (id_ex_rd == if_id_rs2));

    assign mul_stall = id_ex_is_mul && !mul_valid_out;

    assign pc_stall    = load_use_hazard || mul_stall;
    assign if_id_stall = load_use_hazard || mul_stall;
    assign id_ex_stall = mul_stall;
    assign id_ex_flush = load_use_hazard && !mul_stall;

    // Forward A
    always_comb begin
        if (ex_mem_vrf_we && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs1))
            fwd_a = 2'b01;
        else if (mem_wb_vrf_we && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs1))
            fwd_a = 2'b10;
        else
            fwd_a = 2'b00;
    end

    // Forward B
    always_comb begin
        if (ex_mem_vrf_we && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs2))
            fwd_b = 2'b01;
        else if (mem_wb_vrf_we && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs2))
            fwd_b = 2'b10;
        else
            fwd_b = 2'b00;
    end

endmodule
