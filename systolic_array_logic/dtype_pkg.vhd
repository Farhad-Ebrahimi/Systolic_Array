
library ieee;
use ieee.std_logic_1164.all;

package systolic_pkg is

    constant bin_width  : integer := 32;;
    constant csd_inp_width  : integer := 64;
    constant csd_out_width : integer := 128;

    -- Unconstrained array type for the 64-bit interconnects (West/North)
    type grid_io_type is array (integer range <>, integer range <>) of std_logic_vector(csd_inp_width-1 downto 0);

    -- Unconstrained array type for the 128-bit MAC results
    type result_matrix_type is array (integer range <>, integer range <>) of std_logic_vector(csd_out_width -1 downto 0);
    -- Optional: Unconstrained array type for the binary control signals (if needed)
    type result_matrix_type_bin is array (integer range <>, integer range <>) of std_logic_vector(bin_width -1 downto 0);
    -- Optional: 1D array type for the external top-level ports
    type vector_io_type is array (integer range <>) of std_logic_vector(csd_inp_width -1 downto 0);
    -- Optional: 1D array type for the binary control signals (if needed)
    type vector_io_type_bin is array (integer range <>) of std_logic_vector(bin_width -1 downto 0);

end package systolic_pkg;