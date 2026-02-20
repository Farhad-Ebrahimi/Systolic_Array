library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.systolic_pkg.all;

entity csd_top_module is
	generic (
		DATA_WIDTH : integer := 128
	);
	port (
		clk : in std_logic;
		rst : in std_logic;
		rd_en : out std_logic;
		vdata_i : in std_logic;
		grid_size : in std_logic_vector(1 downto 0);
		din : in std_logic_vector(DATA_WIDTH - 1 downto 0);
		dout : in std_logic_vector(DATA_WIDTH - 1 downto 0);
		wr_en : out std_logic;
		vdata_o : out std_logic
	);
end entity;

architecture Behavioral of csd_top_module is

	signal sh_en : std_logic_vector(9 downto 0);
	signal ld_en : std_logic_vector(9 downto 0);
	signal mmc_done : std_logic;
	signal inp_west : vector_io_type(0 to 4);
	signal inp_north : vector_io_type(0 to 4);
	signal final_results : result_matrix_type(0 to 4, 0 to 4);

begin

	sequencer : entity work.mmc_controller
		port map(
			clk => clk,
			rst => rst,
			sync_cnt => sync_cnt,
			vdata_i => vdata_i,
			grid_size => grid_size,
			rd_en => rd_en,
			sh_en => sh_en,
			ld_en => ld_en,
			wr_en => wr_en,
			vdata_o => vdata_o,
			mmc_done => mmc_done
		);

	GEN_INPUT_SHIFTERS : for i in 0 to to_integer(unsigned(grid_size) + 2) generate

		SR_WEST : entity work.piso_shift_register
			port map(
				clk => clk,
				rst => rst,
				sh_en => sh_en(i),
				ld_en => ld_en(i),
				din => din, -- Input FIFO
				dout => inp_west(i)
			);

		SR_NORTH : entity work.piso_shift_register
			port map(
				clk => clk,
				rst => rst,
				sh_en => sh_en(i + 5),
				ld_en => ld_en(i + 5),
				din => din, -- Input FIFO
				dout => inp_north(i)
			);

	end generate GEN_INPUT_SHIFTERS;

	-- Systolic Array Instance
	systolic_inst array_inst : entity work.configurable_systolic_array
	generic map(
		GRID_SIZE => 5,
		INPUT_WIDTH => 64,
		OUTPUT_WIDTH => 128
	)
	port map(
		clk => clk,
		rst => rst,
		result_rst => mmc_done,
		config_size => grid_size,
		inp_west => inp_west,
		inp_north => inp_north,
		all_results => final_results
	);

	GEN_B2C_CONVERTERS : for i in 0 to 4 generate

		B2C_WEST_INST : entity work.B2C
			port map(
				x => out_sr(i),
				ys => csd_west_sign(i),
				yd => csd_west_data(i)
			);

		B2C_NORTH_INST : entity work.B2C
			port map(
				x => out_sr(i + 5),
				ys => csd_north_sign(i),
				yd => csd_north_data(i)
			);

	end generate GEN_B2C_CONVERTERS;

	GEN_INTERLEAVE_OUTER : for row in 0 to 9 generate
		GEN_INTERLEAVE_INNER : for i in 0 to 31 generate
			-- Interleave Sign (even bits) and Data (odd bits)
			csd_sr_combined(row)(2 * i + 1) <= csd_data_array(row)(i);
			csd_sr_combined(row)(2 * i) <= csd_sign_array(row)(i);
		end generate;
	end generate;

	-- Registered B2C Outputs
	process (clk) begin
		if rising_edge(clk) then
			if rst = '1' then
				inp_csd_reg <= (others => (others => '0'));
			else
				inp_csd_reg <= csd_sr_combined;
			end if;
		end if;
	end process;

	process (clk)
		variable v_res : std_logic_vector(63 downto 0);
	begin
		if rising_edge(clk) then
			if rst = '1' then
				regs_out <= (others => (others => '0'));
			else
				-- Loop through the active grid based on config_size
				for r in 0 to 4 loop
					for c in 0 to 4 loop
						-- The result at (r,c) is ready at sync_cnt = 5 + r + c
						if sync_cnt = (5 + r + c) then
							v_res := std_logic_vector(signed(tres_p(r, c)) - signed(tres_n(r, c)));

							-- Pack into 256-bit output registers (4 results per register)
							case r is
								when 0 => reg1(63 + 64 * c downto 64 * c) <= v_res;
								when 1 => reg2(63 + 64 * c downto 64 * c) <= v_res;
								when 2 => reg3(63 + 64 * c downto 64 * c) <= v_res;
								when 3 => reg4(63 + 64 * c downto 64 * c) <= v_res;
								when 4 => reg5(63 + 64 * c downto 64 * c) <= v_res;
								when others => null;
							end case;
						end if;
					end loop;
				end loop;
			end if;
		end if;
	end process;

end architecture;