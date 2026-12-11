-- Self-checking testbench: sends "aZ!" to the receiver -> transmitter loop of top-level echo logic.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity tb_uart is end entity;
architecture sim of tb_uart is
  constant T : time := 83.333 ns;                  -- 12 MHz
  constant BIT_T : time := 1 sec / 115_200;
  signal clk : std_logic := '0'; signal rx : std_logic := '1'; signal tx : std_logic;
  signal d : std_logic_vector(7 downto 0); signal v, busy, go : std_logic := '0';
  signal td : std_logic_vector(7 downto 0);
  signal done : boolean := false;
begin
  clk <= not clk after T / 2 when not done;
  urx : entity work.uart_rx port map (clk, rx, d, v);
  utx : entity work.uart_tx port map (clk, td, go, busy, tx);
  process (clk) begin
    if rising_edge(clk) then
      go <= '0';
      if v = '1' then
        if unsigned(d) >= 97 and unsigned(d) <= 122 then td <= std_logic_vector(unsigned(d) - 32); else td <= d; end if;
        go <= '1';
      end if;
    end if;
  end process;
  stim : process
    procedure send(c : character) is
      variable b : std_logic_vector(7 downto 0) := std_logic_vector(to_unsigned(character'pos(c), 8));
    begin
      rx <= '0'; wait for BIT_T;
      for i in 0 to 7 loop rx <= b(i); wait for BIT_T; end loop;
      rx <= '1'; wait for BIT_T;
    end procedure;
  begin
    wait for 5 us; send('a'); send('Z'); send('!'); wait for 200 us; done <= true; wait;
  end process;
  check : process
    constant exp : string := "AZ!";
    variable b : std_logic_vector(7 downto 0);
  begin
    for k in exp'range loop
      wait until tx = '0';
      wait for BIT_T * 1.5;
      for i in 0 to 7 loop b(i) := tx; wait for BIT_T; end loop;
      assert b = std_logic_vector(to_unsigned(character'pos(exp(k)), 8))
        report "mismatch on char " & integer'image(k) severity failure;
      report "echo OK: " & exp(k);
    end loop;
    report "TEST PASSED"; wait;
  end process;
end architecture;
