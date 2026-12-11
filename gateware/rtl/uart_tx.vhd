-- 8N1 UART transmitter.
library ieee; use ieee.std_logic_1164.all;
entity uart_tx is
  generic (CLK_HZ : positive := 12_000_000; BAUD : positive := 115_200);
  port (clk : in std_logic; data : in std_logic_vector(7 downto 0); start : in std_logic;
        busy : out std_logic; tx : out std_logic);
end entity;
architecture rtl of uart_tx is
  constant DIV : positive := CLK_HZ / BAUD;
  signal cnt : natural range 0 to DIV - 1 := 0;
  signal sh : std_logic_vector(9 downto 0) := (others => '1');
  signal nbits : natural range 0 to 10 := 0;
begin
  busy <= '1' when nbits /= 0 else '0';
  tx <= sh(0);
  process (clk) begin
    if rising_edge(clk) then
      if nbits = 0 then
        if start = '1' then sh <= '1' & data & '0'; nbits <= 10; cnt <= DIV - 1; end if;
      elsif cnt = 0 then
        sh <= '1' & sh(9 downto 1); nbits <= nbits - 1; cnt <= DIV - 1;
      else cnt <= cnt - 1; end if;
    end if;
  end process;
end architecture;
