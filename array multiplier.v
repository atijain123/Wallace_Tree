// 16-bit Unsigned Array Multiplier
// --------------------------------

module array_multiplier #(
    parameter N = 16  // Bit width (default: 16)
)(
    input  wire [N-1:0] A,   // Multiplicand
    input  wire [N-1:0] B,   // Multiplier
    output wire [2*N-1:0] P  // Product
);

    // Partial product matrix
    wire [N-1:0] pp [N-1:0];

    // Generate partial products
    genvar i, j;
    generate
        for (i = 0; i < N; i = i + 1) begin : gen_pp_rows
            for (j = 0; j < N; j = j + 1) begin : gen_pp_cols
                assign pp[i][j] = A[j] & B[i];
            end
        end
    endgenerate

    // Accumulate partial products
    wire [2*N-1:0] sum [N:0];
    assign sum[0] = { {(N){1'b0}}, pp[0] }; // First partial product (no shift)

    generate
        for (i = 1; i < N; i = i + 1) begin : gen_accumulate
            assign sum[i] = sum[i-1] + ({ {(N-i){1'b0}}, pp[i], {i{1'b0}} });
        end
    endgenerate

    // Final product
    assign P = sum[N-1];

endmodule