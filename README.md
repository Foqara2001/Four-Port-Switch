# Four-Port Switch
# Overall Architecture
The switch is implemented as a hierarchical RTL design. The top-level module (`switch_4port`) instantiates four identical port modules (`switch_port`), one per input/output port. Each port module handles packet reception, decoding, routing decisions, and transmission coordination. The design is fully parameterized using NUM_PORTS = 4, allowing easy scalability.
<img width="732" height="504" alt="image" src="https://github.com/user-attachments/assets/4432814a-058f-4859-b630-a4ec82f62359" />
# Packet Handling
Each packet contains a one-hot encoded source field, a one hot mask target field, and an 8-bit data payload. The RTL logic verifies legal packets by ensuring that the target is non-zero and that the source bit is not included in the target mask. Based on the target field, packets are classified implicitly as single-destination, multicast, or broadcast, and forwarded accordingly.
<img width="615" height="211" alt="image" src="https://github.com/user-attachments/assets/853598d3-8c6c-4b4e-9805-7d76d1ad21b9" />
# Block Diagram
<img width="919" height="628" alt="image" src="https://github.com/user-attachments/assets/e6bc190a-b7af-4e0d-9be9-04160d7ae7b1" />


# Finite State Machine (FSM)
Each port module is controlled by a synchronous FSM with clearly defined states: IDLE, RECEIVE, ROUTE, and TRANSMIT. In the IDLE state, the port waits for a valid packet. In RECEIVE, packet fields are latched. ROUTE determines the destination ports based on the target mask, and TRANSMIT forwards the packet to the appropriate output ports. State transitions occur on clock edges and are reset synchronously.
<img width="676" height="446" alt="image" src="https://github.com/user-attachments/assets/f1c1a3b2-d006-4fc0-a1eb-d4ec9eb11385" />


# test summry 
<img width="798" height="811" alt="image" src="https://github.com/user-attachments/assets/ffa40fe3-ce74-4560-9108-ea98c359f307" />




