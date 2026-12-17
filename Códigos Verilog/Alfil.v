module Alfil (
input [5:0] pos,
input [0:63] ocupada,
input [0:63] Enemiga,
output [0:63] Mov_leg
);

wire [2:0] col = pos[2:0];
wire [2:0] fila = pos[5:3];

wire [2:0] d1_fila [0:7];
wire [2:0] d2_fila [0:7];
wire [0:7] d1_in, d2_in;
wire [0:7] d1_oc, d1_en;
wire [0:7] d2_oc, d2_en;

genvar k;
generate
    for (k = 0; k < 8; k = k + 1)
    begin : extraer_diag
        localparam [4:0] K5 = k;
        wire [4:0] r1 = {2'b00, fila} + K5 - {2'b00, col};
        wire [4:0] r2 = {2'b00, fila} + {2'b00, col} - K5;

        assign d1_in[k]   = (r1[4:3] == 2'b00);
        assign d1_fila[k] = r1[2:0];
        assign d1_oc[k]   = ocupada[{r1[2:0], K5[2:0]}];
        assign d1_en[k]   = Enemiga[{r1[2:0], K5[2:0]}];

        assign d2_in[k]   = (r2[4:3] == 2'b00);
        assign d2_fila[k] = r2[2:0];
        assign d2_oc[k]   = ocupada[{r2[2:0], K5[2:0]}];
        assign d2_en[k]   = Enemiga[{r2[2:0], K5[2:0]}];
    end
endgenerate

integer i;
reg flagDA, flagIA, flagID, flagDD;
reg [0:7] d1_mov, d2_mov;

always @(*)
begin
    flagDA = 1'b0;
    flagIA = 1'b0;
    flagID = 1'b0;
    flagDD = 1'b0;

    d1_mov = 8'd0;
    d2_mov = 8'd0;

    //Derecha arriba
    for (i = 0; i < 8; i = i + 1)
    begin
        if ((flagDA == 1'b0) && (i[2:0] > col))
        begin
            if (~d1_in[i])
            begin
                flagDA = 1'b1;
            end
            else if (~d1_oc[i])
            begin
                d1_mov[i] = 1'b1;
            end
            else if (d1_en[i])
            begin
                d1_mov[i] = 1'b1;
                flagDA = 1'b1;
            end
            else
            begin
                flagDA = 1'b1;
            end
        end
    end

    //Izquierda arriba
    for (i = 7; i >= 0; i = i - 1)
    begin
        if ((flagIA == 1'b0) && (i[2:0] < col))
        begin
            if (~d2_in[i])
            begin
                flagIA = 1'b1;
            end
            else if (~d2_oc[i])
            begin
                d2_mov[i] = 1'b1;
            end
            else if (d2_en[i])
            begin
                d2_mov[i] = 1'b1;
                flagIA = 1'b1;
            end
            else
            begin
                flagIA = 1'b1;
            end
        end
    end

    //Derecha Down
    for (i = 0; i < 8; i = i + 1)
    begin
        if ((flagDD == 1'b0) && (i[2:0] > col))
        begin
            if (~d2_in[i])
            begin
                flagDD = 1'b1;
            end
            else if (~d2_oc[i])
            begin
                d2_mov[i] = 1'b1;
            end
            else if (d2_en[i])
            begin
                d2_mov[i] = 1'b1;
                flagDD = 1'b1;
            end
            else
            begin
                flagDD = 1'b1;
            end
        end
    end

    //Izquierda Down
    for (i = 7; i >= 0; i = i - 1)
    begin
        if ((flagID == 1'b0) && (i[2:0] < col))
        begin
            if (~d1_in[i])
            begin
                flagID = 1'b1;
            end
            else if (~d1_oc[i])
            begin
                d1_mov[i] = 1'b1;
            end
            else if (d1_en[i])
            begin
                d1_mov[i] = 1'b1;
                flagID = 1'b1;
            end
            else
            begin
                flagID = 1'b1;
            end
        end
    end
end

genvar r, c;
generate
    for (r = 0; r < 8; r = r + 1)
    begin : map_r
        for (c = 0; c < 8; c = c + 1)
        begin : map_c
            localparam [2:0] R3 = r;
            localparam [2:0] C3 = c;
            assign Mov_leg[{R3, C3}] = (d1_mov[c] && (d1_fila[c] == R3))
                                     | (d2_mov[c] && (d2_fila[c] == R3));
        end
    end
endgenerate

endmodule