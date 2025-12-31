`timescale 1ns/1ps
interface port_if;
logic        valid_in;
logic [3:0]  source_in;
logic [3:0]  target_in;
logic [7:0]  data_in;
logic        valid_out;
logic [3:0]  source_out;
logic [3:0]  target_out;
logic [7:0]  data_out;

endinterface
