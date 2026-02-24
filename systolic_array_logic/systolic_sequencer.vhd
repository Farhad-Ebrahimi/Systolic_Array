library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mmc_controller is
    port (
        clk : in std_logic;
        rst : in std_logic;
        mmc_done : out std_logic;
        sync_cnt : out integer range 0 to 15;
        vdata_i : in std_logic; -- Valid data signal from input fifo
        rd_en : out std_logic; -- Read enable for input fifo
        grid_size : in unsigned(1 downto 0); -- 00=3x3, 01=4x4, 10=5x5
        sh_en : out std_logic_vector(9 downto 0);
        ld_en : out std_logic_vector(9 downto 0);
        wr_en : out std_logic; -- Write enable for output fifo (to result collector)
        vdata_o : out std_logic
    );
end entity;

architecture rtl of mmc_controller is

    type state_type is (LD_KERNEL, ROW_STREAM_PROC);
    signal state : state_type := LD_KERNEL;

    signal proc_cnt : integer range 0 to 15 := 0;
    signal col_cnt : unsigned(2 downto 0) := (others => '0');
    signal row_cnt : unsigned(2 downto 0) := (others => '0');

    signal cpi : integer range 0 to 15;
    signal ld_str : integer range 0 to 15;
    signal ld_end : integer range 0 to 15;
    signal st_str : integer range 0 to 15;
    signal st_end : integer range 0 to 15;
    signal inp_cnt : integer range 0 to 8;

    signal busy : std_logic := '0';

begin

    sync_cnt <= proc_cnt;
    -- Grid configuration
    process (grid_size)
    begin
        case grid_size is
            when "00" =>
                cpi <= 10;
                ld_str <= 4;
                ld_end <= 6;
                st_str <= 6;
                st_end <= 8;
                inp_cnt <= 3;
            when "01" =>
                cpi <= 13;
                ld_str <= 5;
                ld_end <= 8;
                st_str <= 8;
                st_end <= 12;
                inp_cnt <= 4;
            when others =>
                cpi <= 14;
                ld_str <= 6;
                ld_end <= 10;
                st_str <= 10;
                st_end <= 14;
                inp_cnt <= 5;
        end case;
    end process;

    -- FSM
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= LD_KERNEL;
                proc_cnt <= 0;
                col_cnt <= (others => '0');
                row_cnt <= (others => '0');
                busy <= '0';
            elsif fifo_full = '1' then
                null; -- Stall the FSM when output fifo is full
            else

                case state is
                    when LD_KERNEL =>
                        if vdata_i = '1' then
                            if to_integer(col_cnt) = inp_cnt - 1 then
                                state <= ROW_STREAM_PROC;
                                col_cnt <= (others => '0');
                            else
                                col_cnt <= col_cnt + 1;
                            end if;
                        end if;

                    when ROW_STREAM_PROC =>

                        if busy = '0' then
                            if vdata_i = '1' then
                                if row_cnt < inp_cnt - 1 then
                                    row_cnt <= row_cnt + 1;
                                end if;
                            end if;
                            if row_cnt >= inp_cnt - 1 then
                                busy <= '1';
                                row_cnt <= (others => '0');
                                proc_cnt <= 0;
                            end if;

                        else -- busy = '1'  
                            if proc_cnt >= cpi then
                                proc_cnt <= 0;
                                busy <= '0';
                            else
                                proc_cnt <= proc_cnt + 1;
                            end if;
                            if vdata_i = '1' then
                                if proc_cnt >= ld_str and proc_cnt <= ld_end - 1 then
                                    row_cnt <= row_cnt + 1;
                                else
                                    row_cnt <= (others => '0');
                                end if;
                            end if;

                        end if;

                end case;
            end if;
        end if;
    end process;

    process (state, proc_cnt, vdata_i, row_cnt, col_cnt, busy, inp_cnt, ld_str, ld_end, st_str, st_end)
        variable N : integer;
    begin
        -- Defaults
        sh_en <= (others => '0');
        ld_en <= (others => '0');
        rd_en <= '0';
        wr_en <= '0';
        vdata_o <= '0';
        mmc_done <= '0';

        N := inp_cnt;

        case state is
            when LD_KERNEL =>
                if vdata_i = '1' then
                    ld_en(to_integer(col_cnt)) <= '1';
                    rd_en <= '1';
                end if;

            when ROW_STREAM_PROC =>
            
                if busy = '0' then
                    if vdata_i = '1' then
                        ld_en(to_integer(row_cnt) + 5) <= '1';
                        rd_en <= '1';
                    end if;

                else

                    for r in 0 to 4 loop
                        for c in 0 to 4 loop
                            if r < N and c < N then
                                if proc_cnt >= (r + c) and
                                    proc_cnt < (r + c + N - 3) then
                                    sh_en(r) <= '1'; -- row shift
                                    sh_en(c + 5) <= '1'; -- column shift
                                end if;
                            end if;
                        end loop;
                    end loop;

                    if proc_cnt >= ld_str and proc_cnt <= ld_end then
                        ld_en(to_integer(row_cnt) + 5) <= '1';
                        rd_en <= '1';
                    end if;

                    if proc_cnt >= st_str and proc_cnt <= st_end then
                        wr_en <= '1';
                        vdata_o <= '1';
                    end if;

                    if proc_cnt = st_end and fifo_full = '0' then
                        mmc_done <= '1';
                    end if;

                end if;

            when others =>
                null;

        end case;
    end process;

end architecture;