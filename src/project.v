`default_nettype none


module tt_um_CRONOMETRO_DIGITAL #(
    parameter integer CLOCK_HZ = 10000000,
    parameter integer SCAN_DIVIDER = 2500,
    parameter integer DEBOUNCE_CYCLES = 100000
)(
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);


    wire start_pulse;
    wire reset_pulse;

    DEBOUNCE #(
        .DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)
    ) DB_START (
        .clk(clk),
        .rst_n(rst_n),
        .button(ui_in[0]),
        .press_pulse(start_pulse)
    );

    DEBOUNCE #(
        .DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)
    ) DB_RESET (
        .clk(clk),
        .rst_n(rst_n),
        .button(ui_in[1]),
        .press_pulse(reset_pulse)
    );


    reg running;

    reg [23:0] second_counter;

    reg [3:0] seconds_units;
    reg [3:0] seconds_tens;

    reg [3:0] minutes_units;
    reg [3:0] minutes_tens;


    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            running <= 1'b0;
            second_counter <= 24'd0;

            seconds_units <= 4'd0;
            seconds_tens <= 4'd0;

            minutes_units <= 4'd0;
            minutes_tens <= 4'd0;

        end else begin

            // Reiniciar el cronometro
            if (reset_pulse) begin

                running <= 1'b0;
                second_counter <= 24'd0;

                seconds_units <= 4'd0;
                seconds_tens <= 4'd0;

                minutes_units <= 4'd0;
                minutes_tens <= 4'd0;

            end else begin

                // Inicio / pausa
                if (start_pulse) begin
                    running <= ~running;
                end

                // Conteo de tiempo
                if (running) begin

                    if (second_counter == CLOCK_HZ - 1) begin

                        second_counter <= 24'd0;

                        // Incrementar segundos
                        if (seconds_units == 4'd9) begin

                            seconds_units <= 4'd0;

                            if (seconds_tens == 4'd5) begin

                                seconds_tens <= 4'd0;

                                // Incrementar minutos
                                if (minutes_units == 4'd9) begin

                                    minutes_units <= 4'd0;

                                    if (minutes_tens == 4'd9) begin
                                        minutes_tens <= 4'd0;
                                    end else begin
                                        minutes_tens <= minutes_tens + 1'b1;
                                    end

                                end else begin
                                    minutes_units <= minutes_units + 1'b1;
                                end

                            end else begin
                                seconds_tens <= seconds_tens + 1'b1;
                            end

                        end else begin
                            seconds_units <= seconds_units + 1'b1;
                        end

                    end else begin
                        second_counter <= second_counter + 1'b1;
                    end

                end

            end

        end

    end


    reg [11:0] scan_counter;
    reg [1:0] scan_digit;

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            scan_counter <= 12'd0;
            scan_digit <= 2'd0;

        end else begin

            if (scan_counter == SCAN_DIVIDER - 1) begin

                scan_counter <= 12'd0;
                scan_digit <= scan_digit + 1'b1;

            end else begin

                scan_counter <= scan_counter + 1'b1;

            end

        end

    end


    reg [3:0] digit_value;
    reg [3:0] digit_enable;

    always @(*) begin

        digit_value = 4'd0;
        digit_enable = 4'b0000;

        case (scan_digit)

            2'd0: begin
                digit_value = seconds_units;
                digit_enable = 4'b0001;
            end

            2'd1: begin
                digit_value = seconds_tens;
                digit_enable = 4'b0010;
            end

            2'd2: begin
                digit_value = minutes_units;
                digit_enable = 4'b0100;
            end

            2'd3: begin
                digit_value = minutes_tens;
                digit_enable = 4'b1000;
            end

        endcase

    end


    wire [6:0] segments;

    DECODIFICADOR_7SEG U_DISPLAY (
        .NUMERO(digit_value),
        .SEG(segments)
    );



    assign uo_out = {1'b0, segments};

    assign uio_out = {4'b0000, digit_enable};

    // uio[3:0] funcionan como salidas
    assign uio_oe = 8'b00001111;


    // Señales no utilizadas
    wire _unused = &{ena, ui_in[7:2], uio_in, 1'b0};

endmodule



module DEBOUNCE #(
    parameter integer DEBOUNCE_CYCLES = 100000
)(
    input  wire clk,
    input  wire rst_n,
    input  wire button,
    output reg  press_pulse
);

    reg button_meta;
    reg button_sync;
    reg button_stable;

    reg [16:0] debounce_counter;

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            button_meta <= 1'b0;
            button_sync <= 1'b0;
            button_stable <= 1'b0;

            debounce_counter <= 17'd0;
            press_pulse <= 1'b0;

        end else begin

      
            button_meta <= button;
            button_sync <= button_meta;

            press_pulse <= 1'b0;

    
            if (button_sync == button_stable) begin

                debounce_counter <= 17'd0;

            end else if (debounce_counter == DEBOUNCE_CYCLES - 1) begin

                button_stable <= button_sync;
                debounce_counter <= 17'd0;

      
                if (button_sync) begin
                    press_pulse <= 1'b1;
                end

            end else begin

                debounce_counter <= debounce_counter + 1'b1;

            end

        end

    end

endmodule



module DECODIFICADOR_7SEG (
    input  wire [3:0] NUMERO,
    output reg  [6:0] SEG
);


    always @(*) begin

        case (NUMERO)

            4'd0: SEG = 7'b1111110;
            4'd1: SEG = 7'b0110000;
            4'd2: SEG = 7'b1101101;
            4'd3: SEG = 7'b1111001;
            4'd4: SEG = 7'b0110011;
            4'd5: SEG = 7'b1011011;
            4'd6: SEG = 7'b1011111;
            4'd7: SEG = 7'b1110000;
            4'd8: SEG = 7'b1111111;
            4'd9: SEG = 7'b1111011;

            default: SEG = 7'b0000000;

        endcase

    end

endmodule

`default_nettype wire
