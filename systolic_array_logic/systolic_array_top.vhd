library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.systolic_pkg.all;

entity systolic_array_top is
	generic (
		DATA_WIDTH : integer := 128
	);
	port (
		-- Global Signals
		clk : in std_logic;
		rst : in std_logic;
		grid_size : in unsigned(1 downto 0);
		-- Input FIFO Interface
		input_fifo_re : out std_logic;
		input_fifo_empty : in std_logic;
		input_fifo_din : in std_logic_vector(DATA_WIDTH - 1 downto 0);
		-- Output FIFO Interface
		output_fifo_we : out std_logic;
		output_fifo_full : in std_logic;
		output_fifo_dout : out std_logic_vector(DATA_WIDTH - 1 downto 0)
	);
end entity;

architecture Behavioral of systolic_array_top is

	signal rstn : std_logic;
	signal mux_sel : std_logic_vector(9 downto 0);
	signal sh_en : std_logic_vector(9 downto 0);
	signal ld_en : std_logic_vector(9 downto 0);
	signal mmc_done : std_logic;
	signal sync_cnt : integer range 0 to 15;
	signal inp_west : vector_io_type_bin(0 to 4);
	signal inp_north : vector_io_type_bin(0 to 4);
	signal final_results : result_matrix_type(0 to 4, 0 to 4);
	signal csd_west : vector_io_type(0 to 4);
	signal csd_north : vector_io_type(0 to 4);
	signal csd_west_sign, csd_west_data : vector_io_type_bin(0 to 4);
	signal csd_north_sign, csd_north_data : vector_io_type_bin(0 to 4);
	signal csd_west_reg, csd_north_reg : vector_io_type(0 to 4);
	signal tresp, tresn : result_matrix_type_bin(0 to 4, 0 to 4);
	signal mux_west, mux_north : vector_io_type(0 to 4);
	
    signal mux_sel_reg : std_logic_vector(9 downto 0);
    signal sh_en_reg   : std_logic_vector(9 downto 0);
    signal ld_en_reg   : std_logic_vector(9 downto 0);
    signal input_re_reg  : std_logic;
    signal output_we_reg : std_logic;
    signal mmc_done_reg  : std_logic;
    signal sync_cnt_reg  : integer range 0 to 15;
    signal input_fifo_re_i  : std_logic;
    signal output_fifo_we_i  : std_logic;


begin

	sequencer : entity work.mmc_controller
		port map(

			clk => clk,
			rst => rst,
			-- Input FIFO Control & Status
			input_fifo_empty => input_fifo_empty,
			input_fifo_re => input_fifo_re_i,
			-- Output FIFO Control & Status
			output_fifo_full => output_fifo_full,
			output_fifo_we => output_fifo_we_i,
			-- Systolic Array Control Signals
			mmc_done => mmc_done,
			sync_cnt => sync_cnt,
			grid_size => grid_size,
			mux_sel => mux_sel,
			sh_en => sh_en,
			ld_en => ld_en
		);
	


-- Pipeline the control signals to match csd_west_reg/csd_north_reg
process(clk)
begin
    if rising_edge(clk) then
        if rst = '1' then
            mux_sel_reg <= (others => '0');
            sh_en_reg   <= (others => '0');
            ld_en_reg   <= (others => '0');
            input_re_reg  <= '0';
            output_we_reg <= '0';
            mmc_done_reg  <= '0';
            sync_cnt_reg  <= 0;
        else
            mux_sel_reg   <= mux_sel;
            sh_en_reg     <= sh_en;
            ld_en_reg     <= ld_en;
            input_re_reg  <= input_fifo_re_i;
            output_we_reg <= output_fifo_we_i;
            mmc_done_reg  <= mmc_done;
            sync_cnt_reg  <= sync_cnt;
        end if;
    end if;
end process;

input_fifo_re  <= input_re_reg;
output_fifo_we <= output_we_reg;


	GEN_INPUT_SHIFTERS : for i in 0 to 4 generate
		SR_NORTH : entity work.piso_shift_register
			port map(
				clk => clk,
				rst => rst,
				sh_en => sh_en_reg(i),
				ld_en => ld_en_reg(i),
				din => input_fifo_din,
				dout => inp_north(i)
			);
		SR_WEST : entity work.piso_shift_register
			port map(
				clk => clk,
				rst => rst,
				sh_en => sh_en_reg(i + 5),
				ld_en => ld_en_reg(i + 5),
				din => input_fifo_din,
				dout => inp_west(i)
			);

	end generate GEN_INPUT_SHIFTERS;

	GEN_B2C_CONVERTERS : for i in 0 to 4 generate

		B2C_WEST_INST : entity work.B2C
			port map(
				x => inp_west(i),
				ys => csd_west_sign(i),
				yd => csd_west_data(i)
			);

		B2C_NORTH_INST : entity work.B2C
			port map(
				x => inp_north(i),
				ys => csd_north_sign(i),
				yd => csd_north_data(i)
			);

	end generate GEN_B2C_CONVERTERS;

	process (csd_west_sign, csd_west_data, csd_north_sign, csd_north_data)
	begin
		for k in 0 to 4 loop
			for i in 0 to 31 loop
				csd_west(k)(2 * i) <= csd_west_sign(k)(i);
				csd_west(k)(2 * i + 1) <= csd_west_data(k)(i);
				csd_north(k)(2 * i) <= csd_north_sign(k)(i);
				csd_north(k)(2 * i + 1) <= csd_north_data(k)(i);
			end loop;
		end loop;
	end process;

	-- Registered B2C conversion outputs to pipeline the data and meet timing
	process (clk) begin
		if rising_edge(clk) then
			if rst = '1' then
				csd_west_reg <= (others => (others => '0'));
				csd_north_reg <= (others => (others => '0'));
			else
				csd_west_reg <= csd_west;
				csd_north_reg <= csd_north;
			end if;
		end if;
	end process;

	gen_mux : for k in 0 to 4 generate
	begin
		mux_west(k) <= csd_west_reg(k) when mux_sel_reg(k) = '1' else
		(others => '0');
		mux_north(k) <= csd_north_reg(k) when mux_sel_reg(k + 5) = '1' else
		(others => '0');
	end generate;

	-- Systolic Array Instance
	array_inst : entity work.pe_grid
		generic map(
			GRID_SIZE => 5,
			INPUT_WIDTH => 64,
			OUTPUT_WIDTH => 128
		)
		port map(
			clk => clk,
			rst => rst,
			result_rst => mmc_done_reg,
			inp_west => mux_west,
			inp_north => mux_north,
			all_results => final_results
		);
	-- read sync_cnt from sequencer to know when results are ready and pack them to C2B conversion dout
	-- /* if gridsize is 3 */ 
	-- first row is ready at sync_cnt = 6, 
	-- second row at sync_cnt = 7, 
	-- third row at sync_cnt = 8
	-- /* if gridsize is 4 */ 
	-- first row is ready at sync_cnt = 8, 
	-- second row at sync_cnt = 9, 
	-- third row at sync_cnt = 10, 
	-- fourth row at sync_cnt = 11
	-- /* if gridsize is 5 */
	-- first row is ready at sync_cnt = 10, 
	-- second row at sync_cnt = 11, 
	-- third row at sync_cnt = 12, 
	-- fourth row at sync_cnt = 13
	-- fifth row at sync_cnt = 14

	process (final_results)
	begin
		for r in 0 to 4 loop
			for c in 0 to 4 loop
				for i in 0 to 31 loop
					tresp(r, c)(i) <= final_results(r, c)(2 * i + 1);
					tresn(r, c)(i) <= final_results(r, c)(2 * i);
				end loop;
			end loop;
		end loop;
	end process;

	process (clk)
		variable bin_res : result_matrix_type_bin (0 to 4, 0 to 4);
	begin
		if rising_edge(clk) then
			if rst = '1' then
				output_fifo_dout <= (others => '0');
				bin_res := (others => (others => (others => '0')));
			else
				case grid_size is
					when "00" => -- 3x3
						case sync_cnt_reg is
							when 4 =>
								bin_res(0, 0) := std_logic_vector(signed(tresp(0, 0)) - signed(tresn(0, 0)));
							when 5 =>
								bin_res(1, 0) := std_logic_vector(signed(tresp(1, 0)) - signed(tresn(1, 0)));
								bin_res(0, 1) := std_logic_vector(signed(tresp(0, 1)) - signed(tresn(0, 1)));
							when 6 =>
								bin_res(2, 0) := std_logic_vector(signed(tresp(2, 0)) - signed(tresn(2, 0)));
								bin_res(1, 1) := std_logic_vector(signed(tresp(1, 1)) - signed(tresn(1, 1)));
								bin_res(0, 2) := std_logic_vector(signed(tresp(0, 2)) - signed(tresn(0, 2)));
								-- 128-bit binary result is ready after C2B conversion of the first row
								output_fifo_dout <= x"00000000" & bin_res(0, 2) & bin_res(0, 1) & bin_res(0, 0);
							when 7 =>
								bin_res(2, 1) := std_logic_vector(signed(tresp(2, 1)) - signed(tresn(2, 1)));
								bin_res(1, 2) := std_logic_vector(signed(tresp(1, 2)) - signed(tresn(1, 2)));
								-- 128-bit binary result is ready after C2B conversion of the second row
								output_fifo_dout <= x"00000000" & bin_res(1, 2) & bin_res(1, 1) & bin_res(1, 0);
							when 8 =>
								bin_res(2, 2) := std_logic_vector(signed(tresp(2, 2)) - signed(tresn(2, 2)));
								-- 128-bit binary result is ready after C2B conversion of the third row
								output_fifo_dout <= x"00000000" & bin_res(2, 2) & bin_res(2, 1) & bin_res(2, 0);
							when others =>
								null;
						end case;
					when "01" => -- 4x4
						case sync_cnt_reg is
							when 8 =>
								bin_res(0, 0) := std_logic_vector(signed(tresp(0, 0)) - signed(tresn(0, 0)));
								bin_res(0, 1) := std_logic_vector(signed(tresp(0, 1)) - signed(tresn(0, 1)));
								bin_res(0, 2) := std_logic_vector(signed(tresp(0, 2)) - signed(tresn(0, 2)));
								bin_res(0, 3) := std_logic_vector(signed(tresp(0, 3)) - signed(tresn(0, 3)));
								-- 128-bit binary result is ready after C2B conversion of the first row
								output_fifo_dout <= std_logic_vector(bin_res(0, 0)) & std_logic_vector(bin_res(0, 1)) & std_logic_vector(bin_res(0, 2)) & std_logic_vector(bin_res(0, 3));
							when 9 =>
								bin_res(1, 0) := std_logic_vector(signed(tresp(1, 0)) - signed(tresn(1, 0)));
								bin_res(1, 1) := std_logic_vector(signed(tresp(1, 1)) - signed(tresn(1, 1)));
								bin_res(1, 2) := std_logic_vector(signed(tresp(1, 2)) - signed(tresn(1, 2)));
								bin_res(1, 3) := std_logic_vector(signed(tresp(1, 3)) - signed(tresn(1, 3)));
								-- 128-bit binary result is ready after C2B conversion of the second row
								output_fifo_dout <= std_logic_vector(bin_res(1, 0)) & std_logic_vector(bin_res(1, 1)) & std_logic_vector(bin_res(1, 2)) & std_logic_vector(bin_res(1, 3));
							when 10 =>
								bin_res(2, 0) := std_logic_vector(signed(tresp(2, 0)) - signed(tresn(2, 0)));
								bin_res(2, 1) := std_logic_vector(signed(tresp(2, 1)) - signed(tresn(2, 1)));
								bin_res(2, 2) := std_logic_vector(signed(tresp(2, 2)) - signed(tresn(2, 2)));
								bin_res(2, 3) := std_logic_vector(signed(tresp(2, 3)) - signed(tresn(2, 3)));
								-- 128-bit binary result is ready after C2B conversion of the third row
								output_fifo_dout <= std_logic_vector(bin_res(2, 0)) & std_logic_vector(bin_res(2, 1)) & std_logic_vector(bin_res(2, 2)) & std_logic_vector(bin_res(2, 3));
							when 11 =>
								bin_res(3, 0) := std_logic_vector(signed(tresp(3, 0)) - signed(tresn(3, 0)));
								bin_res(3, 1) := std_logic_vector(signed(tresp(3, 1)) - signed(tresn(3, 1)));
								bin_res(3, 2) := std_logic_vector(signed(tresp(3, 2)) - signed(tresn(3, 2)));
								bin_res(3, 3) := std_logic_vector(signed(tresp(3, 3)) - signed(tresn(3, 3)));
								-- 128-bit binary result is ready after C2B conversion of the fourth row
								output_fifo_dout <= std_logic_vector(bin_res(3, 0)) & std_logic_vector(bin_res(3, 1)) & std_logic_vector(bin_res(3, 2)) & std_logic_vector(bin_res(3, 3));
							when others =>
								-- Reset bin_res when not in output phase to prevent state leakage between iterations
								bin_res := (others => (others => (others => '0')));
								null;
						end case;
						--when "10" => -- 5x5
						--	case sync_cnt is
						--		when 6 =>
						--			bin_res(0, 0) := signed(tresp(0, 0)) - signed(tresn(0, 0));
						--
						--		when 7 =>
						--			bin_res(1, 0) := signed(tresp(1, 0)) - signed(tresn(1, 0));
						--			bin_res(0, 1) := signed(tresp(0, 1)) - signed(tresn(0, 1));
						--		when 8 =>
						--			bin_res(2, 0) := signed(tresp(2, 0)) - signed(tresn(2, 0));
						--			bin_res(1, 1) := signed(tresp(1, 1)) - signed(tresn(1, 1));
						--			bin_res(0, 2) := signed(tresp(0, 2)) - signed(tresn(0, 2));
						--		when 9 =>
						--			bin_res(3, 0) := signed(tresp(3, 0)) - signed(tresn(3, 0));
						--			bin_res(2, 1) := signed(tresp(2, 1)) - signed(tresn(2, 1));
						--			bin_res(1, 2) := signed(tresp(1, 2)) - signed(tresn(1, 2));
						--			bin_res(0, 3) := signed(tresp(0, 3)) - signed(tresn(0, 3));
						--		when 10 =>
						--			bin_res(4, 0) := signed(tresp(4, 0)) - signed(tresn(4, 0));
						--			bin_res(3, 1) := signed(tresp(3, 1)) - signed(tresn(3, 1));
						--			bin_res(2, 2) := signed(tresp(2, 2)) - signed(tresn(2, 2));
						--			bin_res(1, 3) := signed(tresp(1, 3)) - signed(tresn(1, 3));
						--			bin_res(0, 4) := signed(tresp(0, 4)) - signed(tresn(0, 4));
						--			-- C2B conversion
						--			output_fifo_dout <= std_logic_vector(bin_res(0, 0)) & std_logic_vector(bin_res(0, 1)) & std_logic_vector(bin_res(0, 2)) & std_logic_vector(bin_res(0, 3)) & std_logic_vector(bin_res(0, 4));
						--		when 11 =>
						--			bin_res(4, 1) := signed(tresp(4, 1)) - signed(tresn(4, 1));
						--			bin_res(3, 2) := signed(tresp(3, 2)) - signed(tresn(3, 2));
						--			bin_res(2, 3) := signed(tresp(2, 3)) - signed(tresn(2, 3));
						--			bin_res(1, 4) := signed(tresp(1, 4)) - signed(tresn(1, 4));
						--			-- C2B conversion
						--			output_fifo_dout <= std_logic_vector(bin_res(1, 0)) & std_logic_vector(bin_res(1, 1)) & std_logic_vector(bin_res(1, 2)) & std_logic_vector(bin_res(1, 3)) & std_logic_vector(bin_res(1, 4));
						--		when 12 =>
						--			bin_res(4, 2) := signed(tresp(4, 2)) - signed(tresn(4, 2));
						--			bin_res(3, 3) := signed(tresp(3, 3)) - signed(tresn(3, 3));
						--			bin_res(2, 4) := signed(tresp(2, 4)) - signed(tresn(2, 4));
						--			-- C2B conversion
						--			output_fifo_dout <= std_logic_vector(bin_res(2, 0)) & std_logic_vector(bin_res(2, 1)) & std_logic_vector(bin_res(2, 2)) & std_logic_vector(bin_res(2, 3)) & std_logic_vector(bin_res(2, 4));
						--		when 13 =>
						--			bin_res(4, 3) := signed(tresp(4, 3)) - signed(tresn(4, 3));
						--			bin_res(3, 4) := signed(tresp(3, 4)) - signed(tresn(3, 4));
						--			-- C2B conversion
						--			output_fifo_dout <= std_logic_vector(bin_res(3, 0)) & std_logic_vector(bin_res(3, 1)) & std_logic_vector(bin_res(3, 2)) & std_logic_vector(bin_res(3, 3)) & std_logic_vector(bin_res(3, 4));
						--		when 14 =>
						--			bin_res(4, 4) := std_logic_vector(signed(tres44p) + signed(not(tres44n)) + 1);
						--			-- C2B conversion
						--			output_fifo_dout <= std_logic_vector(bin_res(4, 0)) & std_logic_vector(bin_res(4, 1)) & std_logic_vector(bin_res(4, 2)) & std_logic_vector(bin_res(4, 3)) & std_logic_vector(bin_res(4, 4));
						--		when others =>
						--			null;
						--	end case;
					when others =>
						null;
				end case;
			end if;
		end if;
	end process;

end architecture;