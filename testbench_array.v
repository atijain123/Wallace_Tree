`timescale 1ns/1ps

module tb_multiplier_compare;

    // Clock and Reset
    reg clock, reset;

    // Inputs
    reg [15:0] A, B;
    // Outputs
    wire [31:0] array_prod;

    // Internal for comparison
    reg [31:0] expected;

    // DUT 2: Array Multiplier
    array_multiplier #(.N(16)) uut_array (
        .A(A),
        .B(B),
        .P(array_prod)
    );

    // Clock generation (10ns period)
    always #5 clock = ~clock;

    integer i;
    integer error_count = 0;

    initial begin

        // Initialize
        clock = 0;
        reset = 1;
        A = 0;
        B = 0;
        #20 reset = 0;  // release reset

        // Test 20 random cases
        for (i = 0; i < 20; i = i + 1) begin
            A = $random;  
            B = $random;
            expected = A * B;

            // Display results
            $display("TEST %0d:", i + 1);
            $display("A = %d (0x%h), B = %d (0x%h), Array Multiplier Output: %d (0x%h), Expected (A*B): %d (0x%h)", A, A, B, B, array_prod, array_prod, expected, expected);

            // Check correctness
            if (array_prod !== expected)
                $display("❌ ARRAY MISMATCH");

            if (array_prod === expected)
                $display("✅ PASS\n");
            else begin
                error_count = error_count + 1;
                $display("----------------------------------------------\n");
            end
        end

        $display("==============================================");
        if (error_count == 0)
            $display("✅ ALL TESTS PASSED SUCCESSFULLY!");
        else
            $display("❌ %0d TEST(S) FAILED!", error_count);
        $display("==============================================\n");

        $stop;
    end

endmodule
