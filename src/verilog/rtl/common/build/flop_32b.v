module flop_32b (out, in, wr_en, clk);

  output [31:0] out;
  input [31:0] in;
  input wr_en;
  input clk;

  // MEOW-GPU: this was `flop_en bits[31:0] (...)`, an instance array.
  // Kept as a generate loop instead: three levels of nested instance
  // arrays with bit-sliced ports (page[63:0] -> word[1023:0] -> bits[31:0])
  // crash Verilator 5.054 in ScopeVisitor::cleanupVarRefs with
  // "Can't locate varref scope" (or segfault). Generate loops are
  // semantically identical here and avoid the bug.
  genvar gi;
  generate
    for (gi = 0; gi < 32; gi = gi + 1) begin : g_bits
      flop_en bits (.q(out[gi]), .d(in[gi]), .en(wr_en), .clk(clk));
    end
  endgenerate

endmodule
