module Torre (
input [5:0] pos,
input [0:63] Ocupada,
input [0:63] Enemiga,
output [0:63] Mov_leg
);

wire [2:0] col = pos[2:0];
wire [2:0] fila = pos[5:3];

wire [0:7] fila_oc, fila_en;
wire [0:7] col_oc, col_en;

genvar k;
generate
    for (k = 0; k < 8; k = k + 1)
    begin : extraer_fc
        localparam [2:0] K3 = k;
        assign fila_oc[k] = Ocupada[{fila, K3}];
        assign fila_en[k] = Enemiga[{fila, K3}];
        assign col_oc[k]  = Ocupada[{K3, col}];
        assign col_en[k]  = Enemiga[{K3, col}];
    end
endgenerate

integer i;
reg flagD, flagA, flagI, flagDA;
reg [0:7] fila_mov, col_mov;

always @(*)
begin
    flagDA = 1'b0;
    flagI  = 1'b0;
    flagD  = 1'b0;
    flagA  = 1'b0;

    fila_mov = 8'd0;
    col_mov  = 8'd0;

    //Derecha
    for (i = 0; i < 8; i = i + 1)
    begin
        if ((flagD == 1'b0) && (i[2:0] > col))
        begin
            if (~fila_oc[i])
            begin
                fila_mov[i] = 1'b1;
            end
            else if (fila_en[i])
            begin
                fila_mov[i] = 1'b1;
                flagD = 1'b1;
            end
            else
            begin
                flagD = 1'b1;
            end
        end
    end

    //Izquierda
    for (i = 7; i >= 0; i = i - 1)
    begin
        if ((flagI == 1'b0) && (i[2:0] < col))
        begin
            if (~fila_oc[i])
            begin
                fila_mov[i] = 1'b1;
            end
            else if (fila_en[i])
            begin
                fila_mov[i] = 1'b1;
                flagI = 1'b1;
            end
            else
            begin
                flagI = 1'b1;
            end
        end
    end

    //Arriba
    for (i = 0; i < 8; i = i + 1)
    begin
        if ((flagA == 1'b0) && (i[2:0] > fila))
        begin
            if (~col_oc[i])
            begin
                col_mov[i] = 1'b1;
            end
            else if (col_en[i])
            begin
                col_mov[i] = 1'b1;
                flagA = 1'b1;
            end
            else
            begin
                flagA = 1'b1;
            end
        end
    end

    //Down (Abajo)
    for (i = 7; i >= 0; i = i - 1)
    begin
        if ((flagDA == 1'b0) && (i[2:0] < fila))
        begin
            if (~col_oc[i])
            begin
                col_mov[i] = 1'b1;
            end
            else if (col_en[i])
            begin
                col_mov[i] = 1'b1;
                flagDA = 1'b1;
            end
            else
            begin
                flagDA = 1'b1;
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
            assign Mov_leg[{R3, C3}] = (R3 == fila) ? fila_mov[c] :
                                       (C3 == col)  ? col_mov[r]  : 1'b0;
        end
    end
endgenerate

endmodule
