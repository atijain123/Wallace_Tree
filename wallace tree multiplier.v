// Step 1:- Making a Full Adder
module fulladder(input wire a,b,c, output wire sum,carry);
    assign sum=a^b^c;
    assign carry=(a&b)|(b&c)|(c&a);
endmodule

// Step 2:- 7 to 3 Compressor
module compressor_7_to_3(input wire w0,w1,w2,w3,w4,w5,w6, output wire sum, c0, c1);
    wire s1,s2,s3,s4,d1,d2,d3,d4;
    fulladder p1(.a(w0), .b(w1), .c(w2), .sum(s1), .carry(d1));
    fulladder p2(.a(w3), .b(w4), .c(w5), .sum(s2), .carry(d2));
    fulladder p3(.a(s1), .b(s2), .c(w6), .sum(s3), .carry(d3));
    fulladder p4(.a(d1), .b(d2), .c(d3), .sum(s4), .carry(d4));
    assign sum=s3;
    assign c0=s4;
    assign c1=d4;
endmodule

// Step 3:- 7 to 3 Array Compressor
module array_7_to_3_compressor(input wire [31:0] p0,p1,p2,p3,p4,p5,p6, output wire [31:0] psum, pc0, pc1);
    genvar j;
    generate
        for (j=0; j<32; j=j+1) begin
            compressor_7_to_3 multiply(.w0(p0[j]), .w1(p1[j]), .w2(p2[j]), .w3(p3[j]), .w4(p4[j]), .w5(p5[j]), .w6(p6[j]), .sum(psum[j]), .c0(pc0[j]), .c1(pc1[j]));
        end
    endgenerate
endmodule

// Step 4:- 3 to 2 Array Compressor
module array_3_to_2_compressor(input wire [31:0] a,b,c, output wire [31:0] sum, carry);
    assign sum=a^b^c;
    assign carry=((a&b)|(b&c)|(c&a))<<1;
endmodule

// Step 5:- 32-bit Han-Carlson Adder
// This adder offers a better trade-off between speed, area, and power.
// It uses a 16-bit prefix tree for 2-bit groups, reducing logic.
module han_carlson_adder(input wire [31:0] a,b, output wire [31:0] sum, output wire carry);
    wire [31:0] g0, p0, l;
    wire [15:0] g_grp, p_grp;
    wire [15:0] j0_16, k0_16, j1_16, k1_16, j2_16, k2_16, j3_16, k3_16, j4_16, k4_16;
    genvar i;

    // Step 1: Initial G (generate) and P (propagate)
    assign g0 = a & b; // g0[i] = a[i] & b[i]
    assign p0 = a ^ b; // p0[i] = a[i] ^ b[i]

    // Step 2: Form 2-bit Groups
    generate
        for (i=0; i<16; i=i+1) begin
            // Group Generate G[2k+1:2k] = g[2k+1] | (p[2k+1] & g[2k])
            assign g_grp[i] = g0[2*i+1] | (p0[2*i+1] & g0[2*i]);
            // Group Propagate P[2k+1:2k] = p[2k+1] & p[2k]
            assign p_grp[i] = p0[2*i+1] & p0[2*i];
        end
    endgenerate

    // Step 3: 16-bit Kogge-Stone Prefix Tree on Groups
    // This computes the prefixes for the 16 groups
    assign j0_16 = g_grp;
    assign k0_16 = p_grp;

    // Level 1 (dist=1)
    assign j1_16[0] = j0_16[0];
    assign k1_16[0] = k0_16[0];
    generate
        for (i=1; i<16; i=i+1) begin
            assign j1_16[i] = j0_16[i] | (k0_16[i] & j0_16[i-1]);
            assign k1_16[i] = k0_16[i] & k0_16[i-1];
        end
    endgenerate

    // Level 2 (dist=2)
    assign j2_16[1:0] = j1_16[1:0];
    assign k2_16[1:0] = k1_16[1:0];
    generate
        for (i=2; i<16; i=i+1) begin
            assign j2_16[i] = j1_16[i] | (k1_16[i] & j1_16[i-2]);
            assign k2_16[i] = k1_16[i] & k1_16[i-2];
        end
    endgenerate

    // Level 3 (dist=4)
    assign j3_16[3:0] = j2_16[3:0];
    assign k3_16[3:0] = k2_16[3:0];
    generate
        for (i=4; i<16; i=i+1) begin
            assign j3_16[i] = j2_16[i] | (k2_16[i] & j2_16[i-4]);
            assign k3_16[i] = k2_16[i] & k2_16[i-4];
        end
    endgenerate

    // Level 4 (dist=8)
    assign j4_16[7:0] = j3_16[7:0];
    assign k4_16[7:0] = k3_16[7:0];
    generate
        for (i=8; i<16; i=i+1) begin
            assign j4_16[i] = j3_16[i] | (k3_16[i] & j3_16[i-8]);
            assign k4_16[i] = k3_16[i] & k3_16[i-8];
        end
    endgenerate

    // Step 4: Compute all 32 carry-in bits (l[i] = C_in[i])
    // l[i] is the carry-in to bit 'i'
    assign l[0] = 1'b0; // No carry-in to bit 0
    
    // Compute even carries (l[2], l[4], ..., l[30]) from the prefix tree
    generate
        for (i=0; i<15; i=i+1) begin
            // Even carry C_in[2k+2] = G_grp[0..k]
            // l[2*i+2] is carry-in to bit 2*i+2
            assign l[2*i+2] = j4_16[i]; 
        end
    endgenerate
    
    // Compute odd carries (l[1], l[3], ..., l[31]) from the even carries
    generate
        for (i=0; i<16; i=i+1) begin
            // Odd carry C_in[2k+1] = g[2k] | (p[2k] & C_in[2k])
            // l[2*i+1] is carry-in to bit 2*i+1
            assign l[2*i+1] = g0[2*i] | (p0[2*i] & l[2*i]);
        end
    endgenerate

    // Step 5: Final Sum
    // sum[i] = p[i] ^ C_in[i]
    assign sum = p0 ^ l;

    // Step 6: Final Carry-out
    // C_out = C_in[32] = G_grp[0..15]
    assign carry = j4_16[15];

endmodule


// Step 6:- Wallace Multiplier (Pipelined) 4-Stages

module piped_wallace_mult (input wire clock, reset, input wire [15:0] x,y, output reg [31:0] prod);
    genvar i,j;
    wire [31:0] pp[0:15];
    generate
        for (i=0; i<16; i=i+1) begin : row
            for (j=0; j<32; j=j+1) begin : col
                if((j>=i)&&(j<i+16)) assign pp[i][j]=x[j-i]&y[i];
                else assign pp[i][j]=1'b0;
            end
        end
    endgenerate

    wire [31:0] s0,s1,c0,c1,c02,c12,c0_0,c1_0,c12_0,c02_0;
    array_7_to_3_compressor u1 (.p0(pp[0]), .p1(pp[1]), .p2(pp[2]), .p3(pp[3]), .p4(pp[4]), .p5(pp[5]), .p6(pp[6]), .psum(s0), .pc0(c0_0), .pc1(c02_0));
    array_7_to_3_compressor u2 (.p0(pp[7]), .p1(pp[8]), .p2(pp[9]), .p3(pp[10]), .p4(pp[11]), .p5(pp[12]), .p6(pp[13]), .psum(s1), .pc0(c1_0), .pc1(c12_0));
    assign c0=c0_0<<1;
    assign c1=c1_0<<1;
    assign c02=c02_0<<2;
    assign c12=c12_0<<2;
    
    //
    
    // Pipeline Register Stage 1
    reg [31:0] rs0, rs1, rc0, rc1, rc02, rc12, rpp14, rpp15;
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            rs0<=0;
            rs1<=0;
            rc0<=0;
            rc1<=0;
            rc02<=0;
            rc12<=0;
            rpp14<=0;
            rpp15<=0;
        end else begin
            rs0<=s0;
            rs1<=s1;
            rc0<=c0;
            rc1<=c1;
            rc02<=c02;
            rc12<=c12;
            rpp14<=pp[14];
            rpp15<=pp[15];
        end
    end

        wire [31:0] sum1,carry1,carry2, carry_1, carry_2;
        array_7_to_3_compressor p1 (.p0(rs0), .p1(rs1), .p2(rc0), .p3(rc1), .p4(rc02), .p5(rc12), .p6(rpp14), .psum(sum1), .pc0(carry_1), .pc1(carry_2));
        assign carry1=carry_1<<1;
        assign carry2=carry_2<<2;

        // Pipeline Register Stage 2
        reg [31:0] rsum1,rcarry1,rcarry2,rlast;
        always @(posedge clock or posedge reset) begin
            if (reset) begin
                rsum1<=0;
                rcarry1<=0;
                rcarry2<=0;
                rlast<=0;
            end else begin
                rsum1<=sum1;
                rcarry1<=carry1;
                rcarry2<=carry2;
                rlast<=rpp15;
            end
        end

        wire [31:0] sum, carry;
        wire [31:0] psum_1, pcarry_1;
        // array_4_to_2_compressor p3 (.w0(rsum1), .w1(rcarry1), .w2(rcarry2), .w3(rlast), .sum1(sum), .carry1(carry));
        array_3_to_2_compressor q1 (.a(rsum1), .b(rcarry1), .c(rcarry2), .sum(psum_1), .carry(pcarry_1));
        array_3_to_2_compressor q2 (.a(rlast), .b(psum_1), .c(pcarry_1), .sum(sum), .carry(carry));

        // Pipeline Register Stage 3
        reg [31:0] rsum, rcarry;
        always @(posedge clock or posedge reset) begin
            if (reset) begin
                rsum<=0;
                rcarry<=0;
            end else begin
                rsum<=sum;
                rcarry<=carry;
            end
        end

        wire [31:0] final_sum;
        wire final_carry;
        
        han_carlson_adder p2 (.a(rsum), .b(rcarry), .sum(final_sum), .carry(final_carry));

        // Pipeline Register Stage 4 (Final Output Register)
        always @(posedge clock or posedge reset) begin
            if (reset)
                prod<=0;
            else  
                prod<=final_sum;
        end
endmodule