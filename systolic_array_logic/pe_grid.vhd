library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;

entity configurable_systolic_array is
    port (
        clk, rst    : in  std_logic;
        config_size : in  unsigned(1 downto 0); 
        inp_west    : in  std_logic_vector_array(0 to 4); 
        inp_north   : in  std_logic_vector_array(0 to 4);
        
        done        : out std_logic;
        all_results : out result_matrix_type 
    );
end configurable_systolic_array;

architecture Behavioral of configurable_systolic_array is

    type grid_signal is array (0 to 5, 0 to 5) of std_logic_vector(63 downto 0);
    signal horizontal_wire : grid_signal;
    signal vertical_wire   : grid_signal;
    
    signal count      : integer range 0 to 15 := 0;
    signal max_count  : integer;
    signal done_reg   : std_logic := '0';

begin

    process(config_size)
    begin
        case config_size is
            when "00"   => max_count <= 8;  -- 3x3
            when "01"   => max_count <= 11; -- 4x4
            when others => max_count <= 14; -- 5x5
        end case;
    end process;

    gen_rows: for i in 0 to 4 generate
        gen_cols: for j in 0 to 4 generate
            
            PE_inst : entity work.csd_pe port map (
                clk          => clk,
                rst          => rst,
                result_rst   => done_reg,
                inp_north    => vertical_wire(i, j),
                inp_west     => horizontal_wire(i, j),
                outp_south   => vertical_wire(i+1, j),
                outp_east    => horizontal_wire(i, j+1),
                result       => all_results(i, j)
            );

            process(config_size, inp_north, inp_west, horizontal_wire, vertical_wire)
            begin
                if i = 0 then
                    vertical_wire(0, j) <= inp_north(j);
                end if;                
                if j = 0 then
                    horizontal_wire(i, 0) <= inp_west(i);
                end if;
            end process;

        end generate;
    end generate;

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                count <= 0;
                done_reg <= '0';
            else
                if count >= max_count then
                    done_reg <= '1';
                    count <= 0;
                else
                    done_reg <= '0';
                    count <= count + 1;
                end if;
            end if;
        end if;
    end process;

    done <= done_reg;

end Behavioral;