`timescale 1ns/1ps

module switch_4port_tb;

  // ============================================
  // PARAMETERS AND CLOCK/RESET
  // ============================================
  localparam CLK_PERIOD = 10;
  localparam NUM_PORTS = 4;
  
  logic clk;
  logic rst_n;
  
  // Clock generation
  initial begin
	clk = 0;
	forever #(CLK_PERIOD/2) clk = ~clk;
  end
  
  // Reset generation
  initial begin
	rst_n = 0;
	#100;
	rst_n = 1;
  end
  
  // ============================================
  // DUT INTERFACE SIGNALS
  // ============================================
  
  // Port 0 interface
  logic        valid_in_0;
  logic [3:0]  source_in_0;
  logic [3:0]  target_in_0;
  logic [7:0]  data_in_0;
  logic        valid_out_0;
  logic [3:0]  source_out_0;
  logic [3:0]  target_out_0;
  logic [7:0]  data_out_0;
  
  // Port 1 interface
  logic        valid_in_1;
  logic [3:0]  source_in_1;
  logic [3:0]  target_in_1;
  logic [7:0]  data_in_1;
  logic        valid_out_1;
  logic [3:0]  source_out_1;
  logic [3:0]  target_out_1;
  logic [7:0]  data_out_1;
  
  // Port 2 interface
  logic        valid_in_2;
  logic [3:0]  source_in_2;
  logic [3:0]  target_in_2;
  logic [7:0]  data_in_2;
  logic        valid_out_2;
  logic [3:0]  source_out_2;
  logic [3:0]  target_out_2;
  logic [7:0]  data_out_2;
  
  // Port 3 interface
  logic        valid_in_3;
  logic [3:0]  source_in_3;
  logic [3:0]  target_in_3;
  logic [7:0]  data_in_3;
  logic        valid_out_3;
  logic [3:0]  source_out_3;
  logic [3:0]  target_out_3;
  logic [7:0]  data_out_3;
  
  // ============================================
  // TEST VARIABLES AND COUNTERS
  // ============================================
  integer test_count = 0;
  integer pass_count = 0;
  integer fail_count = 0;
  
  // Expected packets storage
  typedef struct {
	logic [7:0] data;
	int port_num;
  } expected_packet_t;
  
  expected_packet_t expected_packets [$];
  
  // Received packets storage
  typedef struct {
	logic [7:0] data;
	int port_num;
	int time_received;
  } received_packet_t;
  
  received_packet_t received_packets [$];
  
  // ============================================
  // DUT INSTANTIATION
  // ============================================
  switch_4port dut (
	.clk(clk),
	.rst_n(rst_n),
	
	// Port 0
	.valid_in_0(valid_in_0),
	.source_in_0(source_in_0),
	.target_in_0(target_in_0),
	.data_in_0(data_in_0),
	.valid_out_0(valid_out_0),
	.source_out_0(source_out_0),
	.target_out_0(target_out_0),
	.data_out_0(data_out_0),
	
	// Port 1
	.valid_in_1(valid_in_1),
	.source_in_1(source_in_1),
	.target_in_1(target_in_1),
	.data_in_1(data_in_1),
	.valid_out_1(valid_out_1),
	.source_out_1(source_out_1),
	.target_out_1(target_out_1),
	.data_out_1(data_out_1),
	
	// Port 2
	.valid_in_2(valid_in_2),
	.source_in_2(source_in_2),
	.target_in_2(target_in_2),
	.data_in_2(data_in_2),
	.valid_out_2(valid_out_2),
	.source_out_2(source_out_2),
	.target_out_2(target_out_2),
	.data_out_2(data_out_2),
	
	// Port 3
	.valid_in_3(valid_in_3),
	.source_in_3(source_in_3),
	.target_in_3(target_in_3),
	.data_in_3(data_in_3),
	.valid_out_3(valid_out_3),
	.source_out_3(source_out_3),
	.target_out_3(target_out_3),
	.data_out_3(data_out_3)
  );
  
  // ============================================
  // HELPER TASKS 
  // ============================================
  
  // Task to send a single packet
  task send_packet;
	input logic [3:0] src_port;
	input logic [3:0] tgt_mask;
	input logic [7:0] data;
	input integer port_num;
	
	begin
	  // Wait for next clock edge
	  @(posedge clk);
	  
	  case(port_num)
		0: begin
		  valid_in_0 = 1'b1;
		  source_in_0 = src_port;
		  target_in_0 = tgt_mask;
		  data_in_0 = data;
		end
		1: begin
		  valid_in_1 = 1'b1;
		  source_in_1 = src_port;
		  target_in_1 = tgt_mask;
		  data_in_1 = data;
		end
		2: begin
		  valid_in_2 = 1'b1;
		  source_in_2 = src_port;
		  target_in_2 = tgt_mask;
		  data_in_2 = data;
		end
		3: begin
		  valid_in_3 = 1'b1;
		  source_in_3 = src_port;
		  target_in_3 = tgt_mask;
		  data_in_3 = data;
		end
	  endcase
	  
	  // Add expected packets based on target mask
	  if (tgt_mask[0]) expected_packets.push_back('{data: data, port_num: 0});
	  if (tgt_mask[1]) expected_packets.push_back('{data: data, port_num: 1});
	  if (tgt_mask[2]) expected_packets.push_back('{data: data, port_num: 2});
	  if (tgt_mask[3]) expected_packets.push_back('{data: data, port_num: 3});
	  
	  // Deassert valid after one cycle
	  @(posedge clk);
	  case(port_num)
		0: valid_in_0 = 1'b0;
		1: valid_in_1 = 1'b0;
		2: valid_in_2 = 1'b0;
		3: valid_in_3 = 1'b0;
	  endcase
	  
	  test_count++;
	  $display("[%0t] Sent packet: src=%4b, tgt=%4b, data=%02x from port %0d", 
			   $time, src_port, tgt_mask, data, port_num);
	end
  endtask
  
  // Task to initialize all inputs
  task initialize_inputs;
	begin
	  valid_in_0 = 1'b0;
	  source_in_0 = 4'b0000;
	  target_in_0 = 4'b0000;
	  data_in_0 = 8'h00;
	  
	  valid_in_1 = 1'b0;
	  source_in_1 = 4'b0000;
	  target_in_1 = 4'b0000;
	  data_in_1 = 8'h00;
	  
	  valid_in_2 = 1'b0;
	  source_in_2 = 4'b0000;
	  target_in_2 = 4'b0000;
	  data_in_2 = 8'h00;
	  
	  valid_in_3 = 1'b0;
	  source_in_3 = 4'b0000;
	  target_in_3 = 4'b0000;
	  data_in_3 = 8'h00;
	end
  endtask
  
  // Monitor outputs and store received packets
  always @(posedge clk) begin
	if (valid_out_0) begin
	  received_packets.push_back('{data: data_out_0, port_num: 0, time_received: $time});
	end
	if (valid_out_1) begin
	  received_packets.push_back('{data: data_out_1, port_num: 1, time_received: $time});
	end
	if (valid_out_2) begin
	  received_packets.push_back('{data: data_out_2, port_num: 2, time_received: $time});
	end
	if (valid_out_3) begin
	  received_packets.push_back('{data: data_out_3, port_num: 3, time_received: $time});
	end
  end
  
  logic found;
  
  // Fixed compare_packets task
  task compare_packets;
	integer local_pass, local_fail;
	expected_packet_t expected_copy [$];
	received_packet_t received_copy [$];
	begin
	  local_pass = 0;
	  local_fail = 0;
	  
	  // Create copies to avoid modifying originals
	  expected_copy = expected_packets;
	  received_copy = received_packets;
	  
	  $display("\nComparing packets... (Expected: %0d, Received: %0d)", 
			   expected_copy.size(), received_copy.size());
	  
	  // First check: all expected packets should be received
	  while (expected_copy.size() > 0) begin
		automatic expected_packet_t expected = expected_copy.pop_front();
		automatic logic found = 1'b0;
		
		// Search for this packet in received packets
		for (int i = 0; i < received_copy.size(); i++) begin
		  if (received_copy[i].data == expected.data && 
			  received_copy[i].port_num == expected.port_num) begin
			$display("[%0t] PASS: Packet %02x received on port %0d (expected port %0d)", 
					 received_copy[i].time_received, expected.data, 
					 received_copy[i].port_num, expected.port_num);
			received_copy.delete(i);
			found = 1'b1;
			local_pass++;
			break;
		  end
		end
		
		if (!found) begin
		  $display("FAIL: Expected packet %02x on port %0d was NOT received", 
				   expected.data, expected.port_num);
		  local_fail++;
		end
	  end
	  
	  // Second check: no unexpected packets
	  if (received_copy.size() > 0) begin
		foreach (received_copy[i]) begin
		  $display("FAIL: Unexpected packet %02x received on port %0d at time %0t", 
				   received_copy[i].data, received_copy[i].port_num, 
				   received_copy[i].time_received);
		  local_fail++;
		end
	  end
	  
	  pass_count += local_pass;
	  fail_count += local_fail;
	  
	  // Clear the queues for next test
	  expected_packets = {};
	  received_packets = {};
	end
  endtask
  
  // ============================================
  // TEST SCENARIOS
  // ============================================
  
  // Test 1: Basic single-destination packets
  task test_single_destination;
	begin
	  $display("\n=== TEST 1: SINGLE-DESTINATION PACKETS ===");
	  
	  // Clear previous packets
	  expected_packets = {};
	  received_packets = {};
	  
	  // Port0 -> Port1
	  send_packet(4'b0001, 4'b0010, 8'hA1, 0);
	  #(20*CLK_PERIOD);
	  
	  // Port1 -> Port2
	  send_packet(4'b0010, 4'b0100, 8'hB2, 1);
	  #(20*CLK_PERIOD);
	  
	  // Port2 -> Port3
	  send_packet(4'b0100, 4'b1000, 8'hC3, 2);
	  #(20*CLK_PERIOD);
	  
	  // Port3 -> Port0
	  send_packet(4'b1000, 4'b0001, 8'hD4, 3);
	  #(30*CLK_PERIOD);
	  
	  compare_packets();
	end
  endtask
  
  // Test 2: Multicast packets
  task test_multicast;
	begin
	  $display("\n=== TEST 2: MULTICAST PACKETS ===");
	  
	  expected_packets = {};
	  received_packets = {};
	  
	  // Port0 -> Port1 & Port2 (2 destinations)
	  send_packet(4'b0001, 4'b0110, 8'hE5, 0);
	  #(30*CLK_PERIOD);
	  
	  // Port1 -> Port0 & Port3 (2 destinations)
	  send_packet(4'b0010, 4'b1001, 8'hF6, 1);
	  #(30*CLK_PERIOD);
	  
	  // Port2 -> Port1 & Port3 (2 destinations)
	  send_packet(4'b0100, 4'b1010, 8'h07, 2);
	  #(40*CLK_PERIOD);
	  
	  compare_packets();
	end
  endtask
  
  // Test 3: Broadcast packets
  task test_broadcast;
	begin
	  $display("\n=== TEST 3: BROADCAST PACKETS ===");
	  
	  expected_packets = {};
	  received_packets = {};
	  
	  // Port0 -> All ports
	  send_packet(4'b0001, 4'b1111, 8'h88, 0);
	  #(40*CLK_PERIOD);
	  
	  // Port3 -> All ports
	  send_packet(4'b1000, 4'b1111, 8'h99, 3);
	  #(40*CLK_PERIOD);
	  
	  compare_packets();
	end
  endtask
  
  // Test 4: Concurrent packet arrivals
  task test_concurrent;
	begin
	  $display("\n=== TEST 4: CONCURRENT PACKET ARRIVALS ===");
	  
	  expected_packets = {};
	  received_packets = {};
	  
	  // Send packets on all ports simultaneously
	  @(posedge clk);
	  
	  valid_in_0 = 1'b1;
	  source_in_0 = 4'b0001;
	  target_in_0 = 4'b0010;  // Port0 -> Port1
	  data_in_0 = 8'h11;
	  expected_packets.push_back('{data: 8'h11, port_num: 1});
	  
	  valid_in_1 = 1'b1;
	  source_in_1 = 4'b0010;
	  target_in_1 = 4'b0100;  // Port1 -> Port2
	  data_in_1 = 8'h22;
	  expected_packets.push_back('{data: 8'h22, port_num: 2});
	  
	  valid_in_2 = 1'b1;
	  source_in_2 = 4'b0100;
	  target_in_2 = 4'b1000;  // Port2 -> Port3
	  data_in_2 = 8'h33;
	  expected_packets.push_back('{data: 8'h33, port_num: 3});
	  
	  valid_in_3 = 1'b1;
	  source_in_3 = 4'b1000;
	  target_in_3 = 4'b0001;  // Port3 -> Port0
	  data_in_3 = 8'h44;
	  expected_packets.push_back('{data: 8'h44, port_num: 0});
	  
	  @(posedge clk);
	  initialize_inputs();
	  
	  #(50*CLK_PERIOD);
	  compare_packets();
	end
  endtask
  
  // Test 5: Back-to-back packets
  task test_back_to_back;
	begin
	  $display("\n=== TEST 5: BACK-TO-BACK PACKETS ===");
	  
	  expected_packets = {};
	  received_packets = {};
	  
	  // Send 6 packets back-to-back from Port0 to Port1
	  send_packet(4'b0001, 4'b0010, 8'h50, 0);
	  #(10*CLK_PERIOD);
	  send_packet(4'b0001, 4'b0010, 8'h51, 0);
	  #(10*CLK_PERIOD);
	  send_packet(4'b0001, 4'b0010, 8'h52, 0);
	  #(10*CLK_PERIOD);
	  send_packet(4'b0001, 4'b0010, 8'h53, 0);
	  #(10*CLK_PERIOD);
	  send_packet(4'b0001, 4'b0010, 8'h54, 0);
	  #(10*CLK_PERIOD);
	  send_packet(4'b0001, 4'b0010, 8'h55, 0);
	  #(10*CLK_PERIOD);
	  
	  #(100*CLK_PERIOD);
	  compare_packets();
	end
  endtask
  
  // Test 6: Round-robin arbitration
  // Test 6: Round-robin arbitration
  task test_round_robin;
	integer expected_order[$];
	integer received_order[$];
	integer packet_count;
	logic [7:0] random_data;
	logic found;
	begin
	  $display("\n=== TEST 6: ROUND-ROBIN ARBITRATION ===");
	  
	  // Test 6.1: Basic round-robin with 3 ports contending for Port1
	  $display("\n--- Test 6.1: Ports 0,2,3 -> Port1 (check arbitration) ---");
	  
	  expected_packets = {};
	  received_packets = {};
	  expected_order = {};
	  received_order = {};
	  
	  // Wait a bit to clear any pending state
	  #(20*CLK_PERIOD);
	  initialize_inputs();
	  
	  // Send packets from ports 0, 2, 3 to Port1 simultaneously
	  @(posedge clk);
	  
	  $display("[%0t] Sending simultaneous packets to Port1", $time);
	  valid_in_0 = 1'b1;
	  source_in_0 = 4'b0001;
	  target_in_0 = 4'b0010;  // Port0 -> Port1
	  data_in_0 = 8'h60;
	  $display("  Port0: data=%02x, target=Port1", data_in_0);
	  
	  valid_in_2 = 1'b1;
	  source_in_2 = 4'b0100;
	  target_in_2 = 4'b0010;  // Port2 -> Port1
	  data_in_2 = 8'h62;
	  $display("  Port2: data=%02x, target=Port1", data_in_2);
	  
	  valid_in_3 = 1'b1;
	  source_in_3 = 4'b1000;
	  target_in_3 = 4'b0010;  // Port3 -> Port1
	  data_in_3 = 8'h63;
	  $display("  Port3: data=%02x, target=Port1", data_in_3);
	  
	  // Add expected packets
	  expected_packets.push_back('{data: 8'h60, port_num: 1});
	  expected_packets.push_back('{data: 8'h62, port_num: 1});
	  expected_packets.push_back('{data: 8'h63, port_num: 1});
	  
	  @(posedge clk);
	  initialize_inputs();
	  
	  // Wait longer for arbitration to complete
	  #(150*CLK_PERIOD);
	  
	  // Check what we received
	  packet_count = 0;
	  foreach (received_packets[i]) begin
		if (received_packets[i].port_num == 1) begin
		  received_order.push_back(received_packets[i].data);
		  packet_count++;
		  $display("Packet %0d received on Port1: data=%02x at time %0t", 
				   packet_count, received_packets[i].data, received_packets[i].time_received);
		end
	  end
	  
	  if (packet_count == 3) begin
		$display("PASS: All 3 packets received on Port1");
	  end else begin
		$display("FAIL: Only %0d of 3 packets received on Port1", packet_count);
		// Show which packets are missing
		foreach (expected_packets[i]) begin
		  automatic logic [7:0] exp_data = expected_packets[i].data;
		   found = 1'b0;
		  foreach (received_packets[j]) begin
			if (received_packets[j].data == exp_data && received_packets[j].port_num == 1) begin
			  found = 1'b1;
			  break;
			end
		  end
		  if (!found) begin
			$display("  Missing packet: data=%02x", exp_data);
		  end
		end
	  end
	  
	  compare_packets();
	  
	  // Test 6.2: Verify round-robin pointer advances
	  $display("\n--- Test 6.2: Verify arbitration pointer advances ---");
	  
	  expected_packets = {};
	  received_packets = {};
	  
	  // First, send from port 1 to port 2
	  send_packet(4'b0010, 4'b0100, 8'h70, 1);
	  #(50*CLK_PERIOD);
	  
	  // Then send from ports 0, 1, 2, 3 to port 2 simultaneously
	  @(posedge clk);
	  $display("[%0t] Testing pointer advancement", $time);
	  
	  valid_in_0 = 1'b1;
	  source_in_0 = 4'b0001;
	  target_in_0 = 4'b0100;
	  data_in_0 = 8'h71;
	  
	  valid_in_1 = 1'b1;
	  source_in_1 = 4'b0010;
	  target_in_1 = 4'b0100;
	  data_in_1 = 8'h72;
	  
	  valid_in_2 = 1'b1;
	  source_in_2 = 4'b0100;
	  target_in_2 = 4'b0100;  // Self-loop, should be dropped
	  data_in_2 = 8'h73;
	  
	  valid_in_3 = 1'b1;
	  source_in_3 = 4'b1000;
	  target_in_3 = 4'b0100;
	  data_in_3 = 8'h74;
	  
	  // Add expected packets (excluding self-loop)
	  expected_packets.push_back('{data: 8'h71, port_num: 2});
	  expected_packets.push_back('{data: 8'h72, port_num: 2});
	  expected_packets.push_back('{data: 8'h74, port_num: 2});
	  
	  @(posedge clk);
	  initialize_inputs();
	  
	  #(150*CLK_PERIOD);
	  compare_packets();
	  
	  // Test 6.3: Sequential round-robin test
	  $display("\n--- Test 6.3: Sequential round-robin test ---");
	  
	  expected_packets = {};
	  received_packets = {};
	  
	  // Send packets one after another, all to port 0
	  $display("Sending sequential packets to Port0...");
	  send_packet(4'b0100, 4'b0001, 8'h80, 1);  // Port1 -> Port0
	  #(30*CLK_PERIOD);
	  
	  send_packet(4'b0010, 4'b0001, 8'h81, 2);  // Port2 -> Port0
	  #(30*CLK_PERIOD);
	  
	  send_packet(4'b1000, 4'b0001, 8'h82, 3);  // Port3 -> Port0
	  #(30*CLK_PERIOD);
	  
	  send_packet(4'b0010, 4'b0001, 8'h83, 1);  // Port1 -> Port0
	  #(30*CLK_PERIOD);
	  
	 
	  
	  #(100*CLK_PERIOD);
	  compare_packets();
	  
	  // Test 6.4: Mixed destinations with proper waiting
	  $display("\n--- Test 6.4: Mixed destinations with proper arbitration ---");
	  
	  expected_packets = {};
	  received_packets = {};
	  
	  // Clear any state
	  #(50*CLK_PERIOD);
	  initialize_inputs();
	  
	  // Send packets with sufficient delay between them
	  $display("Sending mixed packets with delays...");
	  
	  // First set: Port0 -> Port2, Port1 -> Port2 (contention on Port2)
	  @(posedge clk);
	  valid_in_0 = 1'b1;
	  source_in_0 = 4'b0001;
	  target_in_0 = 4'b0100;  // Port0 -> Port2
	  data_in_0 = 8'hB0;
	  
	  valid_in_1 = 1'b1;
	  source_in_1 = 4'b0010;
	  target_in_1 = 4'b0100;  // Port1 -> Port2
	  data_in_1 = 8'hB1;
	  
	  expected_packets.push_back('{data: 8'hB0, port_num: 2});
	  expected_packets.push_back('{data: 8'hB1, port_num: 2});
	  
	  @(posedge clk);
	  initialize_inputs();
	  
	  // Wait for these to be processed
	  #(100*CLK_PERIOD);
	  
	  // Second set: Port2 -> Port1, Port3 -> Port1 (contention on Port1)
	  @(posedge clk);
	  valid_in_2 = 1'b1;
	  source_in_2 = 4'b0100;
	  target_in_2 = 4'b0010;  // Port2 -> Port1
	  data_in_2 = 8'hB2;
	  
	  valid_in_3 = 1'b1;
	  source_in_3 = 4'b1000;
	  target_in_3 = 4'b0010;  // Port3 -> Port1
	  data_in_3 = 8'hB3;
	  
	  expected_packets.push_back('{data: 8'hB2, port_num: 1});
	  expected_packets.push_back('{data: 8'hB3, port_num: 1});
	  
	  @(posedge clk);
	  initialize_inputs();
	  
	  // Wait longer for all processing
	  #(200*CLK_PERIOD);
	  
	  // Final verification
	  compare_packets();
	  
	  // Additional analysis
	  $display("\n--- Round-robin Analysis ---");
	  if (fail_count == 0) begin
		$display("PASS: All arbitration tests passed!");
		$display("Round-robin arbitration appears to be working correctly.");
	  end else begin
		$display("FAIL: Some arbitration tests failed.");
		$display("This suggests the switch may have issues with:");
		$display("  1. Handling multiple simultaneous packets to same port");
		$display("  2. Round-robin fairness");
		$display("  3. Output port contention resolution");
	  end
	  
	  // Reset for next test
	  #(50*CLK_PERIOD);
	end
  endtask
  
  // ============================================
  // MAIN TEST SEQUENCE
  // ============================================
  initial begin
	// Initialize
	initialize_inputs();
	
	// Wait for reset to complete
	#200;
	
	$display("\n========================================");
	$display("    FOUR-PORT SWITCH - STAGE A TEST");
	$display("    (Time-independent checking)");
	$display("========================================\n");
	
	// Run all tests
	test_single_destination();
	#(50*CLK_PERIOD);
	
	test_multicast();
	#(50*CLK_PERIOD);
	
	test_broadcast();
	#(50*CLK_PERIOD);
	
	test_concurrent();
	#(50*CLK_PERIOD);
	
	test_back_to_back();
	#(50*CLK_PERIOD);
	
	// NEW TEST: Round-robin arbitration
	test_round_robin();
	#(50*CLK_PERIOD);
	
	// Final summary
	$display("\n========================================");
	$display("          FINAL TEST SUMMARY");
	$display("========================================");
	$display("Total packets sent: %0d", test_count);
	$display("Total PASS: %0d", pass_count);
	$display("Total FAIL: %0d", fail_count);
	
	if (fail_count == 0) begin
	  $display("\n? ALL TESTS PASSED!");
	end else begin
	  $display("\n? SOME TESTS FAILED!");
	end
	
	// Final wait
	#(100*CLK_PERIOD);
	$finish;
  end
  
  // Timeout protection
  initial begin
	#5000000;  // 5ms timeout
	$display("\n? TEST TIMEOUT - Simulation took too long!");
	$finish;
  end
  
endmodule






