`timescale 1ns/1ps
module tb_bram_hw1;
  reg clk=0, rst_n=0;
  always #5 clk=~clk;
  reg [1:0] valid=0, wr=0, ready=3;
  wire [1:0] req_ready, rsp_valid, err;
  reg [31:0] addr[0:1], wdata[0:1];
  reg [3:0] strb[0:1];
  wire [31:0] rdata[0:1];
  integer checks=0;
  uBee_native_bram #(.WORDS(2313),.BASE_ADDRESS(32'h80000000),.READ_ONLY(1),
    .INIT_FILE("compiled_assembly_files/imem.hex")) rom (
    .clk_i(clk),.rst_ni(rst_n),.req_valid_i(valid[0]),.req_ready_o(req_ready[0]),
    .req_write_i(wr[0]),.req_addr_i(addr[0]),.req_wdata_i(wdata[0]),.req_wstrb_i(strb[0]),
    .rsp_valid_o(rsp_valid[0]),.rsp_ready_i(ready[0]),.rsp_rdata_o(rdata[0]),.rsp_err_o(err[0])
  );
  uBee_native_bram #(.WORDS(256),.BASE_ADDRESS(32'h20000000),
    .INIT_FILE("compiled_assembly_files/dmem.hex")) ram (
    .clk_i(clk),.rst_ni(rst_n),.req_valid_i(valid[1]),.req_ready_o(req_ready[1]),
    .req_write_i(wr[1]),.req_addr_i(addr[1]),.req_wdata_i(wdata[1]),.req_wstrb_i(strb[1]),
    .rsp_valid_o(rsp_valid[1]),.rsp_ready_i(ready[1]),.rsp_rdata_o(rdata[1]),.rsp_err_o(err[1])
  );
  task access;
    input integer channel;
    input [31:0] a;
    input write_en;
    input [31:0] d;
    input [3:0] be;
    input [31:0] expected;
    input expected_error;
    begin
      @(negedge clk);
      addr[channel]=a; wr[channel]=write_en; wdata[channel]=d; strb[channel]=be;
      valid[channel]=1;
      @(posedge clk); #1;
      if (!rsp_valid[channel] || err[channel] !== expected_error || rdata[channel] !== expected)
        $fatal(1,"BRAM check failed: ch=%0d addr=%h data=%h expected=%h err=%b",channel,a,rdata[channel],expected,err[channel]);
      checks=checks+1;
      @(negedge clk); valid[channel]=0;
      @(posedge clk); #1;
    end
  endtask
  initial begin
    addr[0]=0;addr[1]=0;wdata[0]=0;wdata[1]=0;strb[0]=0;strb[1]=0;
    repeat(3) @(negedge clk);
    rst_n=1;
    access(0,32'h80000000,0,0,0,32'h800002b7,0);
    access(1,32'h20000300,0,0,0,32'h6c6c6548,0);
    access(0,32'h80000000,1,32'hdeadbeef,15,32'h800002b7,1);
    access(0,32'h80000000,0,0,0,32'h800002b7,0);
    access(1,32'h20000000,1,32'h11223344,15,0,0);
    access(1,32'h20000000,0,0,0,32'h11223344,0);
    access(1,32'h20000000,1,32'haabbccdd,4'b0101,32'h11223344,0);
    access(1,32'h20000000,0,0,0,32'h11bb33dd,0);
    access(1,32'h20000400,0,0,0,0,1);
    access(1,32'h1ffffffc,0,0,0,0,1);
    @(negedge clk);
    ready[1]=0;valid[1]=1;wr[1]=0;addr[1]=32'h20000000;
    @(posedge clk);#1;
    if (!rsp_valid[1] || req_ready[1] || rdata[1] !== 32'h11bb33dd) $fatal(1,"hold start failed");
    @(negedge clk);valid[1]=0;
    repeat(3) begin
      @(posedge clk);#1;
      if (!rsp_valid[1] || req_ready[1] || rdata[1] !== 32'h11bb33dd) $fatal(1,"backpressure failed");
    end
    checks=checks+1;
    @(negedge clk);ready[1]=1;
    @(posedge clk);#1;
    if(rsp_valid[1]) $fatal(1,"response did not retire");
    checks=checks+1;
    $display("PASS: uBee_native_bram: %0d checks (init, read-only, byte strobes, bounds, backpressure)",checks);
    $finish;
  end
endmodule
