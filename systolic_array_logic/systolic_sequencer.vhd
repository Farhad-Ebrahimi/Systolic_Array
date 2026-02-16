library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mmc_controller is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        vdata_i  : in  std_logic; -- Valid data signal from input fifo
        rd_en    : out std_logic; -- Read enable for input fifo
        arrsize  : in  unsigned(1 downto 0); -- 00=3x3, 01=4x4, 10=5x5
        sh_en    : out std_logic_vector(9 downto 0);
        ld_en    : out std_logic_vector(9 downto 0);
        wr_en    : out std_logic; -- Write enable for output fifo (to result collector)
        vdata_o  : out std_logic; -- Logic high when results are ready
        is_kernel: out std_logic  -- Controls PE weight stationary mode
    );
end entity;

architecture rtl of systolic_sequencer_adaptive is
    type state_type is (IDLE, LD_KERNEL, ROW_STREAM_PROC);
    signal state : state_type := IDLE;
    
    signal process_cnt : integer range 0 to 15 := 0;
    signal kernel_cnt  : unsigned(2 downto 0) := (others => '0');
    signal stream_cnt  : unsigned(2 downto 0) := (others => '0');
    
    signal max_stagger : integer range 0 to 15;
    signal load_start  : integer range 0 to 15;
    signal load_end    : integer range 0 to 15;
    signal num_words   : integer range 0 to 8;

begin

    -- Configuration Constants
    process(arrsize)
    begin
        case arrsize is
            when "00" => -- 3x3
                max_stagger <= 8;  load_start <= 4; load_end <= 6; num_words <= 3;
            when "01" => -- 4x4
                max_stagger <= 11; load_start <= 5; load_end <= 8; num_words <= 4;
            when others => -- 5x5
                max_stagger <= 14; load_start <= 6; load_end <= 10; num_words <= 5;
        end case;
    end process;

    -- FSM Process
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state       <= IDLE;
                process_cnt <= 0;
                busy_reg    <= '0';
                stream_cnt  <= (others => '0');
            else
                case state is
                    when IDLE =>
                        if vdata_i = '1' then
                            state <= LD_KERNEL;
                        end if;

                    when LD_KERNEL =>
                        if vdata_i = '1' then
                            if kernel_cnt >= num_words - 1 then
                                state <= ROW_STREAM_PROC;
                                stream_cnt <= (others => '0');
                            else
                                kernel_cnt <= kernel_cnt + 1;
                            end if;
                        end if;

                    when ROW_STREAM_PROC =>
                        if vdata_i = '1' then
                            if busy_reg = '0' then
                                if stream_cnt >= num_words - 1 then
                                    busy_reg   <= '1'; 
                                    stream_cnt <= (others => '0');
                                    process_cnt <= 0;
                                else
                                    stream_cnt <= stream_cnt + 1;
                                end if;
                            else
                                if process_cnt >= max_stagger then
                                    process_cnt <= 0;
                                    stream_cnt  <= (others => '0');
                                else
                                    process_cnt <= process_cnt + 1;
                                    if process_cnt >= (load_start - 1) and process_cnt < load_end then
                                        stream_cnt <= stream_cnt + 1;
                                    end if;
                                end if;
                            end if;
                        end if;
                end case;
            end if;
        end if;
    end process;

    -- Output Control Logic
    process(state, process_cnt, vdata_i, stream_cnt, busy_reg, load_start, load_end)
    begin
        sh_en <= (others => '0');
        ld_en <= (others => '0');
        rd_en <= '0';
        wr_en     <= '0';
        vdata_o   <= '0';

        case state is
            when ROW_STREAM_PROC =>
                if vdata_i = '1' then
                    if busy_reg = '0' then
                        -- INITIAL FILL: No shifting allowed yet
                        rd_en <= '1';
                        ld_en(to_integer(stream_cnt)) <= '1';
                    else
                        -- STEADY STATE: Enable shifts now that data is available
                        rd_en <= '1';
                        
                        -- Enable shifting for active rows
                        for i in 0 to 4 loop
                            if process_cnt >= i then
                                sh_en(i)   <= '1';
                                sh_en(i+5) <= '1';
                            end if;
                        end loop;

                        -- Overlapped loading for next batch
                        if process_cnt >= load_start and process_cnt <= load_end then
                            ld_en(to_integer(stream_cnt)) <= '1';
                        end if;
                    end if;
                end if;
            -- ... (other states)
        end case;
    end process;

    -- Tie internal busy to port if needed
    -- busy <= busy_reg;

end architecture;