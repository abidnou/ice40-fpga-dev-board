-- iCE40UP5K dev board demo (Nour Abid):
--  * LED1 blinks at 1 Hz (heartbeat), LED2 mirrors BTN2
--  * RGB LED "breathes" through red -> green -> blue via the hard SB_RGBA_DRV current drivers
--  * UART 115200 8N1 over the FT2232H channel B: echoes every byte, upper-cases letters;
--    holding BTN1 freezes the colour cycle
--  * PMOD A/B pins are driven with a walking-one pattern for quick probing
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity top is
  port (CLK_12M : in std_logic;
        BTN1, BTN2 : in std_logic;                 -- active low (10k pull-ups)
        LED1, LED2 : out std_logic;                -- active high
        FPGA_RX : in std_logic; FPGA_TX : out std_logic;
        RGB0, RGB1, RGB2 : out std_logic;          -- dedicated open-drain RGB pins
        PMOD_A, PMOD_B : out std_logic_vector(7 downto 0));
end entity;
architecture rtl of top is
  component SB_RGBA_DRV
    generic (CURRENT_MODE : string := "0b0"; RGB0_CURRENT : string := "0b000000";
             RGB1_CURRENT : string := "0b000000"; RGB2_CURRENT : string := "0b000000");
    port (CURREN, RGBLEDEN, RGB0PWM, RGB1PWM, RGB2PWM : in std_logic; RGB0, RGB1, RGB2 : out std_logic);
  end component;
  signal div    : unsigned(23 downto 0) := (others => '0');
  signal pwm    : unsigned(7 downto 0) := (others => '0');
  signal level  : unsigned(7 downto 0) := (others => '0');
  signal up     : std_logic := '1';
  signal colour : natural range 0 to 2 := 0;
  signal r, g, b : std_logic;
  signal rx_d   : std_logic_vector(7 downto 0);
  signal rx_v, tx_busy, tx_go : std_logic;
  signal tx_d   : std_logic_vector(7 downto 0) := (others => '0');
  signal walk   : std_logic_vector(15 downto 0) := x"0001";
begin
  process (CLK_12M) begin
    if rising_edge(CLK_12M) then
      div <= div + 1;
      pwm <= pwm + 1;
      -- brightness ramp: one step every 2^15 clocks (~2.7 ms) -> ~1.4 s per breath
      if div(14 downto 0) = 0 and BTN1 = '1' then
        if up = '1' then
          if level = 254 then up <= '0'; end if;
          level <= level + 1;
        else
          if level = 1 then up <= '1'; colour <= (colour + 1) mod 3; end if;
          level <= level - 1;
        end if;
      end if;
      if div(19 downto 0) = 0 then walk <= walk(14 downto 0) & walk(15); end if;
    end if;
  end process;

  r <= '1' when colour = 0 and pwm < level else '0';
  g <= '1' when colour = 1 and pwm < level else '0';
  b <= '1' when colour = 2 and pwm < level else '0';

  rgb : SB_RGBA_DRV
    generic map (CURRENT_MODE => "0b1", RGB0_CURRENT => "0b000011",   -- half-current mode: 4 mA
                 RGB1_CURRENT => "0b000011", RGB2_CURRENT => "0b000011")
    port map (CURREN => '1', RGBLEDEN => '1', RGB0PWM => r, RGB1PWM => g, RGB2PWM => b,
              RGB0 => RGB0, RGB1 => RGB1, RGB2 => RGB2);

  LED1 <= div(23);                     -- 12 MHz / 2^24 = 0.72 Hz
  LED2 <= not BTN2;

  u_rx : entity work.uart_rx port map (clk => CLK_12M, rx => FPGA_RX, data => rx_d, valid => rx_v);
  u_tx : entity work.uart_tx port map (clk => CLK_12M, data => tx_d, start => tx_go, busy => tx_busy, tx => FPGA_TX);
  process (CLK_12M) begin
    if rising_edge(CLK_12M) then
      tx_go <= '0';
      if rx_v = '1' and tx_busy = '0' then
        if unsigned(rx_d) >= 97 and unsigned(rx_d) <= 122 then tx_d <= std_logic_vector(unsigned(rx_d) - 32);
        else tx_d <= rx_d; end if;
        tx_go <= '1';
      end if;
    end if;
  end process;

  PMOD_A <= walk(7 downto 0);
  PMOD_B <= walk(15 downto 8);
end architecture;
