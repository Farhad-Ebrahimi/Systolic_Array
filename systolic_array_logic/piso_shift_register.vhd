llibrary ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity shift_register is
    generic (
        Din_WIDTH  : integer := 128;
        Dout_WIDTH : integer := 32
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        sh_en : in  std_logic; -- Shift Enable
        ld_en : in  std_logic; -- Load Enable
        din   : in  std_logic_vector(Din_WIDTH - 1 downto 0);
        dout  : out std_logic_vector(Dout_WIDTH - 1 downto 0)
    );
end entity;

architecture Behavioral of shift_register is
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
                shift_reg <= (std_logic_vector(to_unsigned(0, Dout_WIDTH)) & shift_reg(Din_WIDTH - 1 downto Dout_WIDTH));
            end if;
        end if;
    end process;

    dout <= shift_reg(Dout_WIDTH - 1 downto 0);

end architecture;