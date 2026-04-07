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

architecture behavioral of bin_pe is
    signal multipli : std_logic_vector(63 downto 0);
    signal accumult : std_logic_vector(63 downto 0);
    signal result_r : std_logic_vector(63 downto 0);
    
    attribute use_dsp48 : string;
    attribute use_dsp48 of multipli : signal is "no";
    attribute use_dsp48 of accumult : signal is "no";
    
begin
    -- Multiplication logic
    multipli <= std_logic_vector(signed(inp_north) * signed(inp_west));
    accumult <= std_logic_vector(signed(result_r) + signed(multipli));

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                result_r <= (others => '0');
                outp_east <= (others => '0');
                outp_south <= (others => '0');
            elsif result_rst = '1' then
                result_r <= (others => '0');
            else
                result_r <= accumult;
                outp_east <= inp_west;
                outp_south <= inp_north;
            end if;
        end if;
    end process;

    -- Output assignments
    result <= result_r(31 downto 0);
end architecture;