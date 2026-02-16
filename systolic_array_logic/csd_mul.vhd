-- The NOVACore - A 7-stage in-order RISC-V processor for FPGAs
-- (c) Farhad EbrahimiAzandaryani 2023-2024 <farhad.ebrahimiazandaryani@fau.de>
-- Demonstration : <https://www.cs3.tf.fau.de/nova-core-2/>
-- Report bugs and issues on <https://github.com/Farhad-Ebrahimi/NOVACore/issues>
library IEEE;
use IEEE.std_logic_1164.all;

entity csd_mul is

  generic (constant MSB : INTEGER := 63);
  port (
    inp_a : in STD_LOGIC_VECTOR(MSB downto 0);
    inp_b : in STD_LOGIC_VECTOR(MSB downto 0);
    result : out STD_LOGIC_VECTOR(2 * MSB + 1 downto 0)
  );
end csd_mul;

architecture Arch_32bit of csd_mul is

  type t_Memory is array (15 downto 0) of STD_LOGIC_VECTOR(65 downto 0);
  signal Fr_Mem, Sr_Mem, Tr_Mem : t_Memory;

  type p_Memory is array (15 downto 0) of STD_LOGIC_VECTOR(69 downto 0);
  signal T : p_Memory;

  signal U1, U2, U3, U4, U5, U6, U7, U8 : STD_LOGIC_VECTOR(71 downto 0);
  signal V1, V2, V3, V4, V5, V6, V7, V8 : STD_LOGIC_VECTOR(79 downto 0);

  signal W1, W2, W3, W4 : STD_LOGIC_VECTOR(81 downto 0);
  signal X1, X2, X3, X4 : STD_LOGIC_VECTOR(97 downto 0);

  signal Y1, Y2 : STD_LOGIC_VECTOR(99 downto 0);
  signal Z1, Z2 : STD_LOGIC_VECTOR(131 downto 0);
  
  signal opn : std_logic_vector(5 downto 0);

begin

  ------------------------> Partial Products Generation <------------------------
  Partial_Product_Generation : for i in 0 to 7 generate
    process (inp_a, inp_b)
    begin
      --
      if inp_b(4 * i + 1 downto 4 * i) = "01" then
        Fr_Mem(2 * i) <= "00" & not(inp_a);
      elsif inp_b(4 * i + 1 downto 4 * i) = "10" then
        Fr_Mem(2 * i) <= "00" & inp_a;
      else
        Fr_Mem(2 * i) <= (others => '0');
      end if;
      --
      if inp_b(4 * i + 3 downto 4 * i + 2) = "01" then
        Fr_Mem(2 * i + 1) <= not(inp_a) & "00";
      elsif inp_b(4 * i + 3 downto 4 * i + 2) = "10" then
        Fr_Mem(2 * i + 1) <= inp_a & "00";
      else
        Fr_Mem(2 * i + 1) <= (others => '0');
      end if;
      --
      if inp_b(4 * i + 33 downto 4 * i + 32) = "01" then
        Sr_Mem(2 * i) <= "00" & not(inp_a);
      elsif inp_b(4 * i + 33 downto 4 * i + 32) = "10" then
        Sr_Mem(2 * i) <= "00" & inp_a;
      else
        Sr_Mem(2 * i) <= (others => '0');
      end if;
      --
      if inp_b(4 * i + 35 downto 4 * i + 34) = "01" then
        Sr_Mem(2 * i + 1) <= not(inp_a) & "00";
      elsif inp_b(4 * i + 35 downto 4 * i + 34) = "10" then
        Sr_Mem(2 * i + 1) <= inp_a & "00";
      else
        Sr_Mem(2 * i + 1) <= (others => '0');
      end if;
    end process;
  end generate Partial_Product_Generation;

  Filter_Zero_Products : for i in 0 to 7 generate
    Tr_Mem(i) <= Fr_Mem(2 * i + 1) or Fr_Mem(2 * i);
    Tr_Mem(i + 8) <= Sr_Mem(2 * i + 1) or Sr_Mem(2 * i);
  end generate Filter_Zero_Products;
  ------------------------> Partial Products Addition: Tree structure  stage 1 <------------------------

  Gen4 : for i in 0 to 7 generate
    T(2 * i) <= x"0" & Tr_Mem(2 * i);
    T(2 * i + 1) <= Tr_Mem(2 * i + 1) & x"0";
  end generate Gen4;

  Add_L1_0 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(0), Yi => T(1), Ci_Plus => '0', Ci_Minus => '0', Sum => U1);
  Add_L1_1 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(2), Yi => T(3), Ci_Plus => '0', Ci_Minus => '0', Sum => U2);
  Add_L1_2 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(4), Yi => T(5), Ci_Plus => '0', Ci_Minus => '0', Sum => U3);
  Add_L1_3 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(6), Yi => T(7), Ci_Plus => '0', Ci_Minus => '0', Sum => U4);
  Add_L1_4 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(8), Yi => T(9), Ci_Plus => '0', Ci_Minus => '0', Sum => U5);
  Add_L1_5 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(10), Yi => T(11), Ci_Plus => '0', Ci_Minus => '0', Sum => U6);
  Add_L1_6 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(12), Yi => T(13), Ci_Plus => '0', Ci_Minus => '0', Sum => U7);
  Add_L1_7 : entity work.CFSD_Adder generic map (Gen_var => 34, MSB => 69) port map (Xi => T(14), Yi => T(15), Ci_Plus => '0', Ci_Minus => '0', Sum => U8);

  ------------------------> Partial Products Addition: Tree structure stage 2 <------------------------

  V1 <= x"00" & U1;
  V2 <= U2 & x"00";

  V3 <= x"00" & U3;
  V4 <= U4 & x"00";

  V5 <= x"00" & U5;
  V6 <= U6 & x"00";

  V7 <= x"00" & U7;
  V8 <= U8 & x"00";

  Add_L2_0 : entity work.CFSD_Adder generic map (Gen_var => 39, MSB => 79) port map (Xi => V1, Yi => V2, Ci_Plus => '0', Ci_Minus => '0', Sum => W1);
  Add_L2_1 : entity work.CFSD_Adder generic map (Gen_var => 39, MSB => 79) port map (Xi => V3, Yi => V4, Ci_Plus => '0', Ci_Minus => '0', Sum => W2);
  Add_L2_2 : entity work.CFSD_Adder generic map (Gen_var => 39, MSB => 79) port map (Xi => V5, Yi => V6, Ci_Plus => '0', Ci_Minus => '0', Sum => W3);
  Add_L2_3 : entity work.CFSD_Adder generic map (Gen_var => 39, MSB => 79) port map (Xi => V7, Yi => V8, Ci_Plus => '0', Ci_Minus => '0', Sum => W4);

  ------------------------> Partial Products Addition: Tree structure  stage 3 <------------------------
  X1 <= x"0000" & W1;
  X2 <= W2 & x"0000";

  X3 <= x"0000" & W3;
  X4 <= W4 & x"0000";

  Add_L3_0 : entity work.CFSD_Adder generic map (Gen_var => 48, MSB => 97) port map (Xi => X1, Yi => X2, Ci_Plus => '0', Ci_Minus => '0', Sum => Y1);
  Add_L3_1 : entity work.CFSD_Adder generic map (Gen_var => 48, MSB => 97) port map (Xi => X3, Yi => X4, Ci_Plus => '0', Ci_Minus => '0', Sum => Y2);
  ------------------------> Partial Products Addition: Tree structure  stage 4 <------------------------

  Z1 <= x"00000000" & Y1;
  Z2 <= Y2 & x"00000000";

  Add_L4_0 : entity work.CFSD_Adder generic map (Gen_var => 65, MSB => 131) port map (Xi => Z1, Yi => Z2, Ci_Plus => '0', Ci_Minus => '0', Sum(133 downto 128) => opn, Sum(127 downto 0) => result);

end Arch_32bit;