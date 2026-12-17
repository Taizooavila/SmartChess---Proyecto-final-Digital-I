module bt_driver (
input clk, reset,
input [0:255] Tab,
output TXD
);

reg [12:0] count;
reg clkd;

always @(posedge clk)
begin

if (count == 13'd2603)
begin
clkd = ~clkd;
count <= 13'd0;
end

else
count <= count + 13'd1;

end


reg[0:255] tab1 = 256'd0;
reg[0:255] tab2 = 256'd0;
reg[0:255] LTab = 256'd0;
reg[0:255] STab = 256'd0;
reg[4:0] BCount = 5'd0;
reg sending = 1'b0;
reg start = 1'b0;

wire busy;
wire [7:0] In = STab[0:7];

UART bt (clkd, start, rst_d, In, TXD, busy);

reg rst_d1 = 1'b0;
reg rst_d  = 1'b0;

always @(posedge clkd)
begin

	rst_d1 <= reset;
	rst_d  <= rst_d1;

	tab1 <= Tab;
	tab2 <= tab1;

	if (rst_d)
	begin
		LTab <= 256'd0;
		STab   <= 256'd0;
		BCount <= 5'd0;
		sending  <= 1'b0;
		start    <= 1'b0;
	end

	else if (!sending)
	begin
		start <= 1'b0;
		if (|(tab2 ^ LTab))
		begin
			LTab <= tab2;
			STab   <= tab2;
			BCount <= 5'd0;
			sending  <= 1'b1;
			start    <= 1'b1;
		end
	end

	else
	begin
		if (start)
		begin
			start <= 1'b0;
		end
		
		else if (!busy)
		begin
			if (BCount == 5'd31)
			begin
				sending  <= 1'b0;
				BCount <= 5'd0;
			end
			
			else
			begin
				STab   <= {STab[8:255], 8'd0};
				BCount <= BCount + 5'd1;
				start    <= 1'b1;
			end
			
		end
	end
end

endmodule