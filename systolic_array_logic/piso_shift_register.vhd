library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- parallel in serial out shift register
entity piso_shift_register is 
    generic (
        Din_WIDTH  : integer := 128;
        Dout_WIDTH : integer := 32
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        sh_en : in  std_logic; 
        ld_en : in  std_logic; 
        din   : in  std_logic_vector(Din_WIDTH - 1 downto 0);
        dout  : out std_logic_vector(Dout_WIDTH - 1 downto 0)
    );
end entity;

architecture rtl of piso_shift_register is
    signal shift_reg : std_logic_vector(Din_WIDTH - 1 downto 0);
begin

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                shift_reg <= (others => '0');
            elsif ld_en = '1' then
                shift_reg <= din;
            elsif sh_en = '1' then
                shift_reg <= (std_logic_vector(to_unsigned(0, Dout_WIDTH)) & 
                              shift_reg(Din_WIDTH - 1 downto Dout_WIDTH));
            end if;
        end if;
    end process;

    dout <= shift_reg(Dout_WIDTH - 1 downto 0);

end architecture;