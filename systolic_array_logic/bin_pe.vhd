library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bin_pe is
    port (
        inp_north : in std_logic_vector(31 downto 0);
        inp_west : in std_logic_vector(31 downto 0);
        clk : in std_logic;
        rst : in std_logic;
        result_rst : in std_logic;
        outp_south : out std_logic_vector(31 downto 0);
        outp_east : out std_logic_vector(31 downto 0);
        result : out std_logic_vector(31 downto 0)
    );
end entity;
    
architecture clean of bin_pe is

    signal a, b      : signed(7 downto 0);
    signal mult      : signed(15 downto 0);
    signal acc       : signed(15 downto 0);

    attribute use_dsp48 : string;
    attribute use_dsp48 of mult : signal is "no";
    attribute use_dsp48 of acc  : signal is "no";

begin

    a <= signed(inp_north(7 downto 0));
    b <= signed(inp_west(7 downto 0));

    mult <= a * b;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc <= (others => '0');
                outp_east  <= (others => '0');
                outp_south <= (others => '0');

            elsif result_rst = '1' then
                acc <= (others => '0');

            else
                acc <= acc + mult;
                outp_east  <= inp_west;
                outp_south <= inp_north;
            end if;
        end if;
    end process;

    result <= x"000000" & std_logic_vector(acc(7 downto 0));

end architecture;