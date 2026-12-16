library ieee;
use ieee.std_logic_1164.all;

-- A one-bit full adder whose outputs are stored in flip-flops.
entity adder_reg is
  port (clk  : in  std_logic;
        rst  : in  std_logic;
        a    : in  std_logic;
        b    : in  std_logic;
        cin  : in  std_logic;
        sum  : out std_logic;
        cout : out std_logic);
end adder_reg;

architecture rtl of adder_reg is
  signal p     : std_logic;  -- propagate: a xor b
  signal s_nxt : std_logic;  -- next value of sum
  signal c_nxt : std_logic;  -- next value of cout
begin
  -- Combinational part: three concurrent signal assignments.
  p     <= a xor b;
  s_nxt <= p xor cin;
  c_nxt <= (a and b) or (p and cin);

  -- Sequential part: two flip-flops with an asynchronous reset.
  regs : process (clk, rst)
  begin
    if rst = '1' then
      sum  <= '0';
      cout <= '0';
    elsif rising_edge(clk) then
      sum  <= s_nxt;
      cout <= c_nxt;
    end if;
  end process;
end rtl;
