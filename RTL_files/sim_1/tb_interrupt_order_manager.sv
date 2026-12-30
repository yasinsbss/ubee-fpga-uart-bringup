`timescale 1ns/1ps
module tb_interrupt_order_manager;
  reg [15:0] inputs;
  wire [15:0] result;
  integer v;
  interrupt_order_manager dut (
    .in_0(inputs[0]), .in_1(inputs[1]), .in_2(inputs[2]), .in_3(inputs[3]),
    .in_4(inputs[4]), .in_5(inputs[5]), .in_6(inputs[6]), .in_7(inputs[7]),
    .in_8(inputs[8]), .in_9(inputs[9]), .in_10(inputs[10]), .in_11(inputs[11]),
    .in_12(inputs[12]), .in_13(inputs[13]), .in_14(inputs[14]), .in_15(inputs[15]),
    .interrupt_array(result)
  );
  initial begin
    for (v=0; v<65536; v=v+1) begin
      inputs=v; #1;
      if (result !== inputs) $fatal(1,"IRQ mismatch: in=%h out=%h",inputs,result);
    end
    $display("PASS: interrupt_order_manager: 65536 binary vectors checked");
    $finish;
  end
endmodule
