////
module dispatcher_soft (/*AUTOARG*/
   // Outputs
   dispatch2cu_wf_dispatch, dispatch2cu_wg_wf_count,
   dispatch2cu_wf_size_dispatch, dispatch2cu_sgpr_base_dispatch,
   dispatch2cu_vgpr_base_dispatch, dispatch2cu_wf_tag_dispatch,
   dispatch2cu_lds_base_dispatch, dispatch2cu_start_pc_dispatch,
   ldssize_out, vregsize_out, sregsize_out,
   // Inputs
   cu2dispatch_wf_done, cu2dispatch_wf_tag_done, rst, clk
   ) ;

   parameter NUMOFCU = 1;

   output reg [(NUMOFCU-1):0] dispatch2cu_wf_dispatch;
   output reg [3:0]           dispatch2cu_wg_wf_count;
   output reg [5:0]           dispatch2cu_wf_size_dispatch;
   output reg [8:0]           dispatch2cu_sgpr_base_dispatch;
   output reg [9:0]           dispatch2cu_vgpr_base_dispatch;
   output reg [14:0]          dispatch2cu_wf_tag_dispatch;
   output reg [15:0]          dispatch2cu_lds_base_dispatch;
   output reg [31:0]          dispatch2cu_start_pc_dispatch;

   output [15:0]              ldssize_out;
   output [9:0]               vregsize_out;
   output [8:0]               sregsize_out;
   
   input [NUMOFCU-1:0]        cu2dispatch_wf_done;
   input [NUMOFCU*15 - 1:0]   cu2dispatch_wf_tag_done;
   
   input 		      rst,clk;
   
   
   reg [15:0]                 ldssize;
   reg [9:0]                  vregsize;
   reg [8:0]                  sregsize;
   reg [31:0]                 sregVal, vregVal;
   integer                    x, y, z;
   integer                    m, n;
   integer                    thrds, setVregs, setSregs;
   integer                    sregKey, vregKey;
   integer                    cuid;
   integer                    a;
   
   


   always @ (posedge clk) begin
      if (rst) begin
	     // check       <= 1'b0;
	     dispatch2cu_wf_dispatch <= 'b0;
      end
   end

   always @ (posedge clk) begin
      if (!rst) begin
	     if ($c_ScheduleWavefront()==1'b1) begin
	        #1;
            
	        thrds		= $c_getWfNumThrds();
	        setVregs	= $c_getSetVregs();
	        setSregs	= $c_getSetSregs();
	        cuid		= $c_getCuId();

	        // set vregs
	        for (x = 0; x < setVregs; x++) begin
	           vregKey = $c_getVregKey(x, 0);
	           for (y = 0; y < thrds; y++) begin
		          vregVal = $c_getVregValue(x, y);
		          // set the vregister
		          for(a = 0; a < 32; a++) begin
		             $c_setVregValue(cuid, y, vregKey, a, vregVal[a]);
		             //DUT[cuid].vgpr0.reg_file.bank[y].word[vregKey].bits[a].dff_0.state = vregVal[a];
		          end
	           end
	        end

	        // set sregs
	        for (z = 0; z < setSregs; z++) begin
	           sregKey = $c_getSregKey(z);
	           sregVal = $c_getSregValue(z);
	           // set the sregister
	           for(a = 0; a < 32; a++) begin
		          $c_setSregValue(cuid, sregKey, a, sregVal[a]);
		          //DUT[cuid].sgpr0.sgpr_reg_file.word[sregKey].bits[a].dff_0.state = sregVal[a];
	           end
	        end

	        dispatch2cu_vgpr_base_dispatch     <= $c_getVregBase();
	        dispatch2cu_sgpr_base_dispatch     <= $c_getSregBase();
	        dispatch2cu_lds_base_dispatch      <= $c_getLdsBase();
	        vregsize     <= $c_getVregSize();
	        sregsize     <= $c_getSregSize();
	        ldssize      <= $c_getLdsSize();
	        dispatch2cu_start_pc_dispatch      <= $c_getPC();
	        dispatch2cu_wf_size_dispatch       <= $c_getWfNumThrds() - 1;
	        dispatch2cu_wf_tag_dispatch        <= $c_getWfTag();
	        dispatch2cu_wg_wf_count            <= $c_getWfCnt();

	        for (m = 0; m < NUMOFCU; m++) begin
	           // $display("CUID: %d",$c_getCuId());
	           if(m==$c_getCuId()) dispatch2cu_wf_dispatch[m]  <= 1'b1;
	           else dispatch2cu_wf_dispatch[m] <= 1'b0;
	           // $display("m: %d dispatch2cu_wf_dispatch: %d",m,dispatch2cu_wf_dispatch[m]);
	        end
	     end
	     else begin
	        for ( m = 0; m < NUMOFCU; m++) begin
	           dispatch2cu_vgpr_base_dispatch     <= 10'bx;
	           dispatch2cu_sgpr_base_dispatch     <= 9'bx;
	           dispatch2cu_lds_base_dispatch      <= 16'bx;
	           vregsize     <= 10'bx;
	           sregsize     <= 9'bx;
	           ldssize      <= 16'bx;
	           dispatch2cu_start_pc_dispatch      <= 32'bx;
	           dispatch2cu_wf_size_dispatch       <= 6'bx;
	           dispatch2cu_wf_tag_dispatch        <= 11'bx;
	           dispatch2cu_wf_dispatch[m]         <= 1'b0;
	        end
	     end

      end
   end

   always @ (posedge clk) begin
      for(n=0; n<NUMOFCU; n++) begin
	     if (cu2dispatch_wf_done[n]) begin
	        $c_DescheduleWavefront(n, cu2dispatch_wf_tag_done[((n * 15) + 14)-:15]); 	// cuid
         end
      end
   end

   assign ldssize_out = ldssize;
   assign vregsize_out = vregsize;
   assign sregsize_out = sregsize;
   
   
endmodule // dispatcher_wrapper
