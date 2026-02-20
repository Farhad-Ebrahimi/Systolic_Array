
library ieee;
use ieee.std_logic_1164.all;

package systolic_pkg is

    constant input_width  : integer := 64;
    constant output_width : integer := 128;

    -- Unconstrained array type for the 64-bit interconnects (West/North)
    type grid_io_type is array (integer range <>, integer range <>) of std_logic_vector(input_width-1 downto 0);

    -- Unconstrained array type for the 128-bit MAC results
    type result_matrix_type is array (integer range <>, integer range <>) of std_logic_vector(output_width -1 downto 0);
    
    -- Optional: 1D array type for the external top-level ports
    type vector_io_type is array (integer range <>) of std_logic_vector(input_width -1 downto 0);
end package systolic_pkg;