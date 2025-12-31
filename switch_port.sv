`timescale 1ns/1ps

module switch_port (
  input  logic        clk,
  input  logic        rst_n,
  input  logic        valid_in,
  input  logic [3:0]  source_in,
  input  logic [3:0]  target_in,
  input  logic [7:0]  data_in,
  output logic        valid_out,
  output logic [3:0]  source_out,
  output logic [3:0]  target_out,
  output logic [7:0]  data_out,
  
  // Feedback from crossbar
  input  logic        granted
);

  // ============================================
  // PARAMETERS AND INTERNAL SIGNALS
  // ============================================
  localparam NUM_PORTS = 4;
  localparam BUFFER_DEPTH = 4;
  localparam PTR_WIDTH = 2;  
  
  // FSM State Definitions
  typedef enum logic [2:0] {
	IDLE      = 3'b000,
	RECEIVE   = 3'b001,
	VALIDATE  = 3'b010,
	ROUTE     = 3'b011,
	TRANSMIT  = 3'b100,
	COMPLETE  = 3'b101
  } fsm_state_t;
  
  // FSM registers
  fsm_state_t current_state, next_state;
  
  // Packet structure
  typedef struct packed {
	logic [3:0] source;
	logic [3:0] target;
	logic [7:0] data;
	logic       valid;
  } packet_t;
  
  // Current processing packet
  packet_t current_packet;
  
  // Input FIFO buffer
  packet_t input_fifo [0:BUFFER_DEPTH-1];
  logic [PTR_WIDTH-1:0] fifo_wr_ptr;
  logic [PTR_WIDTH-1:0] fifo_rd_ptr;
  logic [PTR_WIDTH:0] fifo_count;
  logic fifo_full;
  logic fifo_empty;
  
  // Next pointers with wrap-around
  logic [PTR_WIDTH-1:0] next_wr_ptr;
  logic [PTR_WIDTH-1:0] next_rd_ptr;
  
  // Track when to advance FIFO
  logic advance_fifo;
  
  // Helper function to count set bits
  function automatic integer count_ones(input logic [3:0] vec);
	integer count;
	integer i;
	begin
	  count = 0;
	  for (i = 0; i < 4; i = i + 1) begin
		if (vec[i]) count = count + 1;
	  end
	  count_ones = count;
	end
  endfunction
  
  // ============================================
  // CLOCK/RESET SYNCHRONIZATION
  // ============================================
  logic rst_sync_n;
  always_ff @(posedge clk or negedge rst_n) begin
	if (!rst_n) begin
	  rst_sync_n <= 1'b0;
	end else begin
	  rst_sync_n <= 1'b1;
	end
  end
  
  // ============================================
  // FIFO POINTER CALCULATIONS
  // ============================================
  
  // Next pointers with wrap-around
  assign next_wr_ptr = (fifo_wr_ptr + 1) % BUFFER_DEPTH;
  assign next_rd_ptr = (fifo_rd_ptr + 1) % BUFFER_DEPTH;
  assign fifo_full = (fifo_count == BUFFER_DEPTH);
  assign fifo_empty = (fifo_count == 0);
  
  // ============================================
  // INPUT FIFO MANAGEMENT - SINGLE ALWAYS_FF
  // ============================================
  
  // Combined FIFO and advance_fifo management
  always_ff @(posedge clk or negedge rst_sync_n) begin
	if (!rst_sync_n) begin
	  fifo_wr_ptr <= '0;
	  fifo_rd_ptr <= '0;
	  fifo_count <= '0;
	  advance_fifo <= 1'b0;
	  for (int i = 0; i < BUFFER_DEPTH; i++) begin
		input_fifo[i] <= '{source: 4'b0, target: 4'b0, data: 8'b0, valid: 1'b0};
	  end
	end else begin
	  // Default: don't advance FIFO
	  advance_fifo <= 1'b0;
	  
	  // Write to FIFO when valid input arrives and FIFO not full
	  if (valid_in && !fifo_full) begin
		input_fifo[fifo_wr_ptr] <= '{
		  source: source_in,
		  target: target_in,
		  data: data_in,
		  valid: 1'b1
		};
		fifo_wr_ptr <= next_wr_ptr;
		fifo_count <= fifo_count + 1;
	  end
	  
	  // Advance FIFO when leaving TRANSMIT state with grant
	  // OR when discarding invalid packet in VALIDATE state
	  if ((current_state == TRANSMIT && granted) ||
		  (current_state == VALIDATE && !current_packet.valid)) begin
		if (fifo_count > 0) begin
		  fifo_rd_ptr <= next_rd_ptr;
		  fifo_count <= fifo_count - 1;
		end
	  end
	end
  end
  
  // ============================================
  // CURRENT PACKET AND FSM MANAGEMENT
  // ============================================
  
  always_ff @(posedge clk or negedge rst_sync_n) begin
	if (!rst_sync_n) begin
	  current_state <= IDLE;
	  current_packet <= '{source: 4'b0, target: 4'b0, data: 8'b0, valid: 1'b0};
	end else begin
	  current_state <= next_state;
	  
	  // Load new packet when entering RECEIVE state
	  if (next_state == RECEIVE) begin
		if (fifo_count > 0) begin
		  // Read packet from current rd_ptr
		  current_packet <= '{
			source: input_fifo[fifo_rd_ptr].source,
			target: input_fifo[fifo_rd_ptr].target,
			data: input_fifo[fifo_rd_ptr].data,
			valid: is_packet_valid(input_fifo[fifo_rd_ptr].source, 
								  input_fifo[fifo_rd_ptr].target)
		  };
		end else begin
		  // Clear packet if FIFO is empty
		  current_packet <= '{source: 4'b0, target: 4'b0, data: 8'b0, valid: 1'b0};
		end
	  end
	  
	  // Clear packet when going to IDLE or when invalid packet is discarded
	  if (next_state == IDLE || 
		  (current_state == VALIDATE && !current_packet.valid)) begin
		current_packet.valid <= 1'b0;
	  end
	end
  end
  
  // ============================================
  // FSM STATE TRANSITION LOGIC - SIMPLIFIED
  // ============================================
  
  // Next state logic (combinational)
  always_comb begin
	next_state = current_state;
	
	case (current_state)
	  IDLE: begin
		if (!fifo_empty) begin
		  next_state = RECEIVE;
		end
	  end
	  
	  RECEIVE: begin
		next_state = VALIDATE;
	  end
	  
	  VALIDATE: begin
		if (current_packet.valid) begin
		  next_state = ROUTE;
		end else begin
		  next_state = IDLE;  // Invalid packet, discard and go to IDLE
		end
	  end
	  
	  ROUTE: begin
		next_state = TRANSMIT;  // Always go to TRANSMIT after ROUTE
	  end
	  
	  TRANSMIT: begin
		// Stay in TRANSMIT until packet is granted by crossbar
		if (granted) begin
		  next_state = IDLE;
		end
	  end
	  
	  default: next_state = IDLE;
	endcase
  end
  
  // ============================================
  // PACKET VALIDATION FUNCTION
  // ============================================
  
  function automatic logic is_packet_valid(
	input logic [3:0] src,
	input logic [3:0] tgt
  );
	integer num_targets;
	integer num_sources;
	logic valid;
  begin
	valid = 1'b0;
	
	// Check for non-zero target
	if (tgt == 4'b0) begin
	  return 1'b0;
	end
	
	// Count number of destination ports
	num_targets = count_ones(tgt);
	num_sources = count_ones(src);
	
	// Source must be a single port
	if (num_sources != 1) begin
	  return 1'b0;
	end
	
	// Check packet type constraints
	case (num_targets)
	  1: begin  // Single-destination
		// Source must not equal target
		if (src != tgt) begin
		  valid = 1'b1;
		end
	  end
	  
	  2, 3: begin  // Multicast (2 or 3 destinations)
		// Source must not be in target set
		if ((src & tgt) == 4'b0) begin
		  valid = 1'b1;
		end
	  end
	  
	  4: begin  // Broadcast
		// Source can be any single port, target must be ALL 1's
		if (tgt == 4'b1111) begin
		  valid = 1'b1;
		end
	  end
	  
	  default: valid = 1'b0;
	endcase
	
	return valid;
  end
  endfunction
  
  // ============================================
  // OUTPUT GENERATION
  // ============================================
  
  // Continuous assignment for outputs during TRANSMIT state
  assign valid_out = (current_state == TRANSMIT && current_packet.valid) ? 1'b1 : 1'b0;
  assign source_out = current_packet.source;
  assign target_out = current_packet.target;
  assign data_out = current_packet.data;
  
  // ============================================
  // DEBUG AND MONITORING
  // ============================================
  // synthesis translate_off
  function string get_state_name(fsm_state_t state);
	case (state)
	  IDLE:     return "IDLE";
	  RECEIVE:  return "RECEIVE";
	  VALIDATE: return "VALIDATE";
	  ROUTE:    return "ROUTE";
	  TRANSMIT: return "TRANSMIT";
	  default:  return "UNKNOWN";
	endcase
  endfunction
  
  // State change monitor
  fsm_state_t prev_state;
  
  always_ff @(posedge clk) begin
	prev_state <= current_state;
	
	if (prev_state != current_state) begin
	  $display("[%t] Switch Port: State change %s -> %s, fifo_count=%0d, rd_ptr=%0d", 
			   $time, get_state_name(prev_state), get_state_name(current_state),
			   fifo_count, fifo_rd_ptr);
	end
	
	// Log packet validation
	if (current_state == VALIDATE) begin
	  $display("[%t] Packet validation: %s (Src=%4b, Tgt=%4b, Data=%02x)", 
			   $time, current_packet.valid ? "VALID" : "INVALID", 
			   current_packet.source, current_packet.target, current_packet.data);
	end
	
	// Log input FIFO activity
	if (valid_in) begin
	  $display("[%t] Input FIFO: Received packet %02x, wr_ptr=%0d, count=%0d", 
			   $time, data_in, fifo_wr_ptr, fifo_count + (valid_in && !fifo_full ? 1 : 0));
	end
	
	// Log when FIFO is advanced
	if ((current_state == TRANSMIT && granted && fifo_count > 0) ||
		(current_state == VALIDATE && !current_packet.valid && fifo_count > 0)) begin
	  $display("[%t] FIFO Advance: Advancing rd_ptr from %0d to %0d, new count=%0d", 
			   $time, fifo_rd_ptr, next_rd_ptr, fifo_count - 1);
	end
	
	// Log when packet is granted
	if (granted && current_state == TRANSMIT) begin
	  $display("[%t] Switch Port: Packet granted (data=%02x)", $time, data_out);
	end
  end
  // synthesis translate_on
  
endmodule

