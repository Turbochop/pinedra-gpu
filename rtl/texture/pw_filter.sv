// Experimental sampler stage for Pinedra 1.6.3. Two adjacent RGBA channels
// share a product. Delta mode returns a Q8.8 delta modulo 65536 instead
// of a biased interpolation, so the two terms need only one final rounding.
module pw_pair #(parameter MULTSTYLE="dsp")(
    input logic clk, delta,
    input logic [15:0] a,b, input logic [7:0] f,
    output logic [31:0] y
);
    logic [7:0] scale;
    logic [15:0] mag, origin1, origin2;
    logic [1:0] minus1, minus2;
    (* multstyle = MULTSTYLE *) logic [31:0] product;
    always_ff @(posedge clk) begin
        scale <= f;
        product <= {mag[15:8],8'b0,mag[7:0]} * scale;
        minus2 <= minus1;
        origin1 <= delta ? 16'd0 : a;
        origin2 <= origin1;
    end
    logic raw1, raw2;
    always_ff @(posedge clk) begin raw1 <= delta; raw2 <= raw1; end
    genvar c;
    generate for (c=0; c<2; c=c+1) begin : lane
        wire [7:0] src=a[c*8+:8], dst=b[c*8+:8];
        wire [15:0] p=product[16*c+:16];
        wire [15:0] offset={origin2[8*c+:8],!raw2,7'b0};
        always_ff @(posedge clk) begin
            minus1[c] <= src>dst;
            mag[8*c+:8] <= src>dst ? src-dst : dst-src;
            y[16*c+:16] <= minus2[c] ? offset-p : offset+p;
        end
    end endgenerate
endmodule

// Same six stages as the stock bilinear unit. The mode travels with each
// incoming sample. Nearest uses zero fractions and returns t00 in both modes.
module pw_filter #(
    parameter MULTSTYLE="dsp"
)(
    input logic clk, three,
    input logic [31:0] t00,t10,t01,t11,
    input logic [7:0] fu,fv,
    output wire [31:0] result
);
    wire [5:0] diag = {1'b0,fu[7:3]} + {1'b0,fv[7:3]};
    wire hi=three && diag[5];
    wire [7:0] x={fu[7:3],3'b0}, y={fv[7:3],3'b0};
    wire [7:0] wx = three ? (hi ? -x : x) : fu;
    wire [7:0] wy = three ? (hi ? -y : y) : fu;
    wire [31:0] anchor = hi ? t11 : t00;
    wire [31:0] xedge = hi ? t01 : t10;
    wire [31:0] yedge = hi ? t10 : t01;
    logic [7:0] v1,v2,v3;
    logic [5:0] pick;
    logic [31:0] sum4,sum5,sum6;
    wire [31:0] ordinary;
    always_ff @(posedge clk) begin
        v1<=fv; v2<=v1; v3<=v2;
        pick <= {pick[4:0],three};
        sum5<=sum4; sum6<=sum5;
    end
    wire [31:0] second_a=three ? anchor : t01;
    wire [31:0] second_b=three ? yedge : t11;
    genvar pair,j;
    generate for (pair=0;pair<2;pair=pair+1) begin : pair_stage
        wire [31:0] p,q;
        localparam integer k=16*pair;
        pw_pair #(.MULTSTYLE(MULTSTYLE)) horiz(clk,1'b0,anchor[k+:16],xedge[k+:16],wx,p);
        pw_pair #(.MULTSTYLE(MULTSTYLE)) vert(clk,three,second_a[k+:16],second_b[k+:16],wy,q);
        // Unchanged final two-channel lerp from Pinedra GPU.
        lerp8x2 #(.MULTSTYLE(MULTSTYLE)) finish(clk,p[15:8],q[15:8],p[31:24],q[31:24],
                                                v3,ordinary[k+:8],ordinary[k+8+:8]);
        for (j=0;j<2;j=j+1) begin : channel
            wire [15:0] total=p[16*j+:16]+q[16*j+:16];
            always_ff @(posedge clk) sum4[k+8*j+:8] <= total[15:8];
        end
    end endgenerate
    assign result=pick[5] ? sum6 : ordinary;
endmodule
