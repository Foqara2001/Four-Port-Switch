`timescale 1ns/1ps

module switch_4port (
  input  logic        clk,
  input  logic        rst_n,
  
  // Port 0 interface
  input  logic        valid_in_0,
  input  logic [3:0]  source_in_0,
  input  logic [3:0]  target_in_0,
  input  logic [7:0]  data_in_0,
  output logic        valid_out_0,
  output logic [3:0]  source_out_0,
  output logic [3:0]  target_out_0,
  output logic [7:0]  data_out_0,
  
  // Port 1 interface
  input  logic        valid_in_1,
  input  logic [3:0]  source_in_1,
  input  logic [3:0]  target_in_1,
  input  logic [7:0]  data_in_1,
  output logic        valid_out_1,
  output logic [3:0]  source_out_1,
  output logic [3:0]  target_out_1,
  output logic [7:0]  data_out_1,
  
  // Port 2 interface
  input  logic        valid_in_2,
  input  logic [3:0]  source_in_2,
  input  logic [3:0]  target_in_2,
  input  logic [7:0]  data_in_2,
  output logic        valid_out_2,
  output logic [3:0]  source_out_2,
  output logic [3:0]  target_out_2,
  output logic [7:0]  data_out_2,
  
  // Port 3 interface
  input  logic        valid_in_3,
  input  logic [3:0]  source_in_3,
  input  logic [3:0]  target_in_3,
  input  logic [7:0]  data_in_3,
  output logic        valid_out_3,
  output logic [3:0]  source_out_3,
  output logic [3:0]  target_out_3,
  output logic [7:0]  data_out_3
);

  // ============================================
  // PARAMETERS AND INTERNAL SIGNALS
  // ============================================
  localparam NUM_PORTS = 4;
  localparam FIFO_DEPTH = 4;
  localparam FIFO_PTR_WIDTH = 2;  
  
  // Internal packet structure
  typedef struct packed {
	logic        valid;
	logic [3:0]  source;
	logic [3:0]  target;
	logic [7:0]  data;
  } packet_t;
  
  // Outputs from each switch_port
  packet_t port_out [0:3];
  
  // Grant feedback to switch_ports
  logic granted_0, granted_1, granted_2, granted_3;
  
  // Crossbar requests (input wants to send to output)
  logic [3:0] crossbar_req [0:3];  // [input_port][output_port]
  
  // Round-Robin arbitration signals
  logic [1:0] arb_pointer [0:3];    // Pointer for each output port
  
  // Grant signals (which input is granted access to which output)
  logic [3:0] grant [0:3];           // [output_port][input_port]
  
  // FIFO signals
  packet_t fifo_data [0:3][0:FIFO_DEPTH-1];
  logic [FIFO_PTR_WIDTH-1:0] fifo_wr_ptr [0:3];
  logic [FIFO_PTR_WIDTH-1:0] fifo_rd_ptr [0:3];
  logic [FIFO_PTR_WIDTH:0] fifo_count [0:3];
  
  // Packet to write to FIFO (after arbitration)
  packet_t packet_to_write [0:3];
  logic write_enable [0:3];
  
  // ============================================
  // 1. INSTANTIATE FOUR SWITCH_PORT MODULES
  // ============================================
  
  switch_port port_0 (
	.clk(clk),
	.rst_n(rst_n),
	.valid_in(valid_in_0),
	.source_in(source_in_0),
	.target_in(target_in_0),
	.data_in(data_in_0),
	.valid_out(port_out[0].valid),
	.source_out(port_out[0].source),
	.target_out(port_out[0].target),
	.data_out(port_out[0].data),
	.granted(granted_0)  // Feedback from crossbar
  );
  
  switch_port port_1 (
	.clk(clk),
	.rst_n(rst_n),
	.valid_in(valid_in_1),
	.source_in(source_in_1),
	.target_in(target_in_1),
	.data_in(data_in_1),
	.valid_out(port_out[1].valid),
	.source_out(port_out[1].source),
	.target_out(port_out[1].target),
	.data_out(port_out[1].data),
	.granted(granted_1)  // Feedback from crossbar
  );
  
  switch_port port_2 (
	.clk(clk),
	.rst_n(rst_n),
	.valid_in(valid_in_2),
	.source_in(source_in_2),
	.target_in(target_in_2),
	.data_in(data_in_2),
	.valid_out(port_out[2].valid),
	.source_out(port_out[2].source),
	.target_out(port_out[2].target),
	.data_out(port_out[2].data),
	.granted(granted_2)  // Feedback from crossbar
  );
  
  switch_port port_3 (
	.clk(clk),
	.rst_n(rst_n),
	.valid_in(valid_in_3),
	.source_in(source_in_3),
	.target_in(target_in_3),
	.data_in(data_in_3),
	.valid_out(port_out[3].valid),
	.source_out(port_out[3].source),
	.target_out(port_out[3].target),
	.data_out(port_out[3].data),
	.granted(granted_3)  // Feedback from crossbar
  );
  
  // ============================================
  // 2. CROSSBAR REQUEST GENERATION
  // ============================================
  generate
	  for (genvar in_port = 0; in_port < NUM_PORTS; in_port++) begin : req_gen
		always_comb begin
		  for (int out_port = 0; out_port < NUM_PORTS; out_port++) begin
			// Request output port if packet is valid and targets this output
			// Skip self-loop (port sending to itself) unless it's a broadcast
			if (in_port == out_port) begin
			  // Allow self-loop only in the case of BROADCAST
			  if (port_out[in_port].target == 4'b1111) begin
				crossbar_req[in_port][out_port] = port_out[in_port].valid;
			  end else begin
				crossbar_req[in_port][out_port] = 1'b0;  // Never request self-loop except for BROADCAST
			  end
			end else begin
			  crossbar_req[in_port][out_port] = port_out[in_port].valid && 
												(port_out[in_port].target[out_port] == 1'b1);
			end
		  end
		end
	  end
	endgenerate

  // ============================================
  // 3. GRANT FEEDBACK TO SWITCH_PORTS
  // ============================================
  
  // Determine which input ports got granted access to any output
  always_comb begin
	granted_0 = 1'b0;
	granted_1 = 1'b0;
	granted_2 = 1'b0;
	granted_3 = 1'b0;
	
	for (int out_port = 0; out_port < NUM_PORTS; out_port++) begin
	  if (grant[out_port][0]) granted_0 = 1'b1;
	  if (grant[out_port][1]) granted_1 = 1'b1;
	  if (grant[out_port][2]) granted_2 = 1'b1;
	  if (grant[out_port][3]) granted_3 = 1'b1;
	end
  end
  
  // ============================================
  // 4. ROUND-ROBIN ARBITRATION
  // ============================================
  
  generate
	for (genvar out_port = 0; out_port < NUM_PORTS; out_port++) begin : arb_gen
	  // Round-robin arbitration per output port
	  always_comb begin
		grant[out_port] = 4'b0000;
		write_enable[out_port] = 1'b0;
		packet_to_write[out_port] = '{valid: 1'b0, source: 4'b0, target: 4'b0, data: 8'b0};
		
		// Only arbitrate if FIFO has space
		if (fifo_count[out_port] < FIFO_DEPTH) begin
		  // Start from current pointer and search for requests
		  for (int i = 0; i < NUM_PORTS; i++) begin
			automatic int idx = (arb_pointer[out_port] + i) % NUM_PORTS;
			
			if (crossbar_req[idx][out_port]) begin
			  grant[out_port][idx] = 1'b1;
			  write_enable[out_port] = 1'b1;
			  
			  // Store the packet that was granted
			  case (idx)
				0: packet_to_write[out_port] = port_out[0];
				1: packet_to_write[out_port] = port_out[1];
				2: packet_to_write[out_port] = port_out[2];
				3: packet_to_write[out_port] = port_out[3];
			  endcase
			  
			  break;
			end
		  end
		end
	  end
	  
	  // Update arbitration pointer
	  always_ff @(posedge clk or negedge rst_n) begin
		if (!rst_n) begin
		  arb_pointer[out_port] <= 2'b00;
		end else if (write_enable[out_port]) begin
		  // Find which input was granted and point to next one
		  if (grant[out_port][0]) arb_pointer[out_port] <= 2'd1;
		  else if (grant[out_port][1]) arb_pointer[out_port] <= 2'd2;
		  else if (grant[out_port][2]) arb_pointer[out_port] <= 2'd3;
		  else if (grant[out_port][3]) arb_pointer[out_port] <= 2'd0;
		end
	  end
	end
  endgenerate
  
  // ============================================
  // 5. FIFO MANAGEMENT 
  // ============================================
  
  generate
	for (genvar out_port = 0; out_port < NUM_PORTS; out_port++) begin : fifo_gen
	  // FIFO management
	  always_ff @(posedge clk or negedge rst_n) begin
		if (!rst_n) begin
		  fifo_wr_ptr[out_port] <= '0;
		  fifo_rd_ptr[out_port] <= '0;
		  fifo_count[out_port] <= '0;
		  for (int i = 0; i < FIFO_DEPTH; i++) begin
			fifo_data[out_port][i] <= '{valid: 1'b0, source: 4'b0, target: 4'b0, data: 8'b0};
		  end
		end else begin
		  // Handle write operation (from arbitration)
		  if (write_enable[out_port]) begin
			fifo_data[out_port][fifo_wr_ptr[out_port]] <= packet_to_write[out_port];
			fifo_wr_ptr[out_port] <= (fifo_wr_ptr[out_port] + 1) % FIFO_DEPTH;
		  end
		  
		  // Handle read operation (when outputting)
		  if (fifo_count[out_port] > 0) begin
			// Clear the data after reading
			fifo_data[out_port][fifo_rd_ptr[out_port]] <= 
			  '{valid: 1'b0, source: 4'b0, target: 4'b0, data: 8'b0};
			fifo_rd_ptr[out_port] <= (fifo_rd_ptr[out_port] + 1) % FIFO_DEPTH;
		  end
		  
		  // Update FIFO count
		  if (write_enable[out_port] && (fifo_count[out_port] > 0)) begin
			// Write and read in same cycle
			fifo_count[out_port] <= fifo_count[out_port];
		  end else if (write_enable[out_port]) begin
			// Write only
			fifo_count[out_port] <= fifo_count[out_port] + 1;
		  end else if (fifo_count[out_port] > 0) begin
			// Read only
			fifo_count[out_port] <= fifo_count[out_port] - 1;
		  end
		end
	  end
	end
  endgenerate
  
  // ============================================
  // 6. OUTPUT GENERATION
  // ============================================
  
  // Output from each FIFO
  assign valid_out_0 = fifo_data[0][fifo_rd_ptr[0]].valid;
  assign source_out_0 = fifo_data[0][fifo_rd_ptr[0]].source;
  assign target_out_0 = fifo_data[0][fifo_rd_ptr[0]].target;
  assign data_out_0 = fifo_data[0][fifo_rd_ptr[0]].data;
  
  assign valid_out_1 = fifo_data[1][fifo_rd_ptr[1]].valid;
  assign source_out_1 = fifo_data[1][fifo_rd_ptr[1]].source;
  assign target_out_1 = fifo_data[1][fifo_rd_ptr[1]].target;
  assign data_out_1 = fifo_data[1][fifo_rd_ptr[1]].data;
  
  assign valid_out_2 = fifo_data[2][fifo_rd_ptr[2]].valid;
  assign source_out_2 = fifo_data[2][fifo_rd_ptr[2]].source;
  assign target_out_2 = fifo_data[2][fifo_rd_ptr[2]].target;
  assign data_out_2 = fifo_data[2][fifo_rd_ptr[2]].data;
  
  assign valid_out_3 = fifo_data[3][fifo_rd_ptr[3]].valid;
  assign source_out_3 = fifo_data[3][fifo_rd_ptr[3]].source;
  assign target_out_3 = fifo_data[3][fifo_rd_ptr[3]].target;
  assign data_out_3 = fifo_data[3][fifo_rd_ptr[3]].data;
  
  // ============================================
  // 7. DEBUG AND MONITORING
  // ============================================
  // synthesis translate_off
  integer packet_counter [0:3];
  integer output_counter [0:3];
  integer drop_counter [0:3];
  
  initial begin
	for (int i = 0; i < NUM_PORTS; i++) begin
	  packet_counter[i] = 0;
	  output_counter[i] = 0;
	  drop_counter[i] = 0;
	end
  end
  
  always @(posedge clk) begin
	// Count incoming packets
	if (valid_in_0) packet_counter[0] <= packet_counter[0] + 1;
	if (valid_in_1) packet_counter[1] <= packet_counter[1] + 1;
	if (valid_in_2) packet_counter[2] <= packet_counter[2] + 1;
	if (valid_in_3) packet_counter[3] <= packet_counter[3] + 1;
	
	// Count outgoing packets
	if (valid_out_0) begin
	  output_counter[0] <= output_counter[0] + 1;
	  $display("[%t] OUTPUT Port 0: data=%02x, src=%4b, tgt=%4b, fifo_count=%0d", 
			   $time, data_out_0, source_out_0, target_out_0, fifo_count[0]);
	end
	if (valid_out_1) begin
	  output_counter[1] <= output_counter[1] + 1;
	  $display("[%t] OUTPUT Port 1: data=%02x, src=%4b, tgt=%4b, fifo_count=%0d", 
			   $time, data_out_1, source_out_1, target_out_1, fifo_count[1]);
	end
	if (valid_out_2) begin
	  output_counter[2] <= output_counter[2] + 1;
	  $display("[%t] OUTPUT Port 2: data=%02x, src=%4b, tgt=%4b, fifo_count=%0d", 
			   $time, data_out_2, source_out_2, target_out_2, fifo_count[2]);
	end
	if (valid_out_3) begin
	  output_counter[3] <= output_counter[3] + 1;
	  $display("[%t] OUTPUT Port 3: data=%02x, src=%4b, tgt=%4b, fifo_count=%0d", 
			   $time, data_out_3, source_out_3, target_out_3, fifo_count[3]);
	end
  end
  
  real efficiency;
  final begin
	$display("\n=== Switch Statistics ===");
	$display("Port | Received | Output | Dropped | Efficiency");
	$display("-----+----------+--------+---------+-----------");
	for (int i = 0; i < NUM_PORTS; i++) begin
	  efficiency = (packet_counter[i] > 0) ? 
				   (real'(output_counter[i]) / real'(packet_counter[i])) * 100 : 0;
	  $display(" %0d   | %8d | %6d | %7d | %6.1f%%", 
			   i, packet_counter[i], output_counter[i], drop_counter[i], efficiency);
	end
	$display("==========================");
  end
  // synthesis translate_on
  
endmodule
