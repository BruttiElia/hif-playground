`timescale 1ns / 1ps

// Fault campaign on the instrumented alu4.
//
// The DUT is the generated, instrumented design. The golden result is
// computed here, by a model written independently of the design.
//
//   1. Golden run:  muffinMutPort = 0, every input vector must match the model.
//   2. Campaign:    for each fault id 1..NUM_FAULTS, apply the input vectors
//                   and count how many produce a wrong output.
//   3. Summary:     a fault is "detected" if at least one vector exposes it.
//   4. Demo:        switch between faults with the inputs held still.

module tb;

    // Number of faults: the "faults" array length in work/faults.json.
    parameter NUM_FAULTS = 42;

    // How many input vectors to apply, counting from vector 0. The vector is
    // {op, a, b}, so op is the top 3 bits: the first 256 vectors are all ADD,
    // the next 256 all SUB, and so on. 2048 is every possible input.
    parameter NUM_VECTORS = 2048;

    reg  [3:0]  a;
    reg  [3:0]  b;
    reg  [2:0]  op;
    reg  [31:0] muffinMutPort;
    wire [3:0]  result;
    wire        zero;
    wire        carry;

    alu4 dut (
        .a(a), .b(b), .op(op),
        .result(result), .zero(zero), .carry(carry),
        .muffinMutPort(muffinMutPort)
    );

    // Reference model: returns {zero, carry, result[3:0]}.
    function [5:0] model;
        input [3:0] ma;
        input [3:0] mb;
        input [2:0] mop;
        reg   [4:0] full;
        begin
            case (mop)
                3'b000:  full = {1'b0, ma} + {1'b0, mb};
                3'b001:  full = {1'b0, ma} - {1'b0, mb};
                3'b010:  full = {1'b0, ma & mb};
                3'b011:  full = {1'b0, ma | mb};
                3'b100:  full = {1'b0, ma ^ mb};
                3'b101:  full = {1'b0, ma[2:0], 1'b0};
                3'b110:  full = {2'b00, ma[3:1]};
                default: full = {1'b0, mb};
            endcase
            model = {(full[3:0] == 4'b0000), full[4], full[3:0]};
        end
    endfunction

    // Apply input vector number v (0..2047) and wait for the logic to settle.
    task apply;
        input integer v;
        begin
            {op, a, b} = v[10:0];
            #1;
        end
    endtask

    integer f;           // fault id
    integer v;           // vector number
    integer bad;         // vectors that expose the current fault
    integer detected;    // faults exposed by at least one vector
    integer golden_bad;  // mismatches in the golden run
    reg [5:0] got;

    initial begin
        // ---- 1. Golden run -------------------------------------------------
        muffinMutPort = 0;
        golden_bad = 0;
        for (v = 0; v < NUM_VECTORS; v = v + 1) begin
            apply(v);
            got = {zero, carry, result};
            if (got !== model(a, b, op)) golden_bad = golden_bad + 1;
        end
        $display("=== Golden run: muffinMutPort = 0 ===");
        $display("  %0d vectors, %0d mismatches against the model", NUM_VECTORS, golden_bad);
        $display("");

        // ---- 2. Fault campaign --------------------------------------------
        $display("=== Fault campaign: %0d faults x %0d vectors ===", NUM_FAULTS, NUM_VECTORS);
        detected = 0;
        for (f = 1; f <= NUM_FAULTS; f = f + 1) begin
            muffinMutPort = f;
            bad = 0;
            for (v = 0; v < NUM_VECTORS; v = v + 1) begin
                apply(v);
                got = {zero, carry, result};
                if (got !== model(a, b, op)) bad = bad + 1;
            end
            if (bad > 0) begin
                detected = detected + 1;
                $display("  fault %2d  exposed by %4d of %0d vectors", f, bad, NUM_VECTORS);
            end else begin
                $display("  fault %2d  NOT DETECTED by any vector", f);
            end
        end
        muffinMutPort = 0;
        $display("");

        // ---- 3. Summary ----------------------------------------------------
        $display("=== Summary ===");
        $display("  detected %0d of %0d faults  (%0d%% fault coverage)",
                 detected, NUM_FAULTS, (detected * 100) / NUM_FAULTS);
        $display("");

        // ---- 4. Switching faults with the inputs held still ----------------
        // a=7, b=1, op=ADD: golden result=8, carry=0, zero=0.
        $display("=== Inputs held still: a=7 b=1 op=ADD ===");
        apply({3'b000, 4'd7, 4'd1});
        muffinMutPort = 0;  #1;
        $display("  mut= 0  result=%0d carry=%b zero=%b   golden",                result, carry, zero);
        muffinMutPort = 40; #1;
        $display("  mut=40  result=%0d carry=%b zero=%b   zero stuck-at-1",       result, carry, zero);
        muffinMutPort = 0;  #1;
        $display("  mut= 0  result=%0d carry=%b zero=%b   cleared",               result, carry, zero);
        muffinMutPort = 42; #1;
        $display("  mut=42  result=%0d carry=%b zero=%b   carry stuck-at-1",      result, carry, zero);
        muffinMutPort = 0;  #1;
        $display("  mut= 0  result=%0d carry=%b zero=%b   cleared",               result, carry, zero);
        muffinMutPort = 32; #1;
        $display("  mut=32  result=%0d carry=%b zero=%b   result[0] stuck-at-1",  result, carry, zero);
        muffinMutPort = 31; #1;
        $display("  mut=31  result=%0d carry=%b zero=%b   result[0] stuck-at-0 (already 0: not visible)", result, carry, zero);
        muffinMutPort = 0;  #1;
        $display("");

        if (golden_bad == 0)
            $display("RESULT: PASS - golden run matches the model");
        else
            $display("RESULT: FAIL - golden run differs from the model");
        $finish;
    end

endmodule
