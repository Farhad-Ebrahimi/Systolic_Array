library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity csd_pe is
    generic (
        input_width : integer := 64;
        output_width : integer := 128
    );
    port (
        inp_north : in std_logic_vector(input_width - 1 downto 0);
        inp_west : in std_logic_vector(input_width - 1 downto 0);
        clk : in std_logic;
        rst : in std_logic;
        result_rst : in std_logic;
        outp_south : out std_logic_vector(input_width - 1 downto 0);
        outp_east : out std_logic_vector(input_width - 1 downto 0);
        result : out std_logic_vector(output_width - 1 downto 0)
    );
end entity;

architecture behavioral of csd_pe is
    signal mul_res : std_logic_vector(output_width - 1 downto 0) := (others => '0');
    signal mac_res : std_logic_vector(129 downto 0) := (others => '0');
    signal mac_reg : std_logic_vector(output_width - 1 downto 0) := (others => '0');
    signal outp_south_reg, outp_east_reg : std_logic_vector(input_width - 1 downto 0) := (others => '0');
begin

    csd_mul_instance : entity work.csd_mul
        port map(
            inp_a => inp_north,
            inp_b => inp_west,
            result => mul_res
        );

    csd_add_instance : entity work.CFSD_Adder
        generic map(Gen_var => input_width - 1, MSB => output_width - 1)
        port map(
            Xi => mul_res,
            Yi => mac_reg,
            Ci_Plus => '0',
            Ci_Minus => '0',
            Sum => mac_res
        );

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                mac_reg <= (others => '0');
                outp_east_reg <= (others => '0');
                outp_south_reg <= (others => '0');
            elsif result_rst = '1' then
                mac_reg <= (others => '0');
            else
                mac_reg <= mac_res (output_width - 1 downto 0);
                outp_east_reg <= inp_west;
                outp_south_reg <= inp_north;
            end if;
        end if;
    end process;

    -- Output assignments
    result <= mac_reg;
    outp_east <= outp_east_reg;
    outp_south <= outp_south_reg;

end architecture;