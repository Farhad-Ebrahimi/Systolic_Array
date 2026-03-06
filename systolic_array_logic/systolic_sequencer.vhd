library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mmc_controller is
    port (
        clk : in std_logic;
        rst : in std_logic;
        -- Input FIFO Control & Status
        input_fifo_empty : in std_logic;
        input_fifo_re : out std_logic;
        -- Output FIFO Control & Status
        output_fifo_full : in std_logic;
        output_fifo_we : out std_logic;
        -- Systolic Array Control Signals
        mmc_done : out std_logic;
        sync_cnt : out integer range 0 to 15;
        grid_size : in unsigned(1 downto 0);
        mux_sel : out std_logic_vector(9 downto 0);
        sh_en : out std_logic_vector(9 downto 0);
        ld_en : out std_logic_vector(9 downto 0)
    );
end entity;

architecture rtl of mmc_controller is

    type state_type is (LD_KERNEL, ROW_STREAM_PROC);
    signal state : state_type := LD_KERNEL;
    
    signal busy : std_logic := '0';
    signal proc_cnt : integer range 0 to 15 := 0;
    signal state_dbg : integer range 0 to 3 := 0;
    signal col_cnt : unsigned(2 downto 0) := (others => '0');
    signal row_cnt : unsigned(2 downto 0) := (others => '0');
    
    -- attribute mark_debug : string;
    
    -- attribute mark_debug of state_dbg   : signal is "true";
    -- attribute mark_debug of proc_cnt  : signal is "true";
    -- attribute mark_debug of row_cnt : signal is "true";
    -- attribute mark_debug of col_cnt   : signal is "true";
    -- attribute mark_debug of busy  : signal is "true";

    -- Config parameters based on grid size
    signal cpi, ld_str, ld_end, st_str, st_end, inp_cnt : integer range 0 to 15;

begin

    sync_cnt <= proc_cnt;
    
    state_dbg <= 0 when state = LD_KERNEL else
             1 when state = ROW_STREAM_PROC else
             3;

    process (grid_size)
    begin
        case grid_size is
            when "00" => -- 3x3
                cpi <= 10;
                ld_str <= 4;
                ld_end <= 6;
                st_str <= 6;
                st_end <= 8;
                inp_cnt <= 3;
            when "01" => -- 4x4
                cpi <= 13;
                ld_str <= 5;
                ld_end <= 8;
                st_str <= 8;
                st_end <= 12;
                inp_cnt <= 4;
            when others => -- 5x5
                cpi <= 14;
                ld_str <= 6;
                ld_end <= 10;
                st_str <= 10;
                st_end <= 14;
                inp_cnt <= 5;
        end case;
    end process;

    -- FSM and Counter Control
    process (clk)
        variable stall : boolean;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= LD_KERNEL;
                proc_cnt <= 0;
                col_cnt <= (others => '0');
                row_cnt <= (others => '0');
                busy <= '0';
            else
                stall := (output_fifo_full = '1' and busy = '1' and proc_cnt >= st_str and proc_cnt <= st_end);

                if not stall then
                    case state is
                        when LD_KERNEL =>
                            if input_fifo_empty = '0' then
                                if col_cnt < inp_cnt - 1 then
                                    col_cnt <= col_cnt + 1;
                                else
                                    state <= ROW_STREAM_PROC;
                                    col_cnt <= (others => '0');
                                end if;
                            end if;

                        when ROW_STREAM_PROC =>
                            if busy = '0' then
                                if input_fifo_empty = '0' then
                                    if row_cnt < inp_cnt - 1 then
                                        row_cnt <= row_cnt + 1;
                                    else
                                        busy <= '1';
                                        row_cnt <= (others => '0');
                                        proc_cnt <= 0;
                                    end if;
                                end if;
                            else -- busy = '1'
                                if input_fifo_empty = '0' and proc_cnt >= ld_str and proc_cnt < ld_end then
                                    row_cnt <= row_cnt + 1;
                                end if;

                                if proc_cnt >= cpi then
                                    proc_cnt <= 0;
                                    busy <= '0'; -- if row_cnt < inp_cnt - 1 then busy <= '0'; else busy <= '1'; end if;
                                else
                                    proc_cnt <= proc_cnt + 1;
                                end if;

                            end if;
                    end case;
                end if;
            end if;
        end if;
    end process;

    -- Combinatorial Control Signals
    process (state, proc_cnt, input_fifo_empty, row_cnt, col_cnt, busy, inp_cnt, ld_str, ld_end, st_str, st_end)
        variable N : integer;
    begin
        -- Defaults
        mux_sel <= (others => '0');
        sh_en <= (others => '0');
        ld_en <= (others => '0');
        input_fifo_re <= '0';
        output_fifo_we <= '0';
        mmc_done <= '0';
        N := inp_cnt;

        case state is
            when LD_KERNEL =>
                if input_fifo_empty = '0' then
                    ld_en(to_integer(col_cnt)) <= '1';
                    input_fifo_re <= '1';
                end if;

            when ROW_STREAM_PROC =>
                if busy = '0' then
                    if input_fifo_empty = '0' then
                        ld_en(to_integer(row_cnt) + 5) <= '1';
                        input_fifo_re <= '1';
                    end if;
                else
                    -- PISO shifts: Enable appropriate rows and columns based on proc_cnt
                    for r in 0 to 4 loop
                        for c in 0 to 4 loop
                            if r < N and c < N then
                                if proc_cnt >= (r + c) and proc_cnt < (r + c + N - 3) then
                                    sh_en(r) <= '1';
                                    sh_en(c + 5) <= '1';
                                end if;
                                if proc_cnt >= (r + c - 1) and proc_cnt < (r + c + N - 4) then
                                    mux_sel(r) <= '1';      -- Row West input active
                                    mux_sel(c + 5) <= '1';  -- Col North input active
                                  
                                end if;
                            end if;
                        end loop;
                    end loop;

                    -- Streaming Loads
                    if proc_cnt >= ld_str and proc_cnt < ld_end then
                        if input_fifo_empty = '0' then
                            ld_en(to_integer(row_cnt) + 5) <= '1';
                            input_fifo_re <= '1';
                        end if;
                    end if;

                    -- Writing Results
                    if proc_cnt >= st_str and proc_cnt <= st_end then
                        output_fifo_we <= '1';
                    end if;

                    if proc_cnt = st_end then
                        mmc_done <= '1';
                    end if;
                end if;
            when others => null;
        end case;
    end process;

end architecture;