`timescale 1ns/1ps

module switch_port_tb;
  localparam CLK_PERIOD = 10;  
  
  logic clk;
  logic rst_n;
  logic valid_in;
  logic [3:0] source_in;
  logic [3:0] target_in;
  logic [7:0] data_in;
  logic valid_out;
  logic [3:0] source_out;
  logic [3:0] target_out;
  logic [7:0] data_out;
  logic granted;
  
  // Clock generation
  initial begin
	clk = 1'b0;
	forever #(CLK_PERIOD/2) clk = ~clk;
  end
  
  switch_port dut (
	.clk(clk),
	.rst_n(rst_n),
	.valid_in(valid_in),
	.source_in(source_in),
	.target_in(target_in),
	.data_in(data_in),
	.valid_out(valid_out),
	.source_out(source_out),
	.target_out(target_out),
	.data_out(data_out),
	.granted(granted)
  );
  
  initial begin
	$display("\n========================================");
	$display("Test: Two packets sequentially");
	$display("========================================\n");
	
	// Initialize
	valid_in = 1'b0;
	source_in = 4'b0;
	target_in = 4'b0;
	data_in = 8'b0;
	granted = 1'b0;
	
	// Apply reset
	$display("[%0t] Applying reset...", $time);
	rst_n = 1'b0;
	#(CLK_PERIOD * 3);
	rst_n = 1'b1;
	#(CLK_PERIOD);
	$display("[%0t] Reset released", $time);
	
	// Wait a bit
	repeat(2) @(posedge clk);
	
	// Test 1: First packet
	$display("\n[%0t] Test 1: First packet (AA)", $time);
	send_and_verify_packet(4'b0001, 4'b0010, 8'hAA, "First packet");
	
	// Test 2: Second packet
	$display("\n[%0t] Test 2: Second packet (BB)", $time);
	send_and_verify_packet(4'b0010, 4'b0100, 8'hBB, "Second packet");
	
	// Test 3: Third packet
	$display("\n[%0t] Test 3: Third packet (CC)", $time);
	send_and_verify_packet(4'b0100, 4'b1000, 8'hCC, "Third packet");
	
	$display("\n[%0t] ALL TESTS PASSED!", $time);
	$finish;
  end
  
  // Helper task to send and verify a packet
  task send_and_verify_packet(
	input logic [3:0] src,
	input logic [3:0] tgt,
	input logic [7:0] data,
	input string packet_name
  );
	int timeout;
  begin
	// Send packet
	$display("[%0t] Sending %s: Src=%4b, Tgt=%4b, Data=%2h", 
			 $time, packet_name, src, tgt, data);
	@(posedge clk);
	valid_in = 1'b1;
	source_in = src;
	target_in = tgt;
	data_in = data;
	@(posedge clk);
	valid_in = 1'b0;
	
	// Wait for valid_out
	timeout = 0;
	while (!valid_out && timeout < 50) begin
	  @(posedge clk);
	  timeout = timeout + 1;
	end
	
	if (!valid_out) begin
	  $display("[%0t] ERROR: Timeout waiting for valid_out", $time);
	  $finish;
	end
	
	// Verify outputs
	$display("[%0t] Packet ready: Src=%4b, Tgt=%4b, Data=%2h", 
			 $time, source_out, target_out, data_out);
	
	if (source_out !== src || target_out !== tgt || data_out !== data) begin
	  $display("[%0t] ERROR: Output mismatch!", $time);
	  $display("  Expected: Src=%4b, Tgt=%4b, Data=%2h", src, tgt, data);
	  $display("  Got:      Src=%4b, Tgt=%4b, Data=%2h", source_out, target_out, data_out);
	  $finish;
	end
	
	// Grant access
	@(posedge clk);
	granted = 1'b1;
	@(posedge clk);
	granted = 1'b0;
	
	// Wait for valid_out to go low
	timeout = 0;
	while (valid_out && timeout < 20) begin
	  @(posedge clk);
	  timeout = timeout + 1;
	end
	
	if (valid_out) begin
	  $display("[%0t] ERROR: valid_out didn't go low after grant", $time);
	  $finish;
	end
	
	// Wait a bit for state machine to settle
	repeat(3) @(posedge clk);
	
	$display("[%0t] PASS: %s transmitted successfully", $time, packet_name);
  end
  endtask
  
  // Monitor
  always @(posedge clk) begin
	if (valid_out) begin
	  $display("[%0t] MONITOR: valid_out=1, data=%2h", $time, data_out);
	end
  end
  
endmodule
