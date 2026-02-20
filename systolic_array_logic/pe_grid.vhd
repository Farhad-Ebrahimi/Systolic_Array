library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;
use work.systolic_pkg.all;

entity pe_grid is
    generic (
        GRID_SIZE : integer := 5;
        INPUT_WIDTH : integer := 64;
        OUTPUT_WIDTH : integer := 128
    );
    port (
        clk, rst : in std_logic;
        result_rst : in std_logic;
        inp_west : in vector_io_type(0 to GRID_SIZE - 1);
        inp_north : in vector_io_type(0 to GRID_SIZE - 1);

        all_results : out result_matrix_type -- 5*5
    );
end pe_grid;

architecture Behavioral of pe_grid is

    type grid_signal is array (0 to GRID_SIZE, 0 to GRID_SIZE) of std_logic_vector(INPUT_WIDTH - 1 downto 0);
    signal horizontal_wire : grid_signal;
    signal vertical_wire : grid_signal;

begin

    gen_boundary_north : for j in 0 to GRID_SIZE - 1 generate
        vertical_wire(0, j) <= inp_north(j);
    end generate;

    gen_boundary_west : for i in 0 to GRID_SIZE - 1 generate
        horizontal_wire(i, 0) <= inp_west(i);
    end generate;

    gen_rows : for i in 0 to GRID_SIZE - 1 generate
        gen_cols : for j in 0 to GRID_SIZE - 1 generate

            PE_inst : entity work.csd_pe
                generic map(
                    input_width => INPUT_WIDTH,
                    output_width => OUTPUT_WIDTH
                )
                port map(
                    clk => clk,
                    rst => rst,
                    result_rst => result_rst,
                    inp_north => vertical_wire(i, j),
                    inp_west => horizontal_wire(i, j),
                    outp_south => vertical_wire(i + 1, j),
                    outp_east => horizontal_wire(i, j + 1),
                    result => all_results(i, j)
                );

        end generate;
    end generate;

end Behavioral;