# Dead Hand Protocol - Verilog FSM Design
Dead Hand Protocol is a Verilog-based hardware design project for a logic-based autonomous defense system. The module implements a hierarchical state machine structure consisting of a Main FSM for global threat levels and an Engagement Sub-FSM for tactical missile deployment protocols.


## 🛡 System Architecture
The design follows a synchronous, active-high reset logic with a 1 Hz clock frequency (1 tick per second).

* 1. Main Finite State Machine (FSM)

The system transitions through various threat levels based on the threat_level input and internal timers:

PEACE (000): Initial standby state.

ALERT (001): Triggered when threat level rises for a specific duration.

MOBILIZATION (010): High alert state where combat preparation begins.

ENGAGEMENT (011): Activation of the tactical sub-FSM for counter-strike.

GLOBAL_WAR (101): Triggered by system faults or failure to override; a terminal state until reset.

DEADLOCK (110): Final firing state reached after the authorization timer expires.

* 2. Engagement Sub-FSM

When the Main FSM enters the ENGAGEMENT state, the tactical sub-process begins:

ARM: Initial arming phase (4 seconds).

TRACK: Target tracking phase (6 seconds).

AUTHORIZE: Final authorization window before transition to Deadlock.

ABORT: Triggered by diplomatic overrides, returning the system to Mobilization after a cooldown.


## ⚙️ Technical Features
* Time-Qualified Transitions: Implements internal counters to ensure states only change if an input (like threat_level) remains stable for a predefined number of seconds (e.g., 5s for Peace to Alert).

* Priority Handling: Features a global system_fault override that forces the system into GLOBAL_WAR unless it's already in a terminal state.

* Diplomatic Override: Includes logic to ignore overrides if they occur too late in the AUTHORIZE or DEADLOCK phases.

* Status Monitoring: Provides real-time outputs for armed status, tracking status, authorization, and current state codes.


## 📂 Module Ports
🚀 Simulation and Synthesis
This module is designed for digital logic synthesis and can be simulated using tools like ModelSim, Vivado, or Icarus Verilog.

1.Compile
2.Run Simulation
3.View Waveforms: Use GTKWave to analyze the state transitions and timer behaviors.