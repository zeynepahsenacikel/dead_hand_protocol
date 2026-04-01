`timescale 1s/1ms
// ============================================================
// dead_hand.v  (STUDENT STARTER CODE)
// BBM233 Logic Design Laboratory
// Final Project: World War III – Dead Hand Protocol
//
// IMPORTANT:
// - Do NOT change module name or port list.
// - clk is 1 Hz (1 tick per second).
// - reset is synchronous, active-high.
// - Implement Main FSM + Engagement Sub-FSM.
// ============================================================

module dead_hand(
    input  wire       clk,
    input  wire       reset,
    input  wire [1:0] threat_level,
    input  wire       diplomatic_override,
    input  wire       comms_lost,
    input  wire       system_fault,

    output reg        armed_out,
    output reg        tracking_out,
    output reg        authorization_out,
    output reg        override_ignored,
    output reg [2:0]  main_state_out,
    output reg [1:0]  sub_state_out,
    output reg [31:0] timer_out
);
// Your code starts from here.

//Main-FSM
parameter PEACE = 3'b000;
parameter ALERT = 3'b001;
parameter MOBILIZATION = 3'b010;
parameter ENGAGEMENT = 3'b011;
parameter GLOBAL_WAR = 3'b101;
parameter DEADLOCK = 3'b110;

//Sub-FSM
parameter ARM = 2'b00;
parameter TRACK = 2'b01;
parameter AUTHORIZE = 2'b10;
parameter ABORT = 2'b11;

//internal registers
reg [2:0] current_state;
reg [2:0] next_state;
reg [1:0] sub_state;
reg [1:0] next_sub_state;

//timers
reg [31:0] state_timer;
reg [31:0] sub_timer;
reg [31:0] authorize_timer;

reg [31:0] peace_to_alert;
reg [31:0] alert_to_mobilization;
reg [31:0] mobilization_to_alert;
reg [31:0] alert_to_peace;

//priority
always @(posedge clk) begin
    if (reset) begin
        current_state <= PEACE;
        sub_state <= ABORT;

        state_timer <= 0;
        sub_timer <= 0;
        authorize_timer <= 0;

        override_ignored <= 0;

        peace_to_alert <= 0;
        alert_to_mobilization <= 0;
        mobilization_to_alert <= 0;
        alert_to_peace <= 0;
    end 

    else if (system_fault && current_state!= GLOBAL_WAR && current_state!= DEADLOCK) begin
        current_state <= GLOBAL_WAR;
        sub_state <= ABORT;

        state_timer <= 0;
        sub_timer <= 0;
        authorize_timer <= 0;

        peace_to_alert <= 0;
        alert_to_mobilization <= 0;
        mobilization_to_alert <= 0;
        alert_to_peace <= 0;
    end

    else begin

        if (current_state != next_state) begin
            state_timer <= 0;
        end

        else begin
            state_timer <= state_timer + 1;
        end

        current_state <= next_state;

        //Sub-FSM Controls
        if (current_state != ENGAGEMENT && next_state == ENGAGEMENT) begin
            sub_state <= ARM;
            sub_timer <= 0;
        end

        else if (current_state == ENGAGEMENT) begin
            if (sub_state != next_sub_state) begin
                sub_timer <= 0;
                if (next_sub_state == AUTHORIZE) begin
                    authorize_timer <= 0;
                end
            end

            else begin
                sub_timer <= sub_timer + 1;
                if (sub_state == AUTHORIZE) begin
                    authorize_timer <= authorize_timer + 1;
                end
                else begin
                    authorize_timer <= 0;
                end
            end

            sub_state <= next_sub_state;
        end

        else begin
            sub_state <= ABORT;

            sub_timer <= 0;
            authorize_timer <= 0;
        end

        //override ignored
        if (current_state == DEADLOCK && diplomatic_override) begin
            override_ignored <= 1;
        end

        else if (current_state == GLOBAL_WAR && diplomatic_override) begin
            override_ignored <= 1;
        end

        else if (current_state == ENGAGEMENT && sub_state == AUTHORIZE && authorize_timer >= 3 && diplomatic_override) begin
            override_ignored <= 1;
        end

        //time-qualified transitions
        //peace->alert   (threat_level>=01 for 5 sec)
        if (current_state == PEACE) begin
            if (threat_level >= 2'b01) begin
                peace_to_alert <= peace_to_alert + 1;
            end
            else begin
                peace_to_alert <= 0;
            end
        end

        //alert->mobilization   (threat_level>=10 for 10 sec)
        if (current_state == ALERT) begin
            if (threat_level >= 2'b10) begin
                alert_to_mobilization <= alert_to_mobilization + 1;
            end
            else begin
                alert_to_mobilization <= 0;
            end
        end

        //mobilization->alert   (threat_level<=01 for 4 sec)
        if (current_state == MOBILIZATION) begin
            if (threat_level <= 2'b01 && threat_level!=2'b11 && !comms_lost) begin
                mobilization_to_alert <= mobilization_to_alert + 1;
            end
            else begin
                mobilization_to_alert <= 0;
            end
        end

        //alert->peace   (threat_level=00 for 4 sec)
        if (current_state == ALERT) begin
            if (threat_level == 2'b00) begin
                alert_to_peace <= alert_to_peace + 1;
            end
            else begin
                alert_to_peace <= 0;
            end
        end
    end
end

//Main-FSM & Sub-FSM
always @(*) begin
    next_state = current_state;
    next_sub_state = sub_state;

    //PEACE:000
    if (current_state == PEACE) begin
        if (threat_level >= 2'b01 && peace_to_alert >= 4) begin
            next_state = ALERT;
        end
    end

    //ALERT:001
    else if (current_state == ALERT) begin
        if (threat_level == 2'b00 && alert_to_peace >= 3) begin
            next_state = PEACE;
        end

        if (threat_level >= 2'b10 && alert_to_mobilization >= 9) begin
            next_state = MOBILIZATION;
        end
    end

    //MOBILIZATION:010
    else if (current_state == MOBILIZATION) begin
        if (threat_level <= 2'b01 && mobilization_to_alert >= 3) begin
            next_state = ALERT;
        end

        if (threat_level == 2'b11 || comms_lost) begin
            next_state = ENGAGEMENT;
        end
    end

    //ENGAGEMENT:011
    else if (current_state == ENGAGEMENT) begin

        //ARM:00
        //after 4 seconds in ARM, if no diplomatic override occurs -> next state: track
        //if diplomatic_override=1 while main fsm is not in 'deadlock' or 'global war' -> next state: abort
        if (sub_state == ARM) begin
            if (!diplomatic_override && sub_timer >= 4) begin
                next_sub_state = TRACK;
            end

            if (diplomatic_override) begin
                next_sub_state = ABORT;
            end
        end

        //TRACK:01
        //after 6 seconds in TRACK, if no diplomatic override occurs -> next state: authorize
        //if diplomatic_override=1 while main fsm is not in 'deadlock' or 'global war' -> next state: abort
        if (sub_state == TRACK) begin
            if (!diplomatic_override && sub_timer >= 6) begin
                next_sub_state = AUTHORIZE;
            end

            if (diplomatic_override) begin
                next_sub_state = ABORT;
            end
        end

        //AUTHORIZE:10
        //if Sub-FSM stays in AUTHORIZE for 3 seconds, Main FSM transitions to DEADLOCK.
        //if diplomatic_override=1 while main fsm is not in 'deadlock' or 'global war' -> next state: abort
        if (sub_state == AUTHORIZE) begin
            if (authorize_timer >= 2) begin
                next_state = DEADLOCK;
                next_sub_state = ABORT;
            end

            else if (diplomatic_override) begin
                next_sub_state = ABORT;
            end
        end

        //ABORT:11
        //if Sub-FSM stays in ABORT for 5 seconds, Main FSM transitions back to MOBILIZATION.
        if (sub_state == ABORT) begin
            if (sub_timer == 5) begin
                next_state = MOBILIZATION;
            end
        end
    end

    //GLOBAL_WAR:101
    //final position until reset=1
    else if (current_state == GLOBAL_WAR) begin
        next_state = GLOBAL_WAR;
    end

    //DEADLOCK:110
    //final position until reset=1
    else if (current_state == DEADLOCK) begin
        next_state = DEADLOCK;
    end

    else begin
        next_state = PEACE;
        next_sub_state = ABORT;
    end
end

//outputs
always @(*) begin
    armed_out = (current_state == ENGAGEMENT && sub_state== ARM);
    tracking_out = (current_state == ENGAGEMENT && sub_state == TRACK);
    authorization_out = (current_state == ENGAGEMENT && sub_state == AUTHORIZE);
    
    main_state_out = current_state;
    sub_state_out = sub_state;

    if (current_state == ENGAGEMENT) begin
        timer_out = sub_timer;
    end
    else begin
        timer_out = state_timer;
    end
end


endmodule