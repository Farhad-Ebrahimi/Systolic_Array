library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity csd_top_module is
	port (
		clk : in std_logic;
		rst : in std_logic;
		rd_en : out std_logic;
		vdata_i : in std_logic;
		grid_size : in std_logic_vector(1 downto 0);
		din : in std_logic_vector(127 downto 0);
		dout : in std_logic_vector(127 downto 0);
		wr_en : out std_logic;
		vdata_o : out std_logic
	);
end entity;

architecture Behavioral of csd_top_module is

	signal sh_en : std_logic_vector(9 downto 0);
	signal ld_en : std_logic_vector(9 downto 0);
	signal shift_outputs : std_logic_vector(31 downto 0);

	signal out_sr0, out_sr1, out_sr2, out_sr3, out_sr4, out_sr5, out_sr6, out_sr7, out_sr8, out_sr9 : std_logic_vector(31 downto 0);

	signal csd_sr1_sign, csd_sr2_sign, csd_sr3_sign, csd_sr4_sign, csd_sr5_sign, csd_sr6_sign, csd_sr7_sign, csd_sr8_sign : std_logic_vector(31 downto 0);
	signal csd_sr1_data, csd_sr2_data, csd_sr3_data, csd_sr4_data, csd_sr5_data, csd_sr6_data, csd_sr7_data, csd_sr8_data : std_logic_vector(31 downto 0);
	signal csd_sr1, csd_sr2, csd_sr3, csd_sr4, csd_sr5, csd_sr6, csd_sr7, csd_sr8 : std_logic_vector(63 downto 0);
	signal inp_csd_west0, inp_csd_west4, inp_csd_west8, inp_csd_west12, inp_csd_north0, inp_csd_north1, inp_csd_north2, inp_csd_north3 : std_logic_vector(63 downto 0);

	signal tres11, tres12, tres13, tres14, tres21, tres22, tres23, tres24, tres31, tres32, tres33, tres34, tres41, tres42, tres43, tres44 : std_logic_vector(127 downto 0);
	signal tres11p, tres12p, tres13p, tres14p, tres21p, tres22p, tres23p, tres24p, tres31p, tres32p, tres33p, tres34p, tres41p, tres42p, tres43p, tres44p : std_logic_vector(63 downto 0);
	signal tres11n, tres12n, tres13n, tres14n, tres21n, tres22n, tres23n, tres24n, tres31n, tres32n, tres33n, tres34n, tres41n, tres42n, tres43n, tres44n : std_logic_vector(63 downto 0);
	-- signal res11, res12, res13, res14, res21, res22, res23, res24, res31, res32, res33, res34, res41, res42, res43, res44 : std_logic_vector(63 downto 0);

	signal reg0, reg1, reg2, reg3, reg4 : std_logic_vector(255 downto 0);

begin

	sequencer: entity work.mmc_controller
        port map (
            clk       => clk,
            rst       => rst,
			sync_cnt  => sync_cnt,
            vdata_i   => vdata_i,
            grid_size => grid_size,
            rd_en     => rd_en,
            sh_en     => sh_en,
            ld_en     => ld_en,
            wr_en     => wr_en,
            vdata_o   => vdata_o,
            mmc_done  => mmc_done
        );

	-- Instantiate Shift Registers west side
	sr1 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(0),
			ld_en => ld_en(0),
			din => din,
			dout => out_sr0
		);

	sr2 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(1),
			ld_en => ld_en(1),
			din => din,
			dout => out_sr1
		);

	sr3 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(2),
			ld_en => ld_en(2),
			din => din,
			dout => out_sr2
		);

	sr4 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(3),
			ld_en => ld_en(3),
			din => din,
			dout => out_sr3
		);

		sr5 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(4),
			ld_en => ld_en(4),
			din => din,
			dout => out_sr4
		);

	-- Instantiate Shift Registers north side
	sr5 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(5),
			ld_en => ld_en(5),
			din => din,
			dout => out_sr5
		);

	sr6 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(6),
			ld_en => ld_en(6),
			din => din,
			dout => out_sr6
		);

	sr7 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(7),
			ld_en => ld_en(7),
			din => din,
			dout => out_sr7
		);

	sr8 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(8),
			ld_en => ld_en(8),
			din => din,
			dout => out_sr8
		);

		sr8 : entity work.piso_shift_register
		port map(
			clk => clk,
			rst => rst,
			sh_en => sh_en(9),
			ld_en => ld_en(9),
			din => din,
			dout => out_sr9
		);

	-- Systolic Array Instance
	systolic_inst : entity work.csd_systolic_array
		port map(
			clk => clk,
			rst => rst
			inp_west0 => inp_csd_west0,
			inp_west4 => inp_csd_west4,
			inp_west8 => inp_csd_west8,
			inp_west12 => inp_csd_west12,
			inp_west16 => inp_csd_west16,
			inp_north0 => inp_csd_north0,
			inp_north1 => inp_csd_north1,
			inp_north2 => inp_csd_north2,
			inp_north3 => inp_csd_north3,
			inp_north4 => inp_csd_north4,
			res11 => tres11,
			res12 => tres12,
			res13 => tres13,
			res14 => tres14,
			res15 => tres15,
			res21 => tres21,
			res22 => tres22,
			res23 => tres23,
			res24 => tres24,
			res25 => tres25,
			res31 => tres31,
			res32 => tres32,
			res33 => tres33,
			res34 => tres34,
			res35 => tres35,
			res41 => tres41,
			res42 => tres42,
			res43 => tres43,
			res44 => tres44,
			res45 => tres45,
			res51 => tres51,
			res52 => tres52,
			res53 => tres53,
			res54 => tres54,
			res55 => tres55
		);

	B2C_west0 : entity work.B2C
		port map(
			x => out_sr0,
			ys => csd_sr0_sign(31 downto 0),
			yd => csd_sr0_data(31 downto 0)
		);
	B2C_west4 : entity work.B2C
		port map(
			x => out_sr1,
			ys => csd_sr1_sign(31 downto 0),
			yd => csd_sr1_data(31 downto 0)
		);
	B2C_west8 : entity work.B2C
		port map(
			x => out_sr2,
			ys => csd_sr2_sign(31 downto 0),
			yd => csd_sr2_data(31 downto 0)
		);
	B2C_west12 : entity work.B2C
		port map(
			x => out_sr3,
			ys => csd_sr3_sign(31 downto 0),
			yd => csd_sr3_data(31 downto 0)
		);
		B2C_west16 : entity work.B2C
		port map(
			x => out_sr4,
			ys => csd_sr4_sign(31 downto 0),
			yd => csd_sr4_data(31 downto 0)
		);
	B2C_north0 : entity work.B2C
		port map(
			x => out_sr5,
			ys => csd_sr5_sign(31 downto 0),
			yd => csd_sr5_data(31 downto 0)
		);
	B2C_north1 : entity work.B2C
		port map(
			x => out_sr6,
			ys => csd_sr6_sign(31 downto 0),
			yd => csd_sr6_data(31 downto 0)
		);
	B2C_north2 : entity work.B2C
		port map(
			x => out_sr7,
			ys => csd_sr7_sign(31 downto 0),
			yd => csd_sr7_data(31 downto 0)
		);
	B2C_north3 : entity work.B2C
		port map(
			x => out_sr8,
			ys => csd_sr8_sign(31 downto 0),
			yd => csd_sr8_data(31 downto 0)
		);
	B2C_north4 : entity work.B2C
		port map(
			x => out_sr9,
			ys => csd_sr9_sign(31 downto 0),
			yd => csd_sr9_data(31 downto 0)
		);

	GENERATE_B2C : for i in 0 to 31 generate

		csd_sr0((2 * i) + 1) <= csd_sr0_data(i);
		csd_sr0(2 * i) <= csd_sr0_sign(i);
		
	    csd_sr1((2 * i) + 1) <= csd_sr1_data(i);
		csd_sr1(2 * i) <= csd_sr1_sign(i);

		csd_sr2((2 * i) + 1) <= csd_sr2_data(i);
		csd_sr2(2 * i) <= csd_sr2_sign(i);

		csd_sr3((2 * i) + 1) <= csd_sr3_data(i);
		csd_sr3(2 * i) <= csd_sr3_sign(i);

		csd_sr4((2 * i) + 1) <= csd_sr4_data(i);
		csd_sr4(2 * i) <= csd_sr4_sign(i);

		csd_sr5((2 * i) + 1) <= csd_sr5_data(i);
		csd_sr5(2 * i) <= csd_sr5_sign(i);

		csd_sr6((2 * i) + 1) <= csd_sr6_data(i);
		csd_sr6(2 * i) <= csd_sr6_sign(i);

		csd_sr7((2 * i) + 1) <= csd_sr7_data(i);
		csd_sr7(2 * i) <= csd_sr7_sign(i);

		csd_sr8((2 * i) + 1) <= csd_sr8_data(i);
		csd_sr8(2 * i) <= csd_sr8_sign(i);

		csd_sr9((2 * i) + 1) <= csd_sr9_data(i);
		csd_sr9(2 * i) <= csd_sr9_sign(i);

	end generate GENERATE_B2C;

	-- Register B2C Outputs
	process (clk)
	begin
		if rising_edge(clk) then
			if rst = '1' then

				inp_csd_west0 <= (others => '0');
				inp_csd_west4 <= (others => '0');
				inp_csd_west8 <= (others => '0');
				inp_csd_west12 <= (others => '0');
				inp_csd_west16 <= (others => '0');
				inp_csd_north0 <= (others => '0');
				inp_csd_north1 <= (others => '0');
				inp_csd_north2 <= (others => '0');
				inp_csd_north3 <= (others => '0');
				inp_csd_north4 <= (others => '0');
			else

				inp_csd_west0 <= csd_sr0;
				inp_csd_west4 <= csd_sr1;
				inp_csd_west8 <= csd_sr2;
				inp_csd_west12 <= csd_sr3;
				inp_csd_west16 <= csd_sr4;
				inp_csd_north0 <= csd_sr5;
				inp_csd_north1 <= csd_sr6;
				inp_csd_north2 <= csd_sr7;
				inp_csd_north3 <= csd_sr8;
				inp_csd_north4 <= csd_sr9;
			end if;
		end if;
	end process;

	GENERATE_C2B : for i in 0 to 63 generate

		tres11p (i) <= tres11((2 * i) + 1);
		tres11n (i) <= tres11(2 * i);

		tres12p (i) <= tres12((2 * i) + 1);
		tres12n (i) <= tres12(2 * i);

		tres21p (i) <= tres21((2 * i) + 1);
		tres21n (i) <= tres21(2 * i);

		tres13p (i) <= tres13((2 * i) + 1);
		tres13n (i) <= tres13(2 * i);

		tres22p (i) <= tres22((2 * i) + 1);
		tres22n (i) <= tres22(2 * i);

		tres31p (i) <= tres31((2 * i) + 1);
		tres31n (i) <= tres31(2 * i);

		tres14p (i) <= tres14((2 * i) + 1);
		tres14n (i) <= tres14(2 * i);

		tres23p (i) <= tres23((2 * i) + 1);
		tres23n (i) <= tres23(2 * i);

		tres32p (i) <= tres32((2 * i) + 1);
		tres32n (i) <= tres32(2 * i);

		tres41p (i) <= tres41((2 * i) + 1);
		tres41n (i) <= tres41(2 * i);

		tres24p (i) <= tres24((2 * i) + 1);
		tres24n (i) <= tres24(2 * i);

		tres33p (i) <= tres33((2 * i) + 1);
		tres33n (i) <= tres33(2 * i);

		tres42p (i) <= tres42((2 * i) + 1);
		tres42n (i) <= tres42(2 * i);

		tres34p (i) <= tres34((2 * i) + 1);
		tres34n (i) <= tres34(2 * i);

		tres43p (i) <= tres43((2 * i) + 1);
		tres43n (i) <= tres43(2 * i);

		tres44p (i) <= tres44((2 * i) + 1);
		tres44n (i) <= tres44(2 * i);

	end generate GENERATE_C2B;

	-- Register C2B Outputs
	process (clk)
		variable res11, res12, res13, res14, res21, res22, res23, res24, res31, res32, res33, res34, res41, res42, res43, res44 : std_logic_vector(63 downto 0);
	begin
		if rising_edge(clk) then
			if rst = '1' then
				reg1 <= (others => '0');
				reg2 <= (others => '0');
				reg3 <= (others => '0');
				reg4 <= (others => '0');
			else
				case sync_cnt is
					when 5 =>
						res11 := std_logic_vector(signed(tres11p) + signed(not(tres11n)) + 1);
					when 6 =>
						res12 := std_logic_vector(signed(tres12p) + signed(not(tres12n)) + 1);
						res21 := std_logic_vector(signed(tres21p) + signed(not(tres21n)) + 1);
					when 7 =>
						res13 := std_logic_vector(signed(tres13p) + signed(not(tres13n)) + 1);
						res22 := std_logic_vector(signed(tres22p) + signed(not(tres22n)) + 1);
						res31 := std_logic_vector(signed(tres31p) + signed(not(tres31n)) + 1);
					when 8 =>
						res14 := std_logic_vector(signed(tres14p) + signed(not(tres14n)) + 1);
						res23 := std_logic_vector(signed(tres23p) + signed(not(tres23n)) + 1);
						res32 := std_logic_vector(signed(tres32p) + signed(not(tres32n)) + 1);
						res41 := std_logic_vector(signed(tres41p) + signed(not(tres41n)) + 1);
						-- C2B conversion
						reg1 <= res11 & res12 & res13 & res14;
					when 9 =>
						res24 := std_logic_vector(signed(tres24p) + signed(not(tres24n)) + 1);
						res33 := std_logic_vector(signed(tres33p) + signed(not(tres33n)) + 1);
						res42 := std_logic_vector(signed(tres42p) + signed(not(tres42n)) + 1);
						-- C2B conversion
						reg2 <= res21 & res22 & res23 & res24;
					when 10 =>
						res34 := std_logic_vector(signed(tres34p) + signed(not(tres34n)) + 1);
						res43 := std_logic_vector(signed(tres43p) + signed(not(tres43n)) + 1);
						-- C2B conversion
						reg3 <= res31 & res32 & res33 & res34;
					when 11 =>
						res44 := std_logic_vector(signed(tres44p) + signed(not(tres44n)) + 1);
						-- C2B conversion
						reg4 <= res41 & res42 & res43 & res44;
					when others =>
						-- keep previous states!
				end case;
			end if;
		end if;
	end process;

	M3_R1 <= reg1;
	M3_R2 <= reg2;
	M3_R3 <= reg3;
	M3_R4 <= reg4;

end architecture;