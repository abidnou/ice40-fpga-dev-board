-- 8N1 UART receiver, oversampled at the system clock.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity uart_rx is
  generic (CLK_HZ : positive := 12_000_000; BAUD : positive := 115_200);
  port (clk : in std_logic; rx : in std_logic;
        data : out std_logic_vector(7 downto 0); valid : out std_logic);
end entity;
architecture rtl of uart_rx is
  constant DIV : positive := CLK_HZ / BAUD;
  type state_t is (IDLE, START, BITS, STOP);
  signal st : state_t := IDLE;
  signal cnt : natural range 0 to DIV - 1 := 0;
  signal idx : natural range 0 to 7 := 0;
  signal sh : std_logic_vector(7 downto 0) := (others => '0');
  signal rx_s : std_logic_vector(2 downto 0) := (others => '1');   -- 2-FF synchroniser + edge
begin
  process (clk) begin
    if rising_edge(clk) then
      rx_s <= rx_s(1 downto 0) & rx;
      valid <= '0';
      case st is
        when IDLE =>
          if rx_s(2) = '0' then st <= START; cnt <= DIV / 2; end if;
        when START =>                                  -- re-check in the middle of the start bit
          if cnt = 0 then
            if rx_s(2) = '0' then st <= BITS; cnt <= DIV - 1; idx <= 0; else st <= IDLE; end if;
          else cnt <= cnt - 1; end if;
        when BITS =>
          if cnt = 0 then
            sh <= rx_s(2) & sh(7 downto 1); cnt <= DIV - 1;
            if idx = 7 then st <= STOP; else idx <= idx + 1; end if;
          else cnt <= cnt - 1; end if;
        when STOP =>
          if cnt = 0 then
            if rx_s(2) = '1' then data <= sh; valid <= '1'; end if;
            st <= IDLE;
          else cnt <= cnt - 1; end if;
      end case;
    end if;
  end process;
end architecture;
